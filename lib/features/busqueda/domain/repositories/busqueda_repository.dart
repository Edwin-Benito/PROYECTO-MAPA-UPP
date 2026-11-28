import 'package:potro_mapa/features/busqueda/domain/entities/resultado_busqueda.dart';
import 'package:potro_mapa/features/busqueda/domain/entities/tipo_espacio.dart';

/// Contrato del repositorio de búsqueda de espacios.
///
/// Define las operaciones disponibles para buscar espacios y obtener
/// los tipos de espacio disponibles, sin depender de la implementación
/// de datos subyacente.
abstract class BusquedaRepository {
  /// Busca espacios que coincidan con el [termino], opcionalmente filtrados
  /// por una lista de [categorias] y acotados a [limite] resultados.
  Future<List<ResultadoBusqueda>> buscarEspacios(
    String termino, {
    List<String>? categorias,
    String? edificioId,
    String? pisoId,
    int desplazamiento = 0,
    int limite = 50,
  });

  /// Obtiene todos los tipos de espacio disponibles (sugerencias).
  Future<List<TipoEspacio>> obtenerTiposEspacio();
}
