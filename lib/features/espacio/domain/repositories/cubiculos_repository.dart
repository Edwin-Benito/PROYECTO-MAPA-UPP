import 'package:potro_mapa/features/espacio/domain/entities/cubiculo.dart';

/// Contrato del repositorio de cubículos.
abstract class CubiculosRepository {
  /// Obtiene los cubículos de un [espacioId].
  Future<List<Cubiculo>> obtenerCubiculosPorEspacio(String espacioId);
}
