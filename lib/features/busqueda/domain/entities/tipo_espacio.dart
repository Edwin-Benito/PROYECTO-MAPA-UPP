/// Entidad de dominio que representa un tipo de espacio.
class TipoEspacio {
  /// Identificador único del tipo de espacio.
  final String id;

  /// Nombre del tipo de espacio.
  final String nombre;

  /// Categoría a la que pertenece este tipo.
  final String categoria;

  /// Nombre del ícono asociado (para mostrar en UI).
  final String icono;

  const TipoEspacio({
    required this.id,
    required this.nombre,
    required this.categoria,
    required this.icono,
  });

  /// Crea una [TipoEspacio] a partir del JSON de su DTO.
  factory TipoEspacio.fromDto(Map<String, dynamic> dto) {
    return TipoEspacio(
      id: dto['id'] as String? ?? '',
      nombre: dto['nombre'] as String? ?? '',
      categoria: dto['categoria'] as String? ?? '',
      icono: dto['icono'] as String? ?? '',
    );
  }

  @override
  String toString() => 'TipoEspacio(id: $id, nombre: $nombre, categoria: $categoria, icono: $icono)';
}