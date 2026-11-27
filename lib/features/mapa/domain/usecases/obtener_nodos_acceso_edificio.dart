import 'package:potro_mapa/features/mapa/domain/entities/nodo_navegacion.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/navegacion_repository.dart';

/// Caso de uso: obtener nodos de acceso de un edificio.
class ObtenerNodosAccesoEdificio {
  final NavegacionRepository repository;

  ObtenerNodosAccesoEdificio(this.repository);

  Future<List<NodoNavegacion>> call(String edificioId) =>
      repository.obtenerNodosAccesoEdificio(edificioId);
}
