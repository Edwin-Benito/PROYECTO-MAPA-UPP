import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:potro_mapa/features/mapa/data/routing/routing_providers.dart';
import 'package:potro_mapa/features/mapa/data/routing/valhalla_local_routing_service.dart';
import 'package:potro_mapa/features/mapa/data/routing/valhalla_routing_service.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/routing_service.dart';

const _channel = MethodChannel('potro_mapa/rutas_offline');
const _metadata = {
  'sha256': '3f64df79e79facf89e0ee6dffd870bcb850d8f2cbf8bf31e651939dce4881358',
  'bbox': '-98.6967398,19.9683862,-98.6721974,19.9913719',
};
const _origen = OrigenEdificio((
  id: 'doc',
  edificioId: 'doc',
  coordenadas: LatLng(19.97873, -98.68626),
));
const _destino = (
  id: 'bib',
  edificioId: 'bib',
  coordenadas: LatLng(19.98013, -98.68380),
);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  final fixtures = jsonDecode(
    File('test/features/mapa/data/fixtures/valhalla_probes.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  final cobertura = CoberturaGrafo.leer(
    _metadata['sha256']!,
    _metadata['bbox']!,
  )!;
  final respuesta = jsonEncode(fixtures['control-red']['response']);

  tearDown(() {
    messenger.setMockMethodCallHandler(_channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  Matcher error(TipoErrorRuta tipo) =>
      throwsA(isA<ErrorRuta>().having((e) => e.tipo, 'tipo', tipo));

  for (final (caso, metros, ms, maniobras) in [
    ('origen-edificio-candidato', 414, 292401, 10),
    ('origen-gps-simulado', 308, 217432, 4),
    ('control-red', 1609, 1136329, 3),
  ]) {
    test('contrato HTTP y offline con la sonda archivada $caso', () async {
      final fixture = fixtures[caso];
      final expected = fixture['request'];
      final raw = jsonEncode(fixture['response']);
      final locations = expected['locations'] as List;
      LatLng point(int i) => LatLng(locations[i]['lat'], locations[i]['lon']);
      final origen = OrigenGps(point(0), 5, DateTime.utc(2026));
      final destino = (id: caso, edificioId: 'destino', coordenadas: point(1));
      messenger.setMockMethodCallHandler(_channel, (call) async {
        if (call.method == 'initialize') return _metadata;
        expect(call.method, 'route');
        expect(jsonDecode(call.arguments['request'] as String), expected);
        return raw;
      });

      final remoto = await ValhallaRoutingService(
        MockClient((request) async {
          expect(jsonDecode(request.body), expected);
          return http.Response.bytes(utf8.encode(raw), 200);
        }),
        Uri.parse('https://example.invalid'),
        cobertura: cobertura,
      ).calcular(origen: origen, destino: destino);
      final local = await ValhallaLocalRoutingService(esAndroid: true)
          .calcular(origen: origen, destino: destino);

      expect(local.geometria, remoto.geometria);
      expect(local.origenAjustado, remoto.origenAjustado);
      expect(local.destinoAjustado, remoto.destinoAjustado);
      expect(local.instrucciones, remoto.instrucciones);
      expect(local.instrucciones, hasLength(maniobras));
      expect(local.instrucciones.first.texto, contains(' '));
      expect(local.distanciaMetros, metros);
      expect(remoto.distanciaMetros, metros);
      expect(local.duracion.inMilliseconds, ms);
      expect(remoto.duracion.inMilliseconds, ms);
      expect(local.contexto?.origen, point(0));
      expect(local.contexto?.destino, point(1));
      expect(local.contexto?.cobertura.version, _metadata['sha256']);
      expect(local.contexto?.motor, MotorRuta.offline);
      expect(remoto.contexto?.motor, MotorRuta.http);
    });
  }

  test(
    'comparte la inicialización entre solicitudes simultáneas y sucesivas',
    () async {
      final init = Completer<Map<String, String>>();
      var inicializaciones = 0;
      var rutas = 0;
      messenger.setMockMethodCallHandler(_channel, (call) async {
        if (call.method == 'initialize') {
          inicializaciones++;
          return init.future;
        }
        expect(call.method, 'route');
        rutas++;
        return respuesta;
      });
      final cliente = ValhallaLocalRoutingService(esAndroid: true);
      final primera = cliente.calcular(origen: _origen, destino: _destino);
      final segunda = cliente.calcular(origen: _origen, destino: _destino);
      expect(inicializaciones, 1);
      expect(rutas, 0);
      init.complete(_metadata);
      await Future.wait([primera, segunda]);
      await cliente.calcular(origen: _origen, destino: _destino);
      expect(inicializaciones, 1);
      expect(rutas, 3);
    },
  );

  test(
    'un fallo de grafo se tipa y permite reintentar al inicializar',
    () async {
      for (final (code, tipo) in [
        ('graph_missing', TipoErrorRuta.grafoAusente),
        ('graph_corrupt', TipoErrorRuta.grafoCorrupto),
        ('graph_incompatible', TipoErrorRuta.grafoIncompatible),
        ('native_link', TipoErrorRuta.motorLocalNoDisponible),
      ]) {
        var inicializaciones = 0;
        messenger.setMockMethodCallHandler(_channel, (call) async {
          if (call.method == 'initialize') {
            if (++inicializaciones == 1) throw PlatformException(code: code);
            return _metadata;
          }
          return respuesta;
        });
        final cliente = ValhallaLocalRoutingService(esAndroid: true);
        await expectLater(
          cliente.calcular(origen: _origen, destino: _destino),
          error(tipo),
        );
        await cliente.calcular(origen: _origen, destino: _destino);
        expect(inicializaciones, 2);
      }
    },
  );

  test('renueva la inicialización después de perder el actor nativo', () async {
    var inicializaciones = 0;
    var rutas = 0;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      if (call.method == 'initialize') {
        inicializaciones++;
        return _metadata;
      }
      if (++rutas == 1) throw PlatformException(code: 'not_initialized');
      return respuesta;
    });
    final cliente = ValhallaLocalRoutingService(esAndroid: true);
    await cliente.inicializar();
    expect(cliente.inicializado, isTrue);
    expect(rutas, 0);
    await expectLater(
      cliente.calcular(origen: _origen, destino: _destino),
      error(TipoErrorRuta.motorLocalNoDisponible),
    );
    expect(cliente.inicializado, isFalse);
    await cliente.calcular(origen: _origen, destino: _destino);
    expect(inicializaciones, 2);
    expect(cliente.inicializado, isTrue);
  });

  test(
    'rechaza coordenadas inválidas y fuera del grafo antes de calcular',
    () async {
      final llamadas = <String>[];
      messenger.setMockMethodCallHandler(_channel, (call) async {
        llamadas.add(call.method);
        return _metadata;
      });
      final cliente = ValhallaLocalRoutingService(esAndroid: true);
      await expectLater(
        cliente.calcular(
          origen: OrigenGps(
            const LatLng(double.nan, -99),
            5,
            DateTime.utc(2026),
          ),
          destino: _destino,
        ),
        error(TipoErrorRuta.solicitudInvalida),
      );
      expect(llamadas, isEmpty);
      await expectLater(
        cliente.calcular(
          origen: OrigenGps(const LatLng(40, -99), 5, DateTime.utc(2026)),
          destino: _destino,
        ),
        error(TipoErrorRuta.fueraDeCobertura),
      );
      expect(llamadas, ['initialize']);
    },
  );

  test(
    'mapea errores JNI y rechaza respuestas o metadatos mal formados',
    () async {
      for (final (respuesta, tipo) in [
        (
          PlatformException(code: 'engine_error', details: 171),
          TipoErrorRuta.sinCaminosCercanos,
        ),
        (
          PlatformException(code: 'engine_error', details: 442),
          TipoErrorRuta.sinRuta,
        ),
        (
          PlatformException(code: 'engine_error', details: 154),
          TipoErrorRuta.distanciaMaxima,
        ),
        (
          PlatformException(code: 'invalid_response'),
          TipoErrorRuta.respuestaInvalida,
        ),
        ('{"error_code":442}', TipoErrorRuta.sinRuta),
        ('[]', TipoErrorRuta.respuestaInvalida),
        (12, TipoErrorRuta.respuestaInvalida),
        (null, TipoErrorRuta.respuestaInvalida),
      ]) {
        messenger.setMockMethodCallHandler(_channel, (call) async {
          if (call.method == 'initialize') return _metadata;
          if (respuesta is PlatformException) throw respuesta;
          return respuesta;
        });
        await expectLater(
          ValhallaLocalRoutingService(esAndroid: true)
              .calcular(origen: _origen, destino: _destino),
          error(tipo),
        );
      }
      messenger.setMockMethodCallHandler(_channel, (call) async {
        expect(call.method, 'initialize');
        return {'sha256': _metadata['sha256'], 'bbox': 'inválido'};
      });
      await expectLater(
        ValhallaLocalRoutingService(esAndroid: true)
            .calcular(origen: _origen, destino: _destino),
        error(TipoErrorRuta.respuestaInvalida),
      );
    },
  );

  test(
    'selecciona HTTP de forma predeterminada y permite offline sin fallback',
    () async {
      final defaults = ProviderContainer();
      addTearDown(defaults.dispose);
      expect(defaults.read(motorRutaProvider), MotorRuta.http);
      expect(
        defaults.read(routingServiceProvider),
        isA<ValhallaRoutingService>(),
      );
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final experimental = ProviderContainer(
        overrides: [
          motorRutaProvider.overrideWithValue(MotorRuta.offline),
          urlValhallaProvider.overrideWith(
            (_) => fail('No debe consultar la configuración HTTP'),
          ),
        ],
      );
      addTearDown(experimental.dispose);
      expect(experimental.read(configuracionRutaProvider), isNull);
      expect(experimental.read(coberturaPreviaRutaProvider), isNull);
      await expectLater(
        experimental
            .read(routingServiceProvider)
            .calcular(origen: _origen, destino: _destino),
        error(TipoErrorRuta.motorLocalNoIncluido),
      );
    },
  );

  test('iOS no invoca el canal y devuelve un error de plataforma', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.setMockMethodCallHandler(_channel, (_) async {
      fail('El canal Android no se debe invocar en iOS');
    });
    final container = ProviderContainer(
      overrides: [motorRutaProvider.overrideWithValue(MotorRuta.offline)],
    );
    addTearDown(container.dispose);
    expect(
      container.read(configuracionRutaProvider),
      TipoErrorRuta.plataformaNoCompatible,
    );
    await expectLater(
      container
          .read(routingServiceProvider)
          .calcular(origen: _origen, destino: _destino),
      error(TipoErrorRuta.plataformaNoCompatible),
    );
    await expectLater(
      (container.read(routingServiceProvider) as RoutingServiceLocal)
          .inicializar(),
      error(TipoErrorRuta.plataformaNoCompatible),
    );
    final http = ProviderContainer();
    addTearDown(http.dispose);
    expect(http.read(routingServiceProvider), isA<ValhallaRoutingService>());
  });
}
