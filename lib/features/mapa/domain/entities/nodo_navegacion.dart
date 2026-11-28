import 'package:latlong2/latlong.dart';

/// Entidad de dominio: Nodo del grafo de navegación.
///
/// Representa un punto en el grafo peatonal del campus. Puede ser un nodo
/// del perímetro (A-F) o un nodo de acceso de un edificio.
class NodoNavegacion {
  /// Identificador único del nodo.
  final String id;

  /// Identificador del edificio al que pertenece el nodo.
  final String edificioId;

  /// Identificador del piso al que pertenece el nodo.
  final String pisoId;

  /// Longitud (x) del nodo.
  final double lng;

  /// Latitud (y) del nodo.
  final double lat;

  /// Tipo de nodo: `paso`, `acceso`, `interseccion`.
  final String tipoNodo;

  /// Indica si el nodo es accesible.
  final bool accesible;

  const NodoNavegacion({
    required this.id,
    required this.edificioId,
    required this.pisoId,
    required this.lng,
    required this.lat,
    this.tipoNodo = 'paso',
    this.accesible = true,
  });

  /// Devuelve la coordenada como [LatLng] para representarla en el mapa.
  LatLng get latLng => LatLng(lat, lng);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NodoNavegacion &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'NodoNavegacion(id: $id, edificioId: $edificioId, lng: $lng, lat: $lat)';
}
