import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';

/// Data Transfer Object: Edificio.
///
/// Traduce entre la representación JSON de Supabase y la entidad de dominio
/// [Edificio].
class EdificioDTO {
  final String id;
  final String nombre;
  final String codigo;
  final List<String> alias;
  final Map<String, dynamic>? coordenadas;
  final bool activo;
  final String tipoEdificio;

  const EdificioDTO({
    required this.id,
    required this.nombre,
    required this.codigo,
    this.coordenadas,
    this.alias = const [],
    this.activo = true,
    this.tipoEdificio = 'acceso_directo',
  });

  /// Crea un DTO a partir del JSON devuelto por Supabase.
  factory EdificioDTO.fromJson(Map<String, dynamic> json) {
    return EdificioDTO(
      id: json['id'] as String,
      nombre: json['nombre'] as String,
      codigo: json['codigo'] as String,
      alias: List.unmodifiable(
        (json['alias'] as List?)?.cast<String>() ?? const <String>[],
      ),
      coordenadas: json['coordenadas'] != null
          ? Map<String, dynamic>.from(json['coordenadas'] as Map)
          : null,
      activo: json['activo'] as bool? ?? true,
      tipoEdificio: json['tipo_edificio'] as String? ?? 'acceso_directo',
    );
  }

  /// Convierte el DTO a un mapa JSON para enviar a Supabase.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'codigo': codigo,
      if (alias.isNotEmpty) 'alias': alias,
      'coordenadas': coordenadas,
      'activo': activo,
      'tipo_edificio': tipoEdificio,
    };
  }

  /// Convierte el DTO a la entidad de dominio.
  Edificio toEntity() {
    return Edificio(
      id: id,
      nombre: nombre,
      codigo: codigo,
      alias: alias,
      coordenadas: coordenadas,
      activo: activo,
      tipoEdificio: tipoEdificio,
    );
  }

  /// Crea un DTO a partir de la entidad de dominio.
  factory EdificioDTO.fromEntity(Edificio edificio) {
    return EdificioDTO(
      id: edificio.id,
      nombre: edificio.nombre,
      codigo: edificio.codigo,
      alias: edificio.alias,
      coordenadas: edificio.coordenadas,
      activo: edificio.activo,
      tipoEdificio: edificio.tipoEdificio,
    );
  }
}
