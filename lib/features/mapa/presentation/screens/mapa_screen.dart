import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/features/mapa/presentation/viewmodels/mapa_viewmodel.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/buscador_flotante.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/tarjeta_edificios.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/selector_capas.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/pin_edificio.dart';
import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';
import 'package:potro_mapa/core/config/app_config.dart';
import 'package:potro_mapa/core/widgets/skeleton_loader.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/constantes_campus.dart';

// Estado interno para el screen de mapa.
class _MapaScreenState extends State<MapaScreen> {
  final MapController _mapController = MapController();
  String? _seleccionadoId;

  static const kCentroCampus = LatLng(19.978834, -98.686249);
  static const kZoomCampus = 15.0;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Se accederá al viewModel a través de Riverpod en la próxima fase.
    // Por ahora, construimos la estructura base del mapa.
    final todos = const <Edificio>[];
    final edificios = todos
        .where((e) => e.codigo.toUpperCase() != 'CAMPUS')
        .toList(growable: false);
    final conUbicacion = edificios
        .where((e) => puntoDeCoordenadas(e.coordenadas) != null)
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: moradoUpp,
        foregroundColor: fondo,
        title: const Text('Mapa UPP'),
        centerTitle: true,
      ),
      body: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: kCentroCampus,
          initialZoom: kZoomCampus,
          minZoom: 14,
          maxZoom: 20,
        ),
        children: [
          TileLayer(
            urlTemplate:
                'https://api.mapbox.com/styles/v1/mapbox/streets-v11/tiles/{z}/{x}/{y}?access_token=${AppConfig.mapboxAccessToken}',
            userAgentPackageName: 'com.example.potro_mapa',
            maxNativeZoom: 19,
          ),
          PolygonLayer(
            polygons: [
              Polygon(
                points: kPerimetroUpp,
                color: moradoUpp.withValues(alpha: 0.10),
                borderColor: moradoUpp,
                borderStrokeWidth: 3,
                label: 'Campus UPP',
                labelStyle: const TextStyle(
                  color: moradoUpp,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static LatLng? puntoDeCoordenadas(Map<String, dynamic>? coordenadas) {
    if (coordenadas == null) return null;
    final lat = coordenadas['lat'] as num?;
    final lng = coordenadas['lng'] as num?;
    if (lat == null || lng == null) return null;
    return LatLng(lat.toDouble(), lng.toDouble());
  }
}

/// Pantalla principal del mapa interactivo de la UPP.
class MapaScreen extends StatefulWidget {
  const MapaScreen({super.key});

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}