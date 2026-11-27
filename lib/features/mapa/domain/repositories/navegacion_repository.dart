import 'package:potro_mapa/features/mapa/domain/entities/arista_navegacion.dart';
import 'package:potro_mapa/features/mapa/domain/entities/nodo_navegacion.dart';

/// Contrato del repositorio de navegación.
abstract class NavegacionRepository {
  /// Obtiene todos los nodos de navegación, opcionalmente filtrados por edificio.
  Future<List<NodoNavegacion>> obtenerNodos({String? edificioId});

  /// Obtiene todas las aristas de navegación.
  Future<List<AristaNavegacion>> obtenerAristas();

  /// Obtiene los nodos de acceso de un edificio específico.
  Future<List<NodoNavegacion>> obtenerNodosAccesoEdificio(String edificioId);
}
