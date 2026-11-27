import 'package:potro_mapa/features/mapa/domain/entities/plano.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/catalogo_repository.dart';

/// Use case: obtener el plano publicado de un piso.
class ObtenerPlano {
  final CatalogoRepository repository;

  ObtenerPlano(this.repository);

  /// Ejecuta la consulta y devuelve el plano, o `null` si no hay uno
  /// publicado para el [pisoId].
  Future<Plano?> call(String pisoId) => repository.obtenerPlanoPorPiso(pisoId);
}
