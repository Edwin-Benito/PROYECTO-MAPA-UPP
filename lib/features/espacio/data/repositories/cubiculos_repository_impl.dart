import 'package:potro_mapa/features/espacio/data/datasources/supabase_cubiculos_datasource.dart';
import 'package:potro_mapa/features/espacio/domain/entities/cubiculo.dart';
import 'package:potro_mapa/features/espacio/domain/repositories/cubiculos_repository.dart';

/// Implementación concreta de [CubiculosRepository] que delega en
/// [SupabaseCubiculosDataSource].
class CubiculosRepositoryImpl implements CubiculosRepository {
  final SupabaseCubiculosDataSource dataSource;

  CubiculosRepositoryImpl(this.dataSource);

  @override
  Future<List<Cubiculo>> obtenerCubiculosPorEspacio(String espacioId) async {
    return dataSource.obtenerCubiculosPorEspacio(espacioId);
  }
}
