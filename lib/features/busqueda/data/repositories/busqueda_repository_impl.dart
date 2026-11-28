import 'package:potro_mapa/features/busqueda/data/datasources/supabase_busqueda_datasource.dart';
import 'package:potro_mapa/features/busqueda/domain/entities/resultado_busqueda.dart';
import 'package:potro_mapa/features/busqueda/domain/entities/tipo_espacio.dart';
import 'package:potro_mapa/features/busqueda/domain/repositories/busqueda_repository.dart';

/// Implementación concreta de [BusquedaRepository] que delega en
/// [SupabaseBusquedaDataSource] para acceder a los datos de Supabase.
class BusquedaRepositoryImpl implements BusquedaRepository {
  final SupabaseBusquedaDataSource dataSource;

  BusquedaRepositoryImpl(this.dataSource);

  @override
  Future<List<ResultadoBusqueda>> buscarEspacios(
    String termino, {
    List<String>? categorias,
    String? edificioId,
    String? pisoId,
    int desplazamiento = 0,
    int limite = SupabaseBusquedaDataSource.limitePorDefecto,
  }) async {
    final dtos = await dataSource.buscarEspacios(
      termino,
      categorias: categorias,
      edificioId: edificioId,
      pisoId: pisoId,
      desplazamiento: desplazamiento,
      limite: limite,
    );
    return dtos.map((dto) => ResultadoBusqueda.fromDto(dto.toJson())).toList();
  }

  @override
  Future<List<TipoEspacio>> obtenerTiposEspacio() async {
    final dtos = await dataSource.obtenerTiposEspacio();
    return dtos.map((dto) => TipoEspacio.fromDto(dto.toJson())).toList();
  }
}
