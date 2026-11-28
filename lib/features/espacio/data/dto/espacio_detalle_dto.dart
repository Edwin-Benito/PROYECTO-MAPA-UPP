import 'package:potro_mapa/features/espacio/domain/entities/espacio_detalle.dart';

/// Representación de datos (DTO) del espacio tal como lo devuelve Supabase.
///
/// Sirve de capa de traducción entre el JSON de la base de datos y la
/// [EspacioDetalle] de dominio.
class EspacioDetalleDTO {
  final String id;
  final String? edificioId;
  final String? pisoNombre;
  final String nombre;
  final String tipo;
  final String categoria;
  final String edificio;
  final int? piso;
  final String? descripcion;
  final int? capacidad;
  final String? accesos;
  final String estado;
  final Map<String, dynamic>? coordenadas;

  const EspacioDetalleDTO({
    required this.id,
    this.edificioId,
    this.pisoNombre,
    required this.nombre,
    required this.tipo,
    required this.edificio,
    this.categoria = '',
    this.piso,
    this.descripcion,
    this.capacidad,
    this.accesos,
    required this.estado,
    this.coordenadas,
  });

  /// Crea un DTO a partir del JSON devuelto por Supabase.
  ///
  /// Soporta campos planos y el resultado de joins con `pisos` y
  /// `edificios` (ej. `pisos: {numero: 1}`, `edificios: {nombre: '...'}`).
  /// Cuando existen ambos, el valor del join tiene prioridad.
  factory EspacioDetalleDTO.fromJson(Map<String, dynamic> json) {
    final pisos = json['pisos'];
    final edificios = pisos is Map ? pisos['edificios'] : null;
    final tipos = json['tipos_espacio'];

    return EspacioDetalleDTO(
      id: json['id'] as String? ?? '',
      edificioId:
          (edificios is Map ? edificios['id'] : null) as String? ??
          json['edificio_id'] as String?,
      pisoNombre:
          (pisos is Map ? pisos['nombre'] : null) as String? ??
          json['piso_nombre'] as String?,
      nombre: json['nombre'] as String? ?? '',
      tipo: (tipos is Map && tipos['nombre'] != null)
          ? tipos['nombre'] as String
          : (json['tipo'] as String? ?? ''),
      categoria: (tipos is Map && tipos['categoria'] != null)
          ? tipos['categoria'] as String
          : (json['categoria'] as String? ?? ''),
      edificio: (edificios is Map && edificios['nombre'] != null)
          ? edificios['nombre'] as String
          : (json['edificio'] as String? ?? ''),
      piso: (pisos is Map && pisos['numero'] != null)
          ? (pisos['numero'] as num).toInt()
          : (json['piso'] as num?)?.toInt(),
      descripcion: json['descripcion'] as String?,
      capacidad: (json['capacidad'] as num?)?.toInt(),
      accesos: json['accesos'] as String?,
      estado:
          (json['estado_espacio'] ?? json['estado']) as String? ?? 'disponible',
      coordenadas: json['coordenadas'] != null
          ? Map<String, dynamic>.from(json['coordenadas'] as Map)
          : null,
    );
  }

  /// Convierte el DTO a JSON para enviarlo a Supabase.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (edificioId != null) 'edificio_id': edificioId,
      if (pisoNombre != null) 'piso_nombre': pisoNombre,
      'nombre': nombre,
      'tipo': tipo,
      'categoria': categoria,
      'edificio': edificio,
      'piso': piso,
      'descripcion': descripcion,
      'capacidad': capacidad,
      'accesos': accesos,
      'estado': estado,
      'coordenadas': coordenadas,
    };
  }

  /// Convierte este DTO a la entidad de dominio.
  EspacioDetalle toEntity() {
    return EspacioDetalle(
      id: id,
      edificioId: edificioId,
      pisoNombre: pisoNombre,
      nombre: nombre,
      tipo: tipo,
      categoria: categoria,
      edificio: edificio,
      piso: piso,
      descripcion: descripcion,
      capacidad: capacidad,
      accesos: accesos,
      estado: estado,
      coordenadas: coordenadas,
    );
  }
}
