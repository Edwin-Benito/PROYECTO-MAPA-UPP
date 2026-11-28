import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/repositories/routing_service.dart';

final coberturaGrafoProvider = Provider<CoberturaGrafo?>((ref) {
  return CoberturaGrafo.leer(
    const String.fromEnvironment('VALHALLA_GRAPH_SHA256'),
    const String.fromEnvironment('VALHALLA_GRAPH_BBOX'),
  );
});

/// Envolvente de extracción asociada al SHA-256 del PBF. La red puede
/// tener discontinuidades dentro del rectángulo.
final class CoberturaGrafo {
  const CoberturaGrafo._(this.version, this.suroeste, this.noreste);
  final String version;
  final LatLng suroeste, noreste;

  static CoberturaGrafo? leer(String version, String bbox) {
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(version)) return null;
    final partes = bbox.split(',').map(double.tryParse).toList();
    if (partes case [
      final double oeste,
      final double sur,
      final double este,
      final double norte,
    ]) {
      final so = LatLng(sur, oeste);
      final ne = LatLng(norte, este);
      if (coordenadaValida(so) &&
          coordenadaValida(ne) &&
          oeste < este &&
          sur < norte) {
        return CoberturaGrafo._(version, so, ne);
      }
    }
    return null;
  }

  bool contiene(LatLng punto) =>
      coordenadaValida(punto) &&
      punto.latitude >= suroeste.latitude &&
      punto.latitude <= noreste.latitude &&
      punto.longitude >= suroeste.longitude &&
      punto.longitude <= noreste.longitude;
}
