import 'package:potro_mapa/features/mapa/domain/entities/piso.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/catalogo_repository.dart';

/// Use case: obtener los pisos de un edificio.
class ObtenerPisos {
  final CatalogoRepository repository;

  ObtenerPisos(this.repository);

  /// Ejecuta la consulta filtrada por [edificioId] y devuelve los pisos.
  Future<List<Piso>> call(String edificioId) =>
      repository.obtenerPisosPorEdificio(edificioId);
}
