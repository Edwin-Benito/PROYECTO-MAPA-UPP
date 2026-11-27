import 'package:potro_mapa/features/busqueda/domain/entities/resultado_busqueda.dart';
import 'package:potro_mapa/features/busqueda/domain/repositories/busqueda_repository.dart';

/// Caso de uso: búsqueda global de espacios.
///
/// Delegada al [BusquedaRepository], permite buscar espacios por término
/// de texto y opcionalmente filtrar por categorías.
class BuscarGlobal {
  final BusquedaRepository repository;

  BuscarGlobal(this.repository);

  /// Ejecuta la búsqueda con el [termino] dado, categorías opcionales y
  /// un máximo de [limite] resultados.
  Future<List<ResultadoBusqueda>> call(
    String termino, {
    List<String>? categorias,
    int limite = 50,
  }) =>
      repository.buscarEspacios(
        termino,
        categorias: categorias,
        limite: limite,
      );
}
