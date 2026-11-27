import 'package:latlong2/latlong.dart';

/// Centro aproximado del campus de la Universidad Politécnica de Pachuca.
const LatLng kCentroCampus = LatLng(19.978834, -98.686249);

/// Zoom inicial del mapa del campus.
const double kZoomCampus = 15;
const double kZoomMinimo = 14;
const double kZoomMaximo = 20;

/// Extrae un [LatLng] de las coordenadas JSON de un edificio.
///
/// Devuelve `null` si el registro no tiene `lat`/`lng` numéricos.
LatLng? puntoDeCoordenadas(Map<String, dynamic>? coordenadas) {
  if (coordenadas == null) return null;
  final lat = coordenadas['lat'];
  final lng = coordenadas['lng'];
  if (lat is num &&
      lng is num &&
      lat.isFinite &&
      lat.abs() <= 90 &&
      lng.isFinite &&
      lng.abs() <= 180) {
    return LatLng(lat.toDouble(), lng.toDouble());
  }
  return null;
}
