/// Entidad de dominio que representa un resultado de búsqueda de espacio.
class ResultadoBusqueda {
  /// Identificador único del espacio.
  final String id;
  final String? edificioId;
  final String? pisoNombre;
  final String? espacioPadreId;

  /// Nombre del espacio.
  final String nombre;

  /// Tipo de espacio (ej. "Aula", "Biblioteca", "Laboratorio").
  final String tipo;

  /// Edificio donde se encuentra el espacio.
  final String edificio;

  /// Piso del edificio (opcional).
  final int? piso;

  /// Categoría del espacio (ej. "biblioteca", "cafetería", "aula").
  final String categoria;

  /// Distancia estimada en metros (opcional).
  final double? distancia;

  const ResultadoBusqueda({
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

  /// Crea una [ResultadoBusqueda] a partir del JSON de su DTO.
  factory ResultadoBusqueda.fromDto(Map<String, dynamic> dto) {
    final distancia = dto['distancia'];
    return ResultadoBusqueda(
      id: dto['id'] as String? ?? '',
      edificioId: dto['edificio_id'] as String?,
      pisoNombre: dto['piso_nombre'] as String?,
      espacioPadreId: dto['espacio_padre_id'] as String?,
      nombre: dto['nombre'] as String? ?? '',
      tipo: dto['tipo'] as String? ?? '',
      edificio: dto['edificio'] as String? ?? '',
      piso: (dto['piso'] as num?)?.toInt(),
      categoria: dto['categoria'] as String? ?? '',
      distancia: distancia == null
          ? null
          : (distancia is num
                ? distancia.toDouble()
                : double.tryParse(distancia.toString())),
    );
  }

  @override
  String toString() =>
      'ResultadoBusqueda(id: $id, nombre: $nombre, tipo: $tipo, edificio: $edificio, piso: $piso, categoria: $categoria)';
}
