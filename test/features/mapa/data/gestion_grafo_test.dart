import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:potro_mapa/features/mapa/data/routing/gestion_grafo_android.dart';
import 'package:potro_mapa/features/mapa/data/routing/routing_providers.dart';
import 'package:potro_mapa/features/mapa/data/routing/valhalla_local_routing_service.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/gestion_grafo.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/routing_service.dart';
import 'package:potro_mapa/features/mapa/presentation/viewmodels/grafo_offline_viewmodel.dart';
import 'package:potro_mapa/features/mapa/presentation/viewmodels/ruta_viewmodel.dart';

const _sha = '3f64df79e79facf89e0ee6dffd870bcb850d8f2cbf8bf31e651939dce4881358';
const _bbox = '-98.6967398,19.9683862,-98.6721974,19.9913719';
const _status = {
  'phase': 'updated',
  'active': 2,
  'previous': 1,
  'origin': 'download',
  'received': 0,
  'total': 0,
  'canRollback': true,
  'distributionEnabled': true,
};

class _RutaPrueba extends RutaViewModel {
  int canceladas = 0;

  @override
  EstadoRuta build() => const EstadoRuta(activo: true);
  void simularGuiado() => state = const EstadoRuta(activo: true, paso: 0);

  @override
  void cancelarRuta() {
    canceladas++;
    super.cancelarRuta();
  }
}

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  tearDown(() {
    messenger.setMockMethodCallHandler(canalRutasOffline, null);
    debugDefaultTargetPlatformOverride = null;
  });

  Matcher error(TipoErrorGrafo tipo) =>
      throwsA(isA<ErrorGrafo>().having((value) => value.tipo, 'tipo', tipo));

  test(
    'expone la versión, origen, progreso, rollback y recuperación',
    () async {
      messenger.setMockMethodCallHandler(canalRutasOffline, (call) async {
        expect(call.method, 'graphStatus');
        return {
          ..._status,
          'phase': 'downloading',
          'received': 256,
          'total': 512,
          'recovery': 'previous_recovered',
        };
      });
      final estado = await const GestionGrafoAndroid(disponible: true)
          .consultar();
      expect(estado.activa, 2);
      expect(estado.anterior, 1);
      expect(estado.origen, OrigenGrafo.descarga);
      expect(estado.fase, FaseGrafo.descargando);
      expect((estado.recibidos, estado.total), (256, 512));
      expect(estado.permiteRollback, isTrue);
      expect(estado.recuperacion, RecuperacionGrafo.versionAnterior);
    },
  );

  test('tipa el rechazo del canal sin recurrir a HTTP', () async {
    messenger.setMockMethodCallHandler(canalRutasOffline, (call) async {
      expect(call.method, 'downloadGraph');
      expect(call.arguments['baseUrl'], 'http://127.0.0.1:8090/v2/');
      throw PlatformException(code: 'signature_invalid');
    });
    await expectLater(
      const GestionGrafoAndroid(disponible: true)
          .descargar(Uri.parse('http://127.0.0.1:8090/v2/')),
      error(TipoErrorGrafo.firmaInvalida),
    );
  });

  test('aplaza el cambio y el rollback mientras hay guiado', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final container = ProviderContainer.test(
      overrides: [
        motorRutaProvider.overrideWithValue(MotorRuta.offline),
        rutaViewModelProvider.overrideWith(_RutaPrueba.new),
      ],
    );
    final ruta = container.read(rutaViewModelProvider.notifier) as _RutaPrueba;
    ruta.simularGuiado();
    messenger.setMockMethodCallHandler(canalRutasOffline, (_) async {
      fail('El canal no debe modificar el grafo durante el guiado.');
    });
    final grafo = container.read(grafoOfflineViewModelProvider.notifier);
    await expectLater(grafo.activar(), error(TipoErrorGrafo.guiadoActivo));
    await expectLater(grafo.revertir(), error(TipoErrorGrafo.guiadoActivo));
    expect(ruta.canceladas, 0);
    expect(container.read(rutaViewModelProvider).paso, 0);
  });

  test(
    'serializa cambios e invalida resultados de navegación en vuelo',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final container = ProviderContainer.test(
        overrides: [
          motorRutaProvider.overrideWithValue(MotorRuta.offline),
          rutaViewModelProvider.overrideWith(_RutaPrueba.new),
        ],
      );
      final completer = Completer<Map<String, Object?>>();
      messenger.setMockMethodCallHandler(canalRutasOffline, (call) async {
        expect(call.method, 'activateGraph');
        return completer.future;
      });
      final grafo = container.read(grafoOfflineViewModelProvider.notifier);
      final cambio = grafo.activar();
      final ruta =
          container.read(rutaViewModelProvider.notifier) as _RutaPrueba;
      expect(ruta.canceladas, 1);
      expect(container.read(cambioGrafoProvider), isTrue);
      await expectLater(grafo.revertir(), error(TipoErrorGrafo.ocupado));
      completer.complete(_status);
      expect((await cambio).activa, 2);
      expect(container.read(cambioGrafoProvider), isFalse);
    },
  );

  test('el modo HTTP mantiene su ruta y no abre el canal offline', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final container = ProviderContainer.test(
      overrides: [rutaViewModelProvider.overrideWith(_RutaPrueba.new)],
    );
    messenger.setMockMethodCallHandler(canalRutasOffline, (_) async {
      fail('HTTP no debe llamar al canal offline.');
    });
    final grafo = container.read(grafoOfflineViewModelProvider.notifier);
    await expectLater(grafo.activar(), error(TipoErrorGrafo.plataforma));
    await expectLater(grafo.consultar(), error(TipoErrorGrafo.plataforma));
    expect(
      (container.read(
        rutaViewModelProvider.notifier,
      ) as _RutaPrueba).canceladas,
      0,
    );
    expect(container.read(motorRutaProvider), MotorRuta.http);
  });

  test(
    'usa la cobertura retornada junto a la ruta tras cambiar de versión',
    () async {
      final fixtures = jsonDecode(
        File('test/features/mapa/data/fixtures/valhalla_probes.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
      messenger.setMockMethodCallHandler(canalRutasOffline, (call) async {
        if (call.method == 'initialize') {
          return {'version': '1', 'sha256': _sha, 'bbox': '-99,20,-98,21'};
        }
        expect(call.method, 'route');
        return jsonEncode({
          'response': jsonEncode(fixtures['control-red']['response']),
          'graph': {'version': '2', 'sha256': _sha, 'bbox': _bbox},
        });
      });
      final resultado = await ValhallaLocalRoutingService(esAndroid: true)
          .calcular(
            origen: OrigenGps(
              const LatLng(19.98166465, -98.6828264),
              5,
              DateTime.now(),
            ),
            destino: (
              id: 'control',
              edificioId: 'fixture',
              coordenadas: const LatLng(19.96941455, -98.6895317),
            ),
          );
      expect(resultado.contexto?.cobertura.distribucion, 2);
      expect(
        resultado.contexto?.cobertura.suroeste,
        const LatLng(19.9683862, -98.6967398),
      );
    },
  );
}
