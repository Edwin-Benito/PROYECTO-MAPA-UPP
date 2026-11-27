import 'package:potro_mapa/core/errores/failure.dart';
import 'package:potro_mapa/features/mapa/data/datasources/supabase_catalogo_datasource.dart';
import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';
import 'package:potro_mapa/features/mapa/domain/entities/piso.dart';
import 'package:potro_mapa/features/mapa/domain/entities/plano.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/catalogo_repository.dart';

/// Implementación de [CatalogoRepository] basada en Supabase.
///
/// Delegada en [SupabaseCatalogoDataSource] para el acceso a datos y se
/// encarga de mapear DTOs a entidades de dominio, traduciendo fallos de
/// infraestructura a [Failure].
class CatalogoRepositoryImpl implements CatalogoRepository {
  CatalogoRepositoryImpl(this._dataSource);

  final SupabaseCatalogoDataSource _dataSource;

  @override
  Future<List<Edificio>> obtenerEdificios() async {
    try {
      final dtos = await _dataSource.obtenerEdificios();
      return dtos.map((dto) => dto.toEntity()).toList();
    } on Failure {
      rethrow;
    } catch (e) {
      throw Failure(
        message: 'No se pudieron cargar los edificios: $e',
        code: 'SERVER_ERROR',
        exception: e,
      );
    }
  }

  @override
  Future<List<Piso>> obtenerPisosPorEdificio(String edificioId) async {
    try {
      final dtos = await _dataSource.obtenerPisosPorEdificio(edificioId);
      return dtos.map((dto) => dto.toEntity()).toList();
    } on Failure {
      rethrow;
    } catch (e) {
      throw Failure(
        message: 'No se pudieron cargar los pisos del edificio',
        code: 'SERVER_ERROR',
        exception: e,
      );
    }
  }

  @override
  Future<Plano?> obtenerPlanoPorPiso(String pisoId) async {
    try {
      final dto = await _dataSource.obtenerPlanoPorPiso(pisoId);
      return dto?.toEntity();
    } on Failure {
      rethrow;
    } catch (e) {
      throw Failure(
        message: 'No se pudo cargar el plano del piso',
        code: 'SERVER_ERROR',
        exception: e,
      );
    }
  }
}
