import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:potro_mapa/features/mapa/data/routing/accesos_ruta.dart';
import 'package:potro_mapa/features/mapa/data/routing/cobertura_grafo.dart';
import 'package:potro_mapa/features/mapa/data/routing/valhalla_routing_service.dart';
import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/routing_service.dart';

const _inicio = (
  id: 'a',
  edificioId: 'doc',
  coordenadas: LatLng(19.97873, -98.68626),
);
const _fin = (
  id: 'b',
  edificioId: 'bib',
  coordenadas: LatLng(19.98013, -98.68380),
);

final _cobertura = CoberturaGrafo.leer('a' * 64, '-98.70,19.96,-98.67,19.99')!;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ResultadoRuta> consultar(
    Future<http.Response> Function(http.Request) atender, {
    Duration timeout = const Duration(seconds: 1),
  }) => ValhallaRoutingService(
    MockClient(atender),
    Uri.parse('http://127.0.0.1:8002/'),
    timeout: timeout,
    cobertura: _cobertura,
  ).calcular(origen: const OrigenEdificio(_inicio), destino: _fin);

  test('decodifica signos, deltas y precisión Polyline6', () {
    expect(decodificarPolyline6(']z@@A'), [
      const LatLng(.000015, -.000030),
      const LatLng(.000014, -.000029),
    ]);
    expect(() => decodificarPolyline6(']'), throwsFormatException);
    expect(() => decodificarPolyline6(']ä'), throwsFormatException);
  });

  test(
    'solicita ruta peatonal y normaliza geometría, unidades e instrucciones',
    () async {
      final resultado = await consultar((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/route');
        expect(request.followRedirects, isFalse);
        final cuerpo = jsonDecode(request.body);
        expect(cuerpo['costing'], 'pedestrian');
        expect(cuerpo['units'], 'kilometers');
        expect(cuerpo['locations'][0], {
          'lat': 19.97873,
          'lon': -98.68626,
          'search_cutoff': 50,
        });
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'trip': {
                'status': 0,
                'units': 'kilometers',
                'summary': {'length': .414, 'time': 292.401},
                'legs': [
                  {
                    'shape': ']z@@A',
                    'maneuvers': [
                      {
                        'instruction': 'Continúa a la izquierda.',
                        'type': 15,
                        'length': .414,
                        'time': 292.401,
                      },
                      {'instruction': 'Llegaste.', 'length': 0, 'time': 0},
                    ],
                  },
                ],
              },
            }),
          ),
          200,
        );
      });
      expect(resultado.geometria.length, 2);
      expect(resultado.distanciaMetros, 414);
      expect(resultado.duracion.inMilliseconds, 292401);
      expect(resultado.instrucciones.map((i) => i.texto), [
        'Continúa a la izquierda.',
        'Llegaste.',
      ]);
      expect(resultado.instrucciones.first.distanciaMetros, 414);
      expect(resultado.instrucciones.map((i) => i.tipo), [15, null]);
    },
  );

  test(
    'distingue cobertura, ruta inexistente, HTTP y respuestas inválidas',
    () async {
      for (final (codigo, cuerpo, error) in [
        (400, '{"error_code":171}', TipoErrorRuta.sinCaminosCercanos),
        (400, '{"error_code":154}', TipoErrorRuta.distanciaMaxima),
        (400, '{"error_code":112}', TipoErrorRuta.solicitudInvalida),
        (400, '{"error_code":442}', TipoErrorRuta.sinRuta),
        (503, 'Servicio no disponible', TipoErrorRuta.servidor),
        (200, 'no es JSON', TipoErrorRuta.respuestaInvalida),
        (
          200,
          '{"trip":{"status":0,"units":"kilometers","summary":{},"legs":[]}}',
          TipoErrorRuta.respuestaInvalida,
        ),
      ]) {
        await expectLater(
          consultar((_) async => http.Response(cuerpo, codigo)),
          throwsA(isA<ErrorRuta>().having((e) => e.tipo, 'tipo', error)),
        );
      }
    },
  );

  test('distingue servidor inaccesible y tiempo agotado', () async {
    await expectLater(
      consultar((_) async => throw http.ClientException('Offline')),
      throwsA(
        isA<ErrorRuta>().having(
          (e) => e.tipo,
          'tipo',
          TipoErrorRuta.desconectado,
        ),
      ),
    );
    await expectLater(
      consultar(
        (_) => Completer<http.Response>().future,
        timeout: const Duration(milliseconds: 5),
      ),
      throwsA(
        isA<ErrorRuta>().having(
          (e) => e.tipo,
          'tipo',
          TipoErrorRuta.esperaAgotada,
        ),
      ),
    );
  });

  test('valida la envolvente y bloquea posiciones inválidas o fuera del extracto sin HTTP', () async {
    expect(
      CoberturaGrafo.leer('incompleto', '-98.70,19.96,-98.67,19.99'),
      isNull,
    );
    expect(CoberturaGrafo.leer('a' * 64, '-98,-19,-99,19'), isNull);
    for (final (punto, tipo) in [
      (const LatLng(40, -99), TipoErrorRuta.fueraDeCobertura),
      (const LatLng(double.nan, -99), TipoErrorRuta.solicitudInvalida),
    ]) {
      final servicio = ValhallaRoutingService(
        MockClient((_) async => fail('No debe enviar coordenadas rechazadas')),
        Uri.parse('http://127.0.0.1:8002'),
        cobertura: _cobertura,
      );
      await expectLater(
        servicio.calcular(
          origen: OrigenGps(punto, 10, DateTime.now()),
          destino: _fin,
        ),
        throwsA(isA<ErrorRuta>().having((e) => e.tipo, 'tipo', tipo)),
      );
    }
  });

  test('restringe HTTP a hosts locales de depuración', () {
    expect(urlValhalla('http://10.0.2.2:8002', depuracion: true), isNotNull);
    expect(urlValhalla('http://10.0.2.2:8002', depuracion: false), isNull);
    expect(urlValhalla('http://192.168.0.5:8002', depuracion: true), isNull);
    expect(
      urlValhalla('https://usuario:clave@host.interno', depuracion: true),
      isNull,
    );
  });

  test('prioriza el acceso exterior verificado del propio nivel', () {
    const catalogo = [Edificio(id: 'doc', codigo: 'DOC-1', nombre: 'Docencia')];
    const accesos = {
      'DOC-1': (id: 'general', coordenadas: LatLng(19.98, -98.68)),
      'DOC-1@1': (id: 'nivel-1', coordenadas: LatLng(19.981, -98.68)),
    };
    expect(resolverAcceso(catalogo, accesos, 'doc', nivel: 1)?.id, 'nivel-1');
    expect(resolverAcceso(catalogo, accesos, 'doc', nivel: 3)?.id, 'general');
    expect(resolverAcceso(catalogo, accesos, 'otro', nivel: 1), isNull);
  });

  test(
    'excluye los diez accesos reales y limita el laboratorio a dos candidatos',
    () async {
      final geo = await rootBundle.loadString(
        'assets/geo/access_points.geojson',
      );
      expect(leerAccesosRuta(geo), isEmpty);
      final dev = leerAccesosRuta(geo, incluirCandidatos: true);
      expect(dev.keys, unorderedEquals(['DOC-1', 'BIB-01']));
      expect(dev['BIB-01']!.id, '00BD124694433C3F057C');
    },
  );
}
