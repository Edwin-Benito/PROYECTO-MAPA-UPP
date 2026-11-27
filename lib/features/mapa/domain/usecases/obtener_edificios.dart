import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/catalogo_repository.dart';

/// Use case: obtener la lista de edificios del catálogo.
class ObtenerEdificios {
  final CatalogoRepository repository;

  ObtenerEdificios(this.repository);

  /// Ejecuta la consulta y devuelve los edificios.
  Future<List<Edificio>> call() => repository.obtenerEdificios();
}
