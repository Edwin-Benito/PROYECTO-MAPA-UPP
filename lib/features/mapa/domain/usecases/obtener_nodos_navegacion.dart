import 'package:potro_mapa/features/mapa/domain/entities/nodo_navegacion.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/navegacion_repository.dart';

/// Caso de uso: obtener nodos de navegación.
class ObtenerNodosNavegacion {
  final NavegacionRepository repository;

  ObtenerNodosNavegacion(this.repository);

  Future<List<NodoNavegacion>> call({String? edificioId}) =>
      repository.obtenerNodos(edificioId: edificioId);
}
