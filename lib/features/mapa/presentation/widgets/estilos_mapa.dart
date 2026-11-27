import 'package:flutter/material.dart';

import 'package:potro_mapa/core/config/app_config.dart';
import 'package:potro_mapa/core/tema/tema.dart';

/// Estilos de mapa disponibles en la pantalla principal.
enum EstiloMapa {
  /// Teselas estándar de OpenStreetMap (sin token).
  openStreetMap,

  /// Mapa de calles de Mapbox.
  calles,

  /// Imagen satelital de Mapbox.
  satelite,

  /// Mapa topográfico/relieve de Mapbox.
  relieve,
}

/// Configuración de una capa base del mapa.
class CapaMapa {
  const CapaMapa({
    required this.estilo,
    required this.nombre,
    required this.descripcion,
    required this.icono,
    required this.urlTemplate,
    required this.atribucion,
    required this.maxZoom,
    required this.requiereToken,
    required this.color,
  });

  /// Identificador del estilo.
  final EstiloMapa estilo;

  /// Nombre visible en el selector.
  final String nombre;

  /// Texto breve que explica la capa.
  final String descripcion;

  /// Icono representativo.
  final IconData icono;

  /// Plantilla de URL de las teselas.
  final String urlTemplate;

  /// Atribución legal que debe mostrarse sobre el mapa.
  final String atribucion;

  /// Zoom máximo nativo de la capa.
  final int maxZoom;

  /// Indica si la capa necesita `MAPBOX_ACCESS_TOKEN`.
  final bool requiereToken;

  /// Color de acento para la vista previa del selector.
  final Color color;
}

/// Devuelve las capas disponibles según la configuración actual.
///
/// OpenStreetMap siempre está disponible. Las capas de Mapbox se incluyen
/// aunque falte el token para poder explicar al usuario cómo configurarlo;
/// el selector las muestra deshabilitadas en ese caso.
List<CapaMapa> capasMapaDisponibles() {
  final token = AppConfig.mapboxAccessToken;

  String mapbox(String estilo) =>
      'https://api.mapbox.com/styles/v1/mapbox/$estilo/tiles/256/'
      '{z}/{x}/{y}?access_token=$token';

  return [
    const CapaMapa(
      estilo: EstiloMapa.openStreetMap,
      nombre: 'OpenStreetMap',
      descripcion: 'Mapa de calles abierto y gratuito',
      icono: Icons.public,
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      atribucion: '© OpenStreetMap contributors',
      maxZoom: 19,
      requiereToken: false,
      color: moradoUpp,
    ),
    CapaMapa(
      estilo: EstiloMapa.calles,
      nombre: 'Calles',
      descripcion: 'Mapa urbano de Mapbox',
      icono: Icons.map_outlined,
      urlTemplate: mapbox('streets-v12'),
      atribucion: '© Mapbox © OpenStreetMap',
      maxZoom: 20,
      requiereToken: true,
      color: const Color(0xFF1D6FA5),
    ),
    CapaMapa(
      estilo: EstiloMapa.satelite,
      nombre: 'Satélite',
      descripcion: 'Imagen aérea del campus',
      icono: Icons.satellite_alt_outlined,
      urlTemplate: mapbox('satellite-v9'),
      atribucion: '© Mapbox © Maxar',
      maxZoom: 20,
      requiereToken: true,
      color: const Color(0xFF2E7D32),
    ),
    CapaMapa(
      estilo: EstiloMapa.relieve,
      nombre: 'Relieve',
      descripcion: 'Curvas de nivel y terreno',
      icono: Icons.terrain_outlined,
      urlTemplate: mapbox('outdoors-v12'),
      atribucion: '© Mapbox © OpenStreetMap',
      maxZoom: 20,
      requiereToken: true,
      color: doradoUpp,
    ),
  ];
}

/// Busca la capa correspondiente a [estilo].
CapaMapa capaPorEstilo(EstiloMapa estilo) {
  return capasMapaDisponibles().firstWhere(
    (capa) => capa.estilo == estilo,
    orElse: () => capasMapaDisponibles().first,
  );
}
