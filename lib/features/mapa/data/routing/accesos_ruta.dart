import 'dart:convert';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/entities/edificio.dart';
import '../../domain/repositories/routing_service.dart';

const rutasDePrueba =
    kDebugMode && bool.fromEnvironment('VALHALLA_TEST_ACCESS');

final accesosRutaProvider =
    FutureProvider<Map<String, ({String id, LatLng coordenadas})>>(
      (ref) async => leerAccesosRuta(
        await rootBundle.loadString('assets/geo/access_points.geojson'),
        incluirCandidatos: rutasDePrueba,
      ),
    );

// Candidatos utilizados en las sondas reales de 3A. Conservan los IDs y
// coordenadas publicados en el KML, y se activan solo en el laboratorio.
const _candidatos = {'0820DF5981433C3CD616', '00BD124694433C3F057C'};

Map<String, ({String id, LatLng coordenadas})> leerAccesosRuta(
  String geojson, {
  bool incluirCandidatos = false,
}) {
  final accesos = <String, ({String id, LatLng coordenadas})>{};
  final laboratorio = <String, ({String id, LatLng coordenadas})>{};
  for (final elemento in jsonDecode(geojson)['features'] as List) {
    final id = elemento['id'];
    final propiedades = elemento['properties'];
    final codigo = propiedades['building_code'];
    if (id is! String ||
        codigo is! String ||
        (codigo == 'BIB-01' && propiedades['level'] == 2)) {
      continue;
    }
    final verificado =
        propiedades['routing_destination'] == true &&
        propiedades['exterior_status'] == 'verified';
    if (!verificado && !(incluirCandidatos && _candidatos.contains(id))) {
      continue;
    }
    final geo = elemento['geometry'];
    if (geo['type'] != 'Point') continue;
    final punto = geo['coordinates'];
    if (punto is! List || punto.length < 2) continue;
    final x = punto[0], y = punto[1];
    if (x is! num ||
        y is! num ||
        !x.isFinite ||
        !y.isFinite ||
        x.abs() > 180 ||
        y.abs() > 90) {
      continue;
    }
    (verificado ? accesos : laboratorio).putIfAbsent(
      propiedades['level'] is int ? '$codigo@${propiedades['level']}' : codigo,
      () => (id: id, coordenadas: LatLng(y.toDouble(), x.toDouble())),
    );
  }
  return Map.unmodifiable({...laboratorio, ...accesos});
}

AccesoExterior? resolverAcceso(
  List<Edificio> edificios,
  Map<String, ({String id, LatLng coordenadas})> accesos,
  String? edificioId, {
  int? nivel,
}) {
  final edificio = edificios
      .where((e) => e.id == edificioId && e.activo)
      .firstOrNull;
  final codigo = edificio?.codigo.trim().toUpperCase();
  final acceso =
      (nivel == null ? null : accesos['$codigo@$nivel']) ?? accesos[codigo];
  return edificio == null || acceso == null
      ? null
      : (
          id: acceso.id,
          edificioId: edificio.id,
          coordenadas: acceso.coordenadas,
        );
}
