/// DTO (Data Transfer Object) para un cubículo.
///
/// Traduce entre la representación JSON de Supabase y la entidad de dominio
/// [Cubiculo].
import 'package:potro_mapa/features/espacio/domain/entities/cubiculo.dart';

class CubiculoDTO {
  final String id;
  final String espacioId;
  final String numeroCubiculo;
  final String nombreOcupante;
  final bool activo;

  const CubiculoDTO({
    required this.id,
    required this.espacioId,
    required this.numeroCubiculo,
    required this.nombreOcupante,
    this.activo = true,
  });

  /// Crea un DTO a partir del JSON devuelto por Supabase.
  factory CubiculoDTO.fromJson(Map<String, dynamic> json) {
    return CubiculoDTO(
      id: json['id'] as String,
      espacioId: json['espacio_id'] as String,
      numeroCubiculo: json['numero_cubiculo'] as String,
      nombreOcupante: json['nombre_ocupante'] as String,
      activo: json['activo'] as bool? ?? true,
    );
  }

  /// Convierte el DTO a un mapa JSON para enviar a Supabase.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'espacio_id': espacioId,
      'numero_cubiculo': numeroCubiculo,
      'nombre_ocupante': nombreOcupante,
      'activo': activo,
    };
  }

  /// Convierte el DTO a la entidad de dominio.
  Cubiculo toEntity() {
    return Cubiculo(
      id: id,
      espacioId: espacioId,
      numeroCubiculo: numeroCubiculo,
      nombreOcupante: nombreOcupante,
      activo: activo,
    );
  }
}
