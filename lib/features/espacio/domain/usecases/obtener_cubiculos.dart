import 'package:potro_mapa/features/espacio/domain/entities/cubiculo.dart';
import 'package:potro_mapa/features/espacio/domain/repositories/cubiculos_repository.dart';

/// Caso de uso: obtener cubículos de un espacio.
class ObtenerCubiculos {
  final CubiculosRepository repository;

  ObtenerCubiculos(this.repository);

  Future<List<Cubiculo>> call(String espacioId) =>
      repository.obtenerCubiculosPorEspacio(espacioId);
}
