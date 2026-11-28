/// DTO (Data Transfer Object) para un resultado de búsqueda de espacio.
///
/// Representa la estructura devuelta por la tabla `catalogo.espacios` de
/// Supabase. Sirve para mapear entre la respuesta JSON y la entidad de
/// dominio [ResultadoBusqueda].
class ResultadoBusquedaDTO {
  final String id;
  final String? edificioId;
  final String? pisoNombre;
  final String? espacioPadreId;
  final String nombre;
  final String tipo;
  final String edificio;
  final int? piso;
  final String categoria;
  final double? distancia;

  const ResultadoBusquedaDTO({
    required this.id,
    this.edificioId,
    this.pisoNombre,
    this.espacioPadreId,
    required this.nombre,
    required this.tipo,
    required this.edificio,
    this.piso,
    required this.categoria,
    this.distancia,
  });

  /// Crea una [ResultadoBusquedaDTO] a partir de un JSON (Map).
  factory ResultadoBusquedaDTO.fromJson(Map<String, dynamic> json) {
    final pisos = json['pisos'];
    final edificios = pisos is Map ? pisos['edificios'] : null;
    final tipos = json['tipos_espacio'];

    return ResultadoBusquedaDTO(
      id: json['id'] as String? ?? '',
      edificioId:
          (edificios is Map ? edificios['id'] : null) as String? ??
          json['edificio_id'] as String?,
      pisoNombre:
          (pisos is Map ? pisos['nombre'] : null) as String? ??
          json['piso_nombre'] as String?,
      espacioPadreId: json['espacio_padre_id'] as String?,
      nombre: json['nombre'] as String? ?? '',
      tipo: (tipos is Map && tipos['nombre'] != null)
          ? tipos['nombre'] as String
          : (json['tipo'] as String? ?? ''),
      edificio: (edificios is Map && edificios['nombre'] != null)
          ? edificios['nombre'] as String
          : (json['edificio'] as String? ?? ''),
      piso: (pisos is Map && pisos['numero'] != null)
          ? (pisos['numero'] as num).toInt()
          : (json['piso'] as num?)?.toInt(),
      categoria: (tipos is Map && tipos['categoria'] != null)
          ? tipos['categoria'] as String
          : (json['categoria'] as String? ?? ''),
      distancia: json['distancia'] != null
          ? (json['distancia'] as num).toDouble()
          : null,
    );
  }

  /// Convierte esta [ResultadoBusquedaDTO] a un Map (JSON).
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (edificioId != null) 'edificio_id': edificioId,
      if (pisoNombre != null) 'piso_nombre': pisoNombre,
      if (espacioPadreId != null) 'espacio_padre_id': espacioPadreId,
      'nombre': nombre,
      'tipo': tipo,
      'edificio': edificio,
      'piso': piso,
      'categoria': categoria,
      'distancia': distancia,
    };
  }

  @override
  String toString() => 'ResultadoBusquedaDTO(id: $id, nombre: $nombre)';
}
