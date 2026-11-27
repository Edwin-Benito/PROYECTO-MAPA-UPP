import 'package:potro_mapa/features/espacio/domain/entities/cubiculo.dart';
import 'package:potro_mapa/features/espacio/domain/repositories/cubiculos_repository.dart';

/// Contrato del repositorio de cubículos.
abstract class CubiculosRepository {
  /// Obtiene los cubículos de un [espacioId].
  Future<List<Cubiculo>> obtenerCubiculosPorEspacio(String espacioId);
}
