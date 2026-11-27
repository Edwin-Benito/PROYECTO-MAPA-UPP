import 'package:potro_mapa/features/mapa/domain/entities/arista_navegacion.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/navegacion_repository.dart';

/// Caso de uso: obtener aristas de navegación.
class ObtenerAristasNavegacion {
  final NavegacionRepository repository;

  ObtenerAristasNavegacion(this.repository);

  Future<List<AristaNavegacion>> call() => repository.obtenerAristas();
}
