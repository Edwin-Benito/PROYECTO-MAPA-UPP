import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:potro_routing_poc/route_data.dart';

void main() {
  final references = Directory('../../../routing/data/probes/run-3fqh13zt');

  for (final entry in {
    'origen-edificio-candidato': (414.0, 292.401, 10),
    'origen-gps-simulado': (308.0, 217.432, 4),
    'control-red': (1609.0, 1136.329, 3),
  }.entries) {
    test('lee referencia HTTP ${entry.key}', () {
      final fixture = File(
        '${references.path}/${entry.key}.route.response.json',
      );
      final response = jsonDecode(fixture.readAsStringSync()) as Map;
      final route = readRoute(jsonEncode(response['body']));
      expect(route.meters, closeTo(entry.value.$1, .001));
      expect(route.seconds, closeTo(entry.value.$2, .001));
      expect(route.maneuvers, entry.value.$3);
    });
  }

  test('rechaza respuesta sin ruta', () {
    expect(() => readRoute('{"error_code":442}'), throwsFormatException);
  });

  test('percentiles por rango más próximo sin alterar el orden original', () {
    final samples = List.generate(30, (i) => (30 - i).toDouble());
    expect(latencies(samples), (p50: 15.0, p95: 29.0));
    expect(samples.first, 30.0);
  });
}
