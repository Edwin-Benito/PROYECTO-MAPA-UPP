import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/entities/edificio.dart';
import 'constantes_campus.dart';

/// Geometría estática institucional del campus.
class GeografiaCampus {
  GeografiaCampus._(
    this.perimetroGeoJson,
    this.edificiosGeoJson,
    this.perimetro,
    this._puntosPorCodigo,
  );

  final String perimetroGeoJson;
  final String edificiosGeoJson;
  final List<LatLng> perimetro;
  final Map<String, LatLng> _puntosPorCodigo;

  static Future<GeografiaCampus> cargar(AssetBundle assets) async {
    final [perimetroJson, edificiosJson] = await Future.wait([
      assets.loadString('assets/geo/campus_boundary.geojson'),
      assets.loadString('assets/geo/buildings.geojson'),
    ]);
    final perimetro = _features(perimetroJson).single;
    final anillos = perimetro['geometry']['coordinates'] as List;
    final puntos = <String, LatLng>{};
    for (final feature in _features(edificiosJson)) {
      final codigo = feature['properties']['building_code'];
      final geometria = feature['geometry'];
      if (codigo is String && geometria['type'] == 'Point') {
        puntos[codigo] = _punto(geometria['coordinates'] as List);
      }
    }

    return GeografiaCampus._(
      perimetroJson,
      edificiosJson,
      List.unmodifiable((anillos.first as List).cast<List>().map(_punto)),
      puntos,
    );
  }

  static Iterable<Map<String, dynamic>> _features(String geoJson) =>
      (jsonDecode(geoJson)['features'] as List).cast<Map<String, dynamic>>();

  static LatLng _punto(List posicion) =>
      LatLng((posicion[1] as num).toDouble(), (posicion[0] as num).toDouble());

  LatLng? puntoEdificio(Edificio? edificio) {
    if (edificio == null) return null;
    return puntoDeCoordenadas(edificio.coordenadas) ??
        _puntosPorCodigo[edificio.codigo.trim().toUpperCase()];
  }

  bool contiene(LatLng punto) {
    var dentro = false;
    for (var i = 1; i < perimetro.length; i++) {
      final a = perimetro[i - 1], b = perimetro[i];
      final lat = punto.latitude;
      if ((a.latitude > lat) == (b.latitude > lat)) continue;
      final cruce =
          a.longitude +
          (b.longitude - a.longitude) *
              (lat - a.latitude) /
              (b.latitude - a.latitude);
      if (punto.longitude < cruce) dentro = !dentro;
    }
    return dentro;
  }

  /// Suroeste y noreste del campus, con margen para mostrar su entorno.
  late final List<LatLng> limitesCamara = [
    LatLng(
      perimetro.map((p) => p.latitude).reduce(math.min) - 0.03,
      perimetro.map((p) => p.longitude).reduce(math.min) - 0.03,
    ),
    LatLng(
      perimetro.map((p) => p.latitude).reduce(math.max) + 0.03,
      perimetro.map((p) => p.longitude).reduce(math.max) + 0.03,
    ),
  ];
}
