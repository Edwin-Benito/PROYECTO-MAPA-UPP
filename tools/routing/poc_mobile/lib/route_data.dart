import 'dart:convert';

typedef RouteSummary = ({double meters, double seconds, int maneuvers});

RouteSummary readRoute(String body) {
  final decoded = jsonDecode(body);
  if (decoded is! Map || decoded['trip'] is! Map) {
    throw const FormatException('Falta trip en la respuesta');
  }
  final trip = decoded['trip'] as Map;
  final summary = trip['summary'];
  final legs = trip['legs'];
  if (trip['status'] != 0 ||
      trip['units'] != 'kilometers' ||
      summary is! Map ||
      legs is! List ||
      legs.isEmpty) {
    throw const FormatException('Resumen, estado o unidades inválidos');
  }
  final meters = _measure(summary['length']) * 1000;
  final seconds = _measure(summary['time']);
  var count = 0;
  for (final leg in legs) {
    if (leg is! Map ||
        leg['shape'] is! String ||
        (leg['shape'] as String).isEmpty ||
        leg['maneuvers'] is! List ||
        (leg['maneuvers'] as List).isEmpty) {
      throw const FormatException('Falta geometría o maniobras');
    }
    for (final maneuver in leg['maneuvers'] as List) {
      if (maneuver is! Map ||
          maneuver['instruction'] is! String ||
          (maneuver['instruction'] as String).trim().isEmpty) {
        throw const FormatException('Falta el texto de una maniobra');
      }
      count++;
    }
  }
  return (meters: meters, seconds: seconds, maneuvers: count);
}

double _measure(Object? input) {
  if (input is! num || !input.isFinite || input < 0) {
    throw const FormatException('Medida inválida');
  }
  return input.toDouble();
}

({double p50, double p95}) latencies(List<double> samples) {
  if (samples.isEmpty) throw ArgumentError('Se necesitan muestras');
  final sorted = samples.toList()..sort();
  double percentile(double p) => sorted[(p * sorted.length).ceil() - 1];
  return (p50: percentile(.5), p95: percentile(.95));
}
