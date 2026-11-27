import 'package:latlong2/latlong.dart';

/// Centro aproximado del campus de la Universidad Politécnica de Pachuca.
const LatLng kCentroCampus = LatLng(19.9803, -98.6853);

/// Zoom inicial del mapa del campus.
const double kZoomCampus = 16.6;

/// Vértices del perímetro del campus (A-F) extraídos de `docs/UPP.kml`.
///
/// El arreglo está cerrado: el último punto repite el primero para que el
/// polígono quede completo.
const List<LatLng> kPerimetroUpp = [
  LatLng(19.97737891390045, -98.68579657001486), // A
  LatLng(19.97915779473003, -98.68515283720981), // B
  LatLng(19.97830454470597, -98.68261842037501), // C
  LatLng(19.98132658742261, -98.6817663769675), // D
  LatLng(19.98237880246438, -98.68543642920623), // E
  LatLng(19.97785574223694, -98.68717126439702), // F
  LatLng(19.97737891390045, -98.68579657001486), // A (cierre)
];

/// Extrae un [LatLng] de las coordenadas JSON de un edificio.
///
/// Devuelve `null` si el registro no tiene `lat`/`lng` numéricos.
LatLng? puntoDeCoordenadas(Map<String, dynamic>? coordenadas) {
  if (coordenadas == null) return null;
  final lat = coordenadas['lat'];
  final lng = coordenadas['lng'];
  if (lat is num && lng is num) {
    return LatLng(lat.toDouble(), lng.toDouble());
  }
  return null;
}
