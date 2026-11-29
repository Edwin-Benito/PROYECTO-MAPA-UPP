import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'route_data.dart';

void main() => runApp(const MaterialApp(home: RoutingPoc()));

const _channel = MethodChannel('potro/routing_poc');
const _positive = [
  'origen-edificio-candidato',
  'origen-gps-simulado',
  'control-red',
];

class RoutingPoc extends StatefulWidget {
  const RoutingPoc({super.key});

  @override
  State<RoutingPoc> createState() => _RoutingPocState();
}

class _RoutingPocState extends State<RoutingPoc> {
  final _report = <String, Object?>{};
  final _lines = <String>[];
  Map<String, dynamic>? _requests;
  bool _ready = false;
  bool _busy = false;
  bool _allProbesSucceeded = false;

  Future<Map<String, Object?>> _map(
    String method, [
    Map<String, Object?>? arguments,
  ]) async =>
      (await _channel.invokeMapMethod<String, Object?>(method, arguments))!;

  Future<void> _run(Future<void> Function() operation) async {
    setState(() => _busy = true);
    try {
      await operation();
    } catch (error) {
      _lines.insert(0, _error(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _error(Object error) =>
      error is PlatformException ? '${error.code}: ${error.message}' : '$error';

  Future<void> _initialize() async {
    _ready = false;
    _allProbesSucceeded = false;
    _report.clear();
    _lines.clear();
    _requests = jsonDecode(
      await rootBundle.loadString('assets/generated/requests.json'),
    ) as Map<String, dynamic>;
    _report['beforeInit'] = await _map('environment');
    try {
      final init = await _map('initialize');
      _report['initialization'] = init;
      _lines.add(
        'Valhalla Mobile ${init['wrapper']} · núcleo fuente ${init['sourceEngine']}'
        ' · grafo ${init['graph']} · ${init['initMs']} ms',
      );
    } catch (error) {
      _report['initializationError'] = _error(error);
      rethrow;
    }
    _report['afterInit'] = await _map('environment');
    _ready = true;
    await _probes(cold: true);
  }

  Future<Map<String, Object?>> _route(Object? request) =>
      _map('route', {'request': jsonEncode(request)});

  Future<void> _probes({bool cold = false}) async {
    final results = <String, Object?>{};
    _report['routes'] = results;
    _allProbesSucceeded = false;
    var succeeded = 0;
    for (final name in _positive) {
      try {
        final result = await _route(_requests![name]);
        final raw = result['body'] as String;
        final summary = readRoute(raw);
        results[name] = {...result, 'body': jsonDecode(raw)};
        succeeded++;
        if (cold && name == _positive.first) {
          _report['firstRouteSinceInitMs'] = result['sinceInitMs'];
        }
        _lines.add(
          '$name · ${summary.meters.toStringAsFixed(0)} m · '
          '${summary.seconds.toStringAsFixed(1)} s · ${summary.maneuvers} maniobras'
          ' · ${(result['routeMs'] as num).toStringAsFixed(2)} ms',
        );
      } catch (error) {
        results[name] = {'error': _error(error)};
        _lines.add('$name · ${_error(error)}');
      }
    }
    _report['afterProbes'] = await _map('environment');
    _allProbesSucceeded = succeeded == _positive.length;
  }

  Future<void> _negatives() async {
    final results = await _map('negativeGraphChecks');
    final invalid = {
      'locations': [
        {'lat': 91, 'lon': 0},
        {'lat': 19, 'lon': -98},
      ],
    };
    final requests = {
      'invalid_coordinates': invalid,
      'out_of_coverage': _requests!['fuera-del-extracto'],
    };
    for (final entry in requests.entries) {
      try {
        await _route(entry.value);
        results[entry.key] = 'unexpected_success';
      } on PlatformException catch (error) {
        results[entry.key] = {'code': error.code, 'message': error.message};
      }
    }
    results['no_route'] = 'skipped_no_suitable_mapped_points';
    _report['negativeChecks'] = results;
    _lines.add('Negativos · ${jsonEncode(results)}');
  }

  Future<void> _benchmark() async {
    final samples = <double>[];
    final state = <String, Object?>{'samplesMs': samples};
    _report['benchmark'] = state;
    state['before'] = await _map('environment');
    try {
      for (var index = 0; index < 30; index++) {
        final result = await _route(_requests![_positive[index % 3]]);
        readRoute(result['body'] as String);
        samples.add((result['routeMs'] as num).toDouble());
      }
    } catch (error) {
      state['error'] = _error(error);
      rethrow;
    } finally {
      state['after'] = await _map('environment');
    }
    final stats = latencies(samples);
    state.addAll({'p50Ms': stats.p50, 'p95Ms': stats.p95});
    _lines.add(
      '30 cálculos · p50 ${stats.p50.toStringAsFixed(2)} ms · '
      'p95 ${stats.p95.toStringAsFixed(2)} ms',
    );
  }

  Future<void> _export() async {
    final report = const JsonEncoder.withIndent('  ').convert(_report);
    final path = await _channel.invokeMethod<String>('export', {
      'json': report,
    });
    _lines.add('Informe guardado en $path');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Valhalla offline · prueba Android')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            _busy ? 'Procesando…' : (_ready ? 'Motor listo' : 'Sin iniciar'),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: _busy ? null : () => _run(_initialize),
                child: const Text('Inicializar motor'),
              ),
              OutlinedButton(
                onPressed: _busy || !_ready ? null : () => _run(_probes),
                child: const Text('Calcular tres rutas'),
              ),
              OutlinedButton(
                onPressed: _busy || !_ready ? null : () => _run(_negatives),
                child: const Text('Probar errores'),
              ),
              OutlinedButton(
                onPressed: _busy || !_allProbesSucceeded
                    ? null
                    : () => _run(_benchmark),
                child: const Text('Medir 30 cálculos'),
              ),
              OutlinedButton(
                onPressed: _busy || _report.isEmpty
                    ? null
                    : () => _run(_export),
                child: const Text('Guardar informe JSON'),
              ),
            ],
          ),
          const Divider(),
          for (final line in _lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: SelectableText(line),
            ),
        ],
      ),
    ),
  );
}
