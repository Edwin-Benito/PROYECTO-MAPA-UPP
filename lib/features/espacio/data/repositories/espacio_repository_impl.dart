import 'package:potro_mapa/core/errores/failure.dart';
import 'package:potro_mapa/features/espacio/data/datasources/supabase_espacio_datasource.dart';
import 'package:potro_mapa/features/espacio/data/dto/espacio_detalle_dto.dart';
import 'package:potro_mapa/features/espacio/domain/entities/espacio_detalle.dart';
import 'package:potro_mapa/features/espacio/domain/repositories/espacio_repository.dart';

/// Implementación de [EspacioRepository] basada en Supabase.
class EspacioRepositoryImpl implements EspacioRepository {
  EspacioRepositoryImpl(this._dataSource);

  final SupabaseEspacioDataSource _dataSource;

  @override
  Future<EspacioDetalle?> obtenerEspacio(String espacioId) async {
    try {
      final json = await _dataSource.obtenerEspacioPorId(espacioId);
      if (json == null) return null;
      return EspacioDetalleDTO.fromJson(json).toEntity();
    } on Failure {
      rethrow;
    } catch (error) {
      throw Failure(
        message: 'No se pudo obtener el detalle del espacio',
        code: 'SERVER_ERROR',
        exception: error,
      );
    }
  }
}
