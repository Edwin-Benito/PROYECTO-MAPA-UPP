import 'dart:convert';

import 'package:latlong2/latlong.dart';

import '../../domain/repositories/routing_service.dart';

LatLng validarPuntosRuta(OrigenRuta origen, AccesoExterior destino) {
  final inicio = switch (origen) {
    OrigenGps(:final coordenadas) => coordenadas,
    OrigenEdificio(:final acceso) => acceso.coordenadas,
  };
  if (!coordenadaValida(inicio) || !coordenadaValida(destino.coordenadas)) {
    throw const ErrorRuta(TipoErrorRuta.solicitudInvalida);
  }
  return inicio;
}

String solicitudValhalla(LatLng origen, LatLng destino) => jsonEncode({
  'locations': [
    for (final punto in [origen, destino])
      {'lat': punto.latitude, 'lon': punto.longitude, 'search_cutoff': 50},
  ],
  'costing': 'pedestrian',
  'units': 'kilometers',
  'language': 'es-ES',
});

TipoErrorRuta errorValhalla(Object? codigo, TipoErrorRuta otro) =>
    switch (codigo) {
      154 => TipoErrorRuta.distanciaMaxima,
      171 => TipoErrorRuta.sinCaminosCercanos,
      170 || 440 || 441 || 442 => TipoErrorRuta.sinRuta,
      _ => otro,
    };

ResultadoRuta leerRutaValhalla(Object? cuerpo, ContextoRuta contexto) {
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
  return ResultadoRuta(
    contexto: contexto,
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
