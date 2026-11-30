import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:potro_mapa/features/mapa/data/routing/routing_providers.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/gestion_grafo.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/routing_service.dart';
import 'package:potro_mapa/features/mapa/presentation/viewmodels/grafo_offline_viewmodel.dart';

Future<void> main() async {
  if (!kDebugMode) throw StateError('El laboratorio requiere debug.');
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  final message = ValueNotifier('Comprobando el grafo activo');
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xFFFFFFFF),
        child: Center(
          child: ValueListenableBuilder<String>(
            valueListenable: message,
            builder: (_, text, _) =>
                Text(text, style: const TextStyle(color: Color(0xFF49176D))),
          ),
        ),
      ),
    ),
  );
  try {
    await _execute(container, message);
  } catch (error) {
    final detail = error is ErrorGrafo ? error.tipo.name : error.toString();
    message.value = 'GRAFO LAB ERROR $detail';
    debugPrint(message.value);
  } finally {
    container.dispose();
  }
}

Future<void> _execute(
  ProviderContainer container,
  ValueNotifier<String> message,
) async {
  const url = String.fromEnvironment('GRAPH_LAB_URL');
  const action = String.fromEnvironment(
    'GRAPH_LAB_ACTION',
    defaultValue: 'status',
  );
  final graph = container.read(grafoOfflineViewModelProvider.notifier);
  final routing = container.read(routingServiceProvider);

  Future<void> route(int? version) async {
    final result = await routing.calcular(
      origen: OrigenGps(
        const LatLng(19.98166465, -98.68282640000001),
        5,
        DateTime.now(),
      ),
      destino: (
        id: 'control-red',
        edificioId: 'laboratorio',
        coordenadas: const LatLng(19.96941455, -98.6895317),
      ),
    );
    _ensure(
      result.contexto?.cobertura.distribucion == version &&
          result.distanciaMetros == 1609 &&
          result.instrucciones.length == 3,
      'La sonda de referencia no coincide con la versión $version.',
    );
    debugPrint('GRAFO LAB ruta v$version ${result.distanciaMetros} m');
  }

  var status = await graph.consultar();
  final before = status.activa;
  await route(before);
  if (action == 'activate' || action == 'prepare') {
    final pending = graph.descargar(Uri.parse(url));
    // Await both so an error in either operation is observed promptly.
    final prepared = await Future.wait<Object>([
      pending,
      route(before).then((_) => true),
    ]);
    status = prepared.first as EstadoGrafoOffline;
    final candidate = status.candidata;
    _ensure(candidate != null, 'Falta el candidato.');
    if (action == 'activate') {
      status = await graph.activar();
      _ensure(
        status.activa == candidate && status.anterior == before,
        'Activación incorrecta.',
      );
      await route(candidate);
    }
  } else if (action == 'rollback') {
    final previous = status.anterior;
    _ensure(previous != null, 'Falta la versión anterior.');
    status = await graph.revertir();
    _ensure(
      status.activa == previous && status.anterior == before,
      'Rollback incorrecto.',
    );
    await route(previous);
  } else {
    _ensure(action == 'status', 'Acción de laboratorio desconocida.');
  }
  message.value =
      'GRAFO LAB OK $action activa=${status.activa} anterior=${status.anterior} '
      'candidata=${status.candidata} recuperacion=${status.recuperacion?.name}';
  debugPrint(message.value);
}

void _ensure(bool condition, String detail) {
  if (!condition) throw StateError(detail);
}
