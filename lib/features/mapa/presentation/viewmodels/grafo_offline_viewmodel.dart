import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/routing/routing_providers.dart';
import '../../domain/repositories/gestion_grafo.dart';
import '../../domain/repositories/routing_service.dart';
import 'ruta_viewmodel.dart';

final grafoOfflineViewModelProvider =
    NotifierProvider<GrafoOfflineViewModel, AsyncValue<EstadoGrafoOffline?>>(
      GrafoOfflineViewModel.new,
    );

class GrafoOfflineViewModel extends Notifier<AsyncValue<EstadoGrafoOffline?>> {
  bool _polling = false;

  @override
  AsyncValue<EstadoGrafoOffline?> build() => const AsyncData(null);

  GestionGrafo get _gestion => ref.read(gestionGrafoProvider);

  Future<EstadoGrafoOffline> consultar() => _ejecutar(_gestion.consultar);

  Future<EstadoGrafoOffline> descargar(Uri fuente) async {
    if (_polling || ref.read(cambioGrafoProvider)) {
      throw const ErrorGrafo(TipoErrorGrafo.ocupado);
    }
    _polling = true;
    final gestion = _gestion;
    var finalizada = false;
    var consultaPendiente = false;
    final timer = Timer.periodic(const Duration(milliseconds: 300), (_) async {
      if (finalizada || consultaPendiente || !ref.mounted) return;
      consultaPendiente = true;
      try {
        final progreso = await gestion.consultar();
        if (!finalizada && ref.mounted) state = AsyncData(progreso);
      } on ErrorGrafo {
        // El resultado de descargar conserva el error definitivo.
      } finally {
        consultaPendiente = false;
      }
    });
    try {
      return await _ejecutar(() => gestion.descargar(fuente));
    } finally {
      finalizada = true;
      _polling = false;
      timer.cancel();
    }
  }

  Future<EstadoGrafoOffline> cancelar() => _ejecutar(_gestion.cancelar);

  Future<EstadoGrafoOffline> activar() => _cambiar(_gestion.activar);
  Future<EstadoGrafoOffline> revertir() => _cambiar(_gestion.revertir);

  Future<EstadoGrafoOffline> _cambiar(
    Future<EstadoGrafoOffline> Function() accion,
  ) async {
    if (_polling || ref.read(cambioGrafoProvider)) {
      throw const ErrorGrafo(TipoErrorGrafo.ocupado);
    }
    if (ref.read(motorRutaProvider) != MotorRuta.offline ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      throw const ErrorGrafo(TipoErrorGrafo.plataforma);
    }
    final navegacion = ref.read(rutaViewModelProvider);
    if (navegacion.paso != null) {
      throw const ErrorGrafo(TipoErrorGrafo.guiadoActivo);
    }
    final cambio = ref.read(cambioGrafoProvider.notifier)..establecer(true);
    try {
      // Invalida resultados en vuelo antes de encolar la sustitución nativa.
      if (navegacion.activo) {
        ref.read(rutaViewModelProvider.notifier).cancelarRuta();
      }
      return await _ejecutar(accion);
    } finally {
      if (ref.mounted) cambio.establecer(false);
    }
  }

  Future<EstadoGrafoOffline> _ejecutar(
    Future<EstadoGrafoOffline> Function() accion,
  ) async {
    try {
      final resultado = await accion();
      if (ref.mounted) state = AsyncData(resultado);
      return resultado;
    } catch (error, stack) {
      if (ref.mounted) state = AsyncError(error, stack);
      rethrow;
    }
  }
}
