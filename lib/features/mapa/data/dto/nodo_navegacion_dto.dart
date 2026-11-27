/// DTO (Data Transfer Object) para un nodo de navegación.
///
/// Traduce entre la representación JSON de Supabase y la entidad de dominio
/// [NodoNavegacion].
import 'package:potro_mapa/features/mapa/domain/entities/nodo_navegacion.dart';

class NodoNavegacionDTO {
  final String id;
  final String edificioId;
  final String pisoId;
  final double x; // longitud
  final double y; // latitud
  final String tipoNodo;
  final bool accesible;

  const NodoNavegacionDTO({
    required this.id,
    required this.edificioId,
    required this.pisoId,
    required this.x,
    required this.y,
    required this.tipoNodo,
    required this.accesible,
  });

  /// Crea un DTO a partir del JSON devuelto por Supabase.
  factory NodoNavegacionDTO.fromJson(Map<String, dynamic> json) {
    return NodoNavegacionDTO(
      id: json['id'] as String,
      edificioId: json['edificio_id'] as String,
      pisoId: json['piso_id'] as String,
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      tipoNodo: json['tipo_nodo'] as String,
      accesible: json['accesible'] as bool? ?? true,
    );
  }

  /// Convierte el DTO a la entidad de dominio.
  NodoNavegacion toEntity() {
    return NodoNavegacion(
      id: id,
      edificioId: edificioId,
      pisoId: pisoId,
      lng: x,
      lat: y,
      tipoNodo: tipoNodo,
      accesible: accesible,
    );
  }
}
