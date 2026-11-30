enum FaseGrafo {
  disponible,
  consultando,
  descargando,
  verificando,
  preparado,
  activando,
  actualizado,
  recuperando,
  error,
}

enum OrigenGrafo { apk, descarga }

enum RecuperacionGrafo {
  migrado,
  estadoReconstruido,
  candidatoAbandonado,
  versionAnterior,
  apk,
  activacionRevertida,
  activacionRecuperada,
  rollback,
}

enum TipoErrorGrafo {
  plataforma,
  motorNoIncluido,
  distribucionDeshabilitada,
  fuenteInvalida,
  ocupado,
  guiadoActivo,
  manifestInvalido,
  incompatible,
  claveDesconocida,
  firmaInvalida,
  versionRepetida,
  tamanoInvalido,
  hashInvalido,
  sinEspacio,
  cancelado,
  tiempoAgotado,
  red,
  almacenamiento,
  candidatoAusente,
  rollbackNoDisponible,
  pruebaNativa,
  recuperacion,
  motor,
  respuestaInvalida,
}

final class ErrorGrafo implements Exception {
  const ErrorGrafo(this.tipo);

  final TipoErrorGrafo tipo;
}

typedef EstadoGrafoOffline = ({
  FaseGrafo fase,
  int? activa,
  int? anterior,
  int? candidata,
  OrigenGrafo? origen,
  int recibidos,
  int total,
  bool permiteRollback,
  bool distribucionHabilitada,
  RecuperacionGrafo? recuperacion,
  TipoErrorGrafo? error,
});

abstract interface class GestionGrafo {
  Future<EstadoGrafoOffline> consultar();
  Future<EstadoGrafoOffline> descargar(Uri fuente);
  Future<EstadoGrafoOffline> cancelar();
  Future<EstadoGrafoOffline> activar();
  Future<EstadoGrafoOffline> revertir();
}
