import 'dart:async';
import 'dart:convert';
import 'dart:io' show IOException;

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../domain/repositories/routing_service.dart';
import 'cobertura_grafo.dart';

final urlValhallaProvider = Provider<Uri?>((ref) {
  const configuracion = String.fromEnvironment('VALHALLA_BASE_URL');
  return urlValhalla(configuracion, depuracion: kDebugMode);
});

Uri? urlValhalla(String valor, {required bool depuracion}) {
  final uri = Uri.tryParse(valor.trim());
  if (uri == null ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasFragment ||
      uri.hasQuery) {
    return null;
  }
  const hostsLocales = {'127.0.0.1', 'localhost', '10.0.2.2'};
  if (uri.scheme == 'https' ||
      (depuracion && uri.scheme == 'http' && hostsLocales.contains(uri.host))) {
    return uri;
  }
  return null;
}

final routingServiceProvider = Provider<RoutingService>((ref) {
  final cliente = http.Client();
  ref.onDispose(cliente.close);
  return ValhallaRoutingService(
    cliente,
    ref.watch(urlValhallaProvider),
    cobertura: ref.watch(coberturaGrafoProvider),
  );
});

final class ValhallaRoutingService implements RoutingService {
  const ValhallaRoutingService(
    this._cliente,
    this._base, {
    required this.cobertura,
    this.timeout = const Duration(seconds: 12),
  });

  final http.Client _cliente;
  final Uri? _base;
  final Duration timeout;
  final CoberturaGrafo? cobertura;

  @override
  Future<ResultadoRuta> calcular({
    required OrigenRuta origen,
    required AccesoExterior destino,
  }) async {
    final base = _base;
    final zona = cobertura;
    if (base == null || zona == null) {
      throw const ErrorRuta(TipoErrorRuta.configuracion);
    }
    final inicio = switch (origen) {
      OrigenGps(:final coordenadas) => coordenadas,
      OrigenEdificio(:final acceso) => acceso.coordenadas,
    };
    if (!coordenadaValida(inicio) || !coordenadaValida(destino.coordenadas)) {
      throw const ErrorRuta(TipoErrorRuta.solicitudInvalida);
    }
    if (!zona.contiene(inicio) || !zona.contiene(destino.coordenadas)) {
      throw const ErrorRuta(TipoErrorRuta.fueraDeCobertura);
    }
    final abortar = Completer<void>();
    final request =
        http.AbortableRequest(
            'POST',
            base.replace(
              pathSegments: [
                ...base.pathSegments.where((segmento) => segmento.isNotEmpty),
                'route',
              ],
            ),
            abortTrigger: abortar.future,
          )
          ..followRedirects = false
          ..headers['Content-Type'] = 'application/json'
          ..body = jsonEncode({
            'locations': [
              for (final punto in [inicio, destino.coordenadas])
                {
                  'lat': punto.latitude,
                  'lon': punto.longitude,
                  'search_cutoff': 50,
                },
            ],
            'costing': 'pedestrian',
            'units': 'kilometers',
            'language': 'es-ES',
          });
    final http.Response respuesta;
    try {
      respuesta = await _cliente
          .send(request)
          .then(http.Response.fromStream)
          .timeout(
            timeout,
            onTimeout: () {
              abortar.complete();
              throw const ErrorRuta(TipoErrorRuta.esperaAgotada);
            },
          );
    } on http.ClientException {
      throw const ErrorRuta(TipoErrorRuta.desconectado);
    } on IOException {
      throw const ErrorRuta(TipoErrorRuta.desconectado);
    }

    try {
      final cuerpo = jsonDecode(utf8.decode(respuesta.bodyBytes));
      if (respuesta.statusCode != 200 ||
          (cuerpo is Map && cuerpo.containsKey('error_code'))) {
        final codigo = cuerpo is Map ? cuerpo['error_code'] : null;
        if (kDebugMode) {
          debugPrint(
            'Valhalla /route HTTP ${respuesta.statusCode}; código ${codigo is int ? codigo : "-"}',
          );
        }
        throw ErrorRuta(switch (codigo) {
          154 => TipoErrorRuta.distanciaMaxima,
          171 => TipoErrorRuta.sinCaminosCercanos,
          170 || 440 || 441 || 442 => TipoErrorRuta.sinRuta,
          _ when respuesta.statusCode == 400 => TipoErrorRuta.solicitudInvalida,
          _ => TipoErrorRuta.servidor,
        });
      }
      return _leerRuta(cuerpo);
    } on FormatException {
      throw ErrorRuta(
        respuesta.statusCode == 200
            ? TipoErrorRuta.respuestaInvalida
            : TipoErrorRuta.servidor,
      );
    }
  }
}

