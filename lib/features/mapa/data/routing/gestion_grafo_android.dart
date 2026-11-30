import 'package:flutter/services.dart';

import '../../domain/repositories/gestion_grafo.dart';

const canalRutasOffline = MethodChannel('potro_mapa/rutas_offline');

final class GestionGrafoAndroid implements GestionGrafo {
  const GestionGrafoAndroid({required this.disponible});

  final bool disponible;

  @override
  Future<EstadoGrafoOffline> consultar() => _llamar('graphStatus');

  @override
  Future<EstadoGrafoOffline> descargar(Uri fuente) =>
      _llamar('downloadGraph', {'baseUrl': fuente.toString()});

  @override
  Future<EstadoGrafoOffline> cancelar() => _llamar('cancelGraphDownload');

  @override
  Future<EstadoGrafoOffline> activar() => _llamar('activateGraph');

  @override
  Future<EstadoGrafoOffline> revertir() => _llamar('rollbackGraph');

  Future<EstadoGrafoOffline> _llamar(
    String metodo, [
    Map<String, String>? argumentos,
  ]) async {
    if (!disponible) throw const ErrorGrafo(TipoErrorGrafo.plataforma);
    try {
      final datos = await canalRutasOffline.invokeMapMethod<String, Object?>(
        metodo,
        argumentos,
      );
      if (datos == null) {
        throw const ErrorGrafo(TipoErrorGrafo.respuestaInvalida);
      }
      return (
        fase: switch (datos['phase']) {
          'available' => FaseGrafo.disponible,
          'consulting' => FaseGrafo.consultando,
          'downloading' => FaseGrafo.descargando,
          'verifying' => FaseGrafo.verificando,
          'prepared' => FaseGrafo.preparado,
          'activating' => FaseGrafo.activando,
          'updated' => FaseGrafo.actualizado,
          'recovering' => FaseGrafo.recuperando,
          'error' => FaseGrafo.error,
          _ => throw const ErrorGrafo(TipoErrorGrafo.respuestaInvalida),
        },
        activa: datos['active'] as int?,
        anterior: datos['previous'] as int?,
        candidata: datos['candidate'] as int?,
        origen: switch (datos['origin']) {
          'apk' => OrigenGrafo.apk,
          'download' => OrigenGrafo.descarga,
          _ => null,
        },
        recibidos: datos['received'] as int,
        total: datos['total'] as int,
        permiteRollback: datos['canRollback'] as bool,
        distribucionHabilitada: datos['distributionEnabled'] as bool,
        recuperacion: switch (datos['recovery']) {
          'legacy_migrated' => RecuperacionGrafo.migrado,
          'state_rebuilt_updates_locked' =>
            RecuperacionGrafo.estadoReconstruido,
          'previous_recovered' => RecuperacionGrafo.versionAnterior,
          'apk_recovered' => RecuperacionGrafo.apk,
          'activation_reverted' => RecuperacionGrafo.activacionRevertida,
          'activation_recovered' => RecuperacionGrafo.activacionRecuperada,
          'local_rollback' => RecuperacionGrafo.rollback,
          _ => null,
        },
        error: datos['error'] == null ? null : _error(datos['error']),
      );
    } on MissingPluginException {
      throw const ErrorGrafo(TipoErrorGrafo.motorNoIncluido);
    } on PlatformException catch (error) {
      throw ErrorGrafo(_error(error.code));
    } on TypeError {
      throw const ErrorGrafo(TipoErrorGrafo.respuestaInvalida);
    }
  }
}

TipoErrorGrafo _error(Object? code) => switch (code) {
  'distribution_disabled' ||
  'updates_locked' => TipoErrorGrafo.distribucionDeshabilitada,
  'source_invalid' => TipoErrorGrafo.fuenteInvalida,
  'busy' || 'candidate_pending' => TipoErrorGrafo.ocupado,
  'manifest_invalid' => TipoErrorGrafo.manifestInvalido,
  'graph_incompatible' => TipoErrorGrafo.incompatible,
  'unknown_key' => TipoErrorGrafo.claveDesconocida,
  'signature_invalid' => TipoErrorGrafo.firmaInvalida,
  'replayed_version' || 'version_exists' => TipoErrorGrafo.versionRepetida,
  'size_invalid' => TipoErrorGrafo.tamanoInvalido,
  'hash_invalid' || 'graph_corrupt' => TipoErrorGrafo.hashInvalido,
  'space_low' => TipoErrorGrafo.sinEspacio,
  'cancelled' => TipoErrorGrafo.cancelado,
  'timeout' => TipoErrorGrafo.tiempoAgotado,
  'download_failed' || 'http_invalid' => TipoErrorGrafo.red,
  'storage_error' || 'graph_missing' => TipoErrorGrafo.almacenamiento,
  'candidate_missing' => TipoErrorGrafo.candidatoAusente,
  'rollback_unavailable' => TipoErrorGrafo.rollbackNoDisponible,
  'graph_probe_failed' => TipoErrorGrafo.pruebaNativa,
  'activation_failed' || 'recovery_failed' => TipoErrorGrafo.recuperacion,
  _ => TipoErrorGrafo.motor,
};
