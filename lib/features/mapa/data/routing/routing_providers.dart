import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../domain/repositories/gestion_grafo.dart';
import '../../domain/repositories/routing_service.dart';
import 'cobertura_grafo.dart';
import 'gestion_grafo_android.dart';
import 'valhalla_local_routing_service.dart';
import 'valhalla_routing_service.dart';

final motorRutaProvider = Provider<MotorRuta?>((ref) {
  return switch (const String.fromEnvironment(
    'VALHALLA_ENGINE',
    defaultValue: 'http',
  )) {
    'http' => MotorRuta.http,
    'offline' => MotorRuta.offline,
    _ => null,
  };
});

// El motor local obtiene sus límites del grafo instalado al inicializarse.
final coberturaPreviaRutaProvider = Provider<CoberturaGrafo?>((ref) {
  return ref.watch(motorRutaProvider) == MotorRuta.http
      ? ref.watch(coberturaGrafoProvider)
      : null;
});

final configuracionRutaProvider = Provider<TipoErrorRuta?>((ref) {
  return switch (ref.watch(motorRutaProvider)) {
    MotorRuta.offline
        when kIsWeb || defaultTargetPlatform != TargetPlatform.android =>
      TipoErrorRuta.plataformaNoCompatible,
    MotorRuta.offline => null,
    MotorRuta.http
        when ref.watch(urlValhallaProvider) != null &&
            ref.watch(coberturaGrafoProvider) != null =>
      null,
    _ => TipoErrorRuta.configuracion,
  };
});

final routingServiceProvider = Provider<RoutingService>((ref) {
  switch (ref.watch(motorRutaProvider)) {
    case MotorRuta.offline:
      return ValhallaLocalRoutingService(
        esAndroid: !kIsWeb && defaultTargetPlatform == TargetPlatform.android,
      );
    case MotorRuta.http:
      final cliente = http.Client();
      ref.onDispose(cliente.close);
      return ValhallaRoutingService(
        cliente,
        ref.watch(urlValhallaProvider),
        cobertura: ref.watch(coberturaGrafoProvider),
      );
    case null:
      return const _MotorSinConfigurar();
  }
});

final class _MotorSinConfigurar implements RoutingService {
  const _MotorSinConfigurar();

  @override
  Future<ResultadoRuta> calcular({
    required OrigenRuta origen,
    required AccesoExterior destino,
  }) async => throw const ErrorRuta(TipoErrorRuta.configuracion);
}

final gestionGrafoProvider = Provider<GestionGrafo>((ref) {
  return GestionGrafoAndroid(
    disponible:
        ref.watch(motorRutaProvider) == MotorRuta.offline &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android,
  );
});

final cambioGrafoProvider = NotifierProvider<CambioGrafo, bool>(
  CambioGrafo.new,
);

class CambioGrafo extends Notifier<bool> {
  @override
  bool build() => false;

  void establecer(bool activo) => state = activo;
}
