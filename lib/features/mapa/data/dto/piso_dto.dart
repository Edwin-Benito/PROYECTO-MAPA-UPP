import 'package:potro_mapa/features/mapa/domain/entities/piso.dart';

/// Data Transfer Object: Piso.
class PisoDTO {
  final String id;
  final String edificioId;
  final int numero;
  final String nombre;
  final bool activo;

  const PisoDTO({
    required this.id,
    required this.edificioId,
    required this.numero,
    required this.nombre,
    this.activo = true,
  });

  factory PisoDTO.fromJson(Map<String, dynamic> json) {
    return PisoDTO(
      id: json['id'] as String,
      edificioId: json['edificio_id'] as String,
      numero: json['numero'] as int,
      nombre: json['nombre'] as String,
      activo: json['activo'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'edificio_id': edificioId,
      'numero': numero,
      'nombre': nombre,
      'activo': activo,
    };
  }

  Piso toEntity() {
    return Piso(
      id: id,
      edificioId: edificioId,
      numero: numero,
      nombre: nombre,
      activo: activo,
    );
  }

  factory PisoDTO.fromEntity(Piso piso) {
    return PisoDTO(
      id: piso.id,
      edificioId: piso.edificioId,
      numero: piso.numero,
      nombre: piso.nombre,
      activo: piso.activo,
    );
  }
}
