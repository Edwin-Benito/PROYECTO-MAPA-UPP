import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/repositories/routing_service.dart';

export '../../domain/repositories/routing_service.dart' show CoberturaGrafo;

final coberturaGrafoProvider = Provider<CoberturaGrafo?>((ref) {
  return CoberturaGrafo.leer(
    const String.fromEnvironment('VALHALLA_GRAPH_SHA256'),
    const String.fromEnvironment('VALHALLA_GRAPH_BBOX'),
  );
});
