import 'package:potro_mapa/features/mapa/data/datasources/supabase_navegacion_datasource.dart';
import 'package:potro_mapa/features/mapa/data/dto/arista_navegacion_dto.dart';
import 'package:potro_mapa/features/mapa/data/dto/nodo_navegacion_dto.dart';
import 'package:potro_mapa/features/mapa/domain/entities/arista_navegacion.dart';
import 'package:potro_mapa/features/mapa/domain/entities/nodo_navegacion.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/navegacion_repository.dart';

/// Implementación concreta de [NavegacionRepository] que delega en
/// [SupabaseNavegacionDataSource].
class NavegacionRepositoryImpl implements NavegacionRepository {
  final SupabaseNavegacionDataSource dataSource;

  NavegacionRepositoryImpl(this.dataSource);

  @override
  Future<List<NodoNavegacion>> obtenerNodos({String? edificioId}) async {
    return dataSource.obtenerNodos(edificioId: edificioId);
  }

  @override
  Future<List<AristaNavegacion>> obtenerAristas() async {
    return dataSource.obtenerAristas();
  }

  @override
  Future<List<NodoNavegacion>> obtenerNodosAccesoEdificio(
    String edificioId,
  ) async {
    return dataSource.obtenerNodosAccesoEdificio(edificioId);
  }
}