ResultadoRuta _leerRuta(Object? cuerpo) {
  final trip = _objeto(_objeto(cuerpo)['trip']);
  if (trip['status'] != 0 || trip['units'] != 'kilometers') {
    throw const FormatException('Estado o unidades inválidas');
  }
  final resumen = _objeto(trip['summary']);
  final geometria = <LatLng>[];
  final instrucciones = <InstruccionRuta>[];
  for (final item in _lista(trip['legs'])) {
    final tramo = _objeto(item);
    final shape = tramo['shape'];
    if (shape is! String) throw const FormatException('Geometría ausente');
    final puntos = decodificarPolyline6(shape);
    if (puntos.length < 2 ||
        (geometria.isNotEmpty && geometria.last != puntos.first)) {
      throw const FormatException('Geometría discontinua');
    }
    geometria.addAll(geometria.isEmpty ? puntos : puntos.skip(1));
    for (final item in _lista(tramo['maneuvers'])) {
      final giro = _objeto(item);
      final texto = giro['instruction'];
      if (texto is! String || texto.trim().isEmpty) {
        throw const FormatException('Instrucción ausente');
      }
      instrucciones.add((
        texto: texto.trim(),
        tipo: giro['type'] is int ? giro['type'] as int : null,
        distanciaMetros: _medida(giro['length']) * 1000,
        duracion: _duracion(giro['time']),
      ));
    }
  }
  final distancia = _medida(resumen['length']) * 1000;
  final duracion = _duracion(resumen['time']);
  if (geometria.isEmpty ||
      instrucciones.isEmpty ||
      distancia <= 0 ||
      duracion == Duration.zero) {
    throw const FormatException('Ruta vacía');
  }
  return (
    geometria: List.unmodifiable(geometria),
    distanciaMetros: distancia,
    duracion: duracion,
    instrucciones: List.unmodifiable(instrucciones),
  );
}

Map<String, dynamic> _objeto(Object? valor) {
  if (valor is Map<String, dynamic>) return valor;
  throw const FormatException('Objeto requerido');
}

List<dynamic> _lista(Object? valor) {
  if (valor is List<dynamic>) return valor;
  throw const FormatException('Lista requerida');
}

double _medida(Object? valor) {
  if (valor is num && valor.isFinite && valor >= 0 && valor <= 1e9) {
    return valor.toDouble();
  }
  throw const FormatException('Medida inválida');
}

Duration _duracion(Object? valor) =>
    Duration(milliseconds: (_medida(valor) * 1000).round());

List<LatLng> decodificarPolyline6(String valor) {
  var indice = 0;
  var lat = 0;
  var lon = 0;

  int leerDelta() {
    var acumulado = 0;
    for (var bits = 0; bits <= 30 && indice < valor.length; bits += 5) {
      final parte = valor.codeUnitAt(indice++) - 63;
      if (parte < 0 || parte > 63) break;
      acumulado |= (parte & 31) << bits;
      if (parte < 32) {
        return acumulado.isOdd ? ~(acumulado >> 1) : acumulado >> 1;
      }
    }
    throw const FormatException('Polyline6 inválida');
  }

  final puntos = <LatLng>[];
  while (indice < valor.length) {
    lat += leerDelta();
    lon += leerDelta();
    if (lat.abs() > 90000000 || lon.abs() > 180000000) {
      throw const FormatException('Coordenadas fuera de rango');
    }
    puntos.add(LatLng(lat / 1e6, lon / 1e6));
  }
  return puntos;
}
