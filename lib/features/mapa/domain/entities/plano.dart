/// Entidad de dominio: Plano de un piso.
///
/// Contiene la metadata del plano (versión, URL, formato) y la fecha en que
/// fue publicado.
class Plano {
  /// Identificador único del plano.
  final String id;

  /// Identificador del piso al que pertenece este plano.
  final String pisoId;

  /// Versión del plano (incremental).
  final int version;

  /// URL pública del archivo del plano.
  final String url;

  /// Formato del archivo (ej. "pdf", "png", "dwg").
  final String formato;

  /// Fecha y hora en que se publicó esta versión del plano.
  final DateTime? publicadoEn;

  const Plano({
    required this.id,
    required this.pisoId,
    required this.version,
    required this.url,
    required this.formato,
    this.publicadoEn,
  });

  /// Crea una copia del plano con los campos indicados reemplazados.
  Plano copyWith({
    String? id,
    String? pisoId,
    int? version,
    String? url,
    String? formato,
    DateTime? publicadoEn,
  }) {
    return Plano(
      id: id ?? this.id,
      pisoId: pisoId ?? this.pisoId,
      version: version ?? this.version,
      url: url ?? this.url,
      formato: formato ?? this.formato,
      publicadoEn: publicadoEn ?? this.publicadoEn,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Plano &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          pisoId == other.pisoId &&
          version == other.version &&
          url == other.url &&
          formato == other.formato &&
          publicadoEn == other.publicadoEn;

  @override
  int get hashCode =>
      Object.hash(id, pisoId, version, url, formato, publicadoEn);

  @override
  String toString() => 'Plano(id: $id, pisoId: $pisoId, version: $version)';
}
