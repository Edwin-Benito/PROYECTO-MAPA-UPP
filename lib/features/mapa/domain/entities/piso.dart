/// Entidad de dominio: Piso de un edificio.
class Piso {
  /// Identificador único del piso.
  final String id;

  /// Identificador del edificio al que pertenece este piso.
  final String edificioId;

  /// Número del piso (ej. 1, 2, 3...).
  final int numero;

  /// Nombre del piso (ej. "Planta baja", "Segundo piso").
  final String nombre;

  /// Indica si el piso está activo y debe mostrarse.
  final bool activo;

  const Piso({
    required this.id,
    required this.edificioId,
    required this.numero,
    required this.nombre,
    this.activo = true,
  });

  /// Crea una copia del piso con los campos indicados reemplazados.
  Piso copyWith({
    String? id,
    String? edificioId,
    int? numero,
    String? nombre,
    bool? activo,
  }) {
    return Piso(
      id: id ?? this.id,
      edificioId: edificioId ?? this.edificioId,
      numero: numero ?? this.numero,
      nombre: nombre ?? this.nombre,
      activo: activo ?? this.activo,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Piso &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          edificioId == other.edificioId &&
          numero == other.numero &&
          nombre == other.nombre &&
          activo == other.activo;

  @override
  int get hashCode => Object.hash(id, edificioId, numero, nombre, activo);

  @override
  String toString() => 'Piso(id: $id, edificioId: $edificioId, numero: $numero)';
}
