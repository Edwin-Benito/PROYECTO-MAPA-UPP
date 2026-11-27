/// Entidad de dominio: Arista del grafo de navegación.
///
/// Representa una conexión entre dos nodos con distancia y tiempo estimado.
class AristaNavegacion {
  /// Identificador único de la arista.
  final String id;

  /// Nodo de origen.
  final String nodoOrigen;

  /// Nodo de destino.
  final String nodoDestino;

  /// Distancia en metros.
  final double distanciaMetros;

  /// Tiempo estimado en segundos (caminando a 1.4 m/s).
  final int tiempoCaminoSegundos;

  /// Indica si la arista es accesible.
  final bool accesible;

  /// Indica si hay escaleras en el trayecto.
  final bool escaleras;

  const AristaNavegacion({
    required this.id,
    required this.nodoOrigen,
    required this.nodoDestino,
    required this.distanciaMetros,
    required this.tiempoCaminoSegundos,
    this.accesible = true,
    this.escaleras = false,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AristaNavegacion &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'AristaNavegacion(id: $id, origen: $nodoOrigen, destino: $nodoDestino, distancia: $distanciaMetros m)';
}
