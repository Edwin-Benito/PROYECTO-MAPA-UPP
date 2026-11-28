import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

enum EstiloMapa {
  calles('Calles', Icons.map_outlined, MapboxStyles.MAPBOX_STREETS),
  satelite('Satélite', Icons.satellite_alt_outlined, MapboxStyles.SATELLITE),
  relieve('Relieve', Icons.terrain_outlined, MapboxStyles.OUTDOORS);

  const EstiloMapa(this.nombre, this.icono, this.uri);

  final String nombre;
  final IconData icono;
  final String uri;
}
