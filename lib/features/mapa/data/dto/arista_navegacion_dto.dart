/// DTO (Data Transfer Object) para una arista de navegación.
///
/// Traduce entre la representación JSON de Supabase y la entidad de dominio
/// [AristaNavegacion].
import 'package:potro_mapa/features/mapa/domain/entities/arista_navegacion.dart';

class AristaNavegacionDTO {
  final String id;
  final String nodoOrigen;
  final String nodoDestino;
  final double distanciaMetros;
  final int tiempoCaminoSegundos;
  final bool accesible;
  final bool escaleras;

  const AristaNavegacionDTO({
    required this.id,
    required this.nodoOrigen,
    required this.nodoDestino,
    required this.distanciaMetros,
    required this.tiempoCaminoSegundos,
    this.accesible = true,
    this.escaleras = false,
  });

  /// Crea un DTO a partir del JSON devuelto por Supabase.
  factory AristaNavegacionDTO.fromJson(Map<String, dynamic> json) {
    return AristaNavegacionDTO(
      id: json['id'] as String,
      nodoOrigen: json['nodo_origen'] as String,
      nodoDestino: json['nodo_destino'] as String,
      distanciaMetros: (json['distancia_m'] as num).toDouble(),
      tiempoCaminoSegundos: (json['tiempo_camino'] as num).toInt(),
      accesible: json['accesible'] as bool? ?? true,
      escaleras: json['escaleras'] as bool? ?? false,
    );
  }

  /// Convierte el DTO a la entidad de dominio.
  AristaNavegacion toEntity() {
    return AristaNavegacion(
      id: id,
      nodoOrigen: nodoOrigen,
      nodoDestino: nodoDestino,
      distanciaMetros: distanciaMetros,
      tiempoCaminoSegundos: tiempoCaminoSegundos,
      accesible: accesible,
      escaleras: escaleras,
    );
  }
}
