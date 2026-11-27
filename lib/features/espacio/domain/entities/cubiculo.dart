/// Entidad de dominio: Cubículo dentro de un espacio.
///
/// Permite modelar despachos de profesores dentro de una oficina o salón,
/// donde cada cubículo tiene su propio nombre de ocupante y número.
class Cubiculo {
  /// Identificador único del cubículo.
  final String id;

  /// Identificador del espacio padre (ej. "Oficina de Profesores").
  final String espacioId;

  /// Número del cubículo (ej. "C-301").
  final String numeroCubiculo;

  /// Nombre del ocupante del cubículo (ej. "María López").
  final String nombreOcupante;

  /// Indica si el cubículo está activo.
  final bool activo;

  const Cubiculo({
    required this.id,
    required this.espacioId,
    required this.numeroCubiculo,
    required this.nombreOcupante,
    this.activo = true,
  });

  /// Crea una copia del cubículo con los campos indicados reemplazados.
  Cubiculo copyWith({
    String? id,
    String? espacioId,
    String? numeroCubiculo,
    String? nombreOcupante,
    bool? activo,
  }) {
    return Cubiculo(
      id: id ?? this.id,
      espacioId: espacioId ?? this.espacioId,
      numeroCubiculo: numeroCubiculo ?? this.numeroCubiculo,
      nombreOcupante: nombreOcupante ?? this.nombreOcupante,
      activo: activo ?? this.activo,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Cubiculo &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'Cubiculo(id: $id, espacioId: $espacioId, numero: $numeroCubiculo, ocupante: $nombreOcupante)';
}
