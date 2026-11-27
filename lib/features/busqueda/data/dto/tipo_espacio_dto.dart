/// DTO (Data Transfer Object) para un tipo de espacio.
///
/// Representa la estructura devuelta por la tabla `catalogo.tipos_espacio`
/// de Supabase. Sirve para mapear entre la respuesta JSON y la entidad de
/// dominio [TipoEspacio].
class TipoEspacioDTO {
  final String id;
  final String nombre;
  final String categoria;
  final String icono;

  const TipoEspacioDTO({
    required this.id,
    required this.nombre,
    required this.categoria,
    required this.icono,
  });

  /// Crea una [TipoEspacioDTO] a partir de un JSON (Map).
  factory TipoEspacioDTO.fromJson(Map<String, dynamic> json) {
    return TipoEspacioDTO(
      id: json['id'] as String? ?? '',
      nombre: json['nombre'] as String? ?? '',
      categoria: json['categoria'] as String? ?? '',
      icono: json['icono'] as String? ?? '',
    );
  }

  /// Convierte esta [TipoEspacioDTO] a un Map (JSON).
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'categoria': categoria,
      'icono': icono,
    };
  }

  @override
  String toString() => 'TipoEspacioDTO(id: $id, nombre: $nombre)';
}