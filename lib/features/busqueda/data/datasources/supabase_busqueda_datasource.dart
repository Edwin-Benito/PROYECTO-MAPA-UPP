import 'package:potro_mapa/core/red/supabase_client.dart';
import 'package:potro_mapa/features/busqueda/data/dto/resultado_busqueda_dto.dart';
import 'package:potro_mapa/features/busqueda/data/dto/tipo_espacio_dto.dart';

/// Fuente de datos de búsqueda basada en Supabase.
///
/// Consulta las tablas `catalogo.espacios` y `catalogo.tipos_espacio`
/// aplicando filtros de texto y de categoría. La categoría vive en
/// `tipos_espacio`, no en `espacios`, por eso se filtra resolviendo primero
/// los identificadores de los tipos que pertenecen a las categorías pedidas.
class SupabaseBusquedaDataSource {
  /// Límite por defecto de resultados para una consulta de búsqueda.
  static const int limitePorDefecto = 50;

  final SupabaseClient _client;

  SupabaseBusquedaDataSource(this._client);

  /// Busca espacios en Supabase por [termino] de texto y opcionalmente
  /// filtra por una lista de [categorias].
  ///
  /// Los resultados se ordenan alfabéticamente por nombre y se recortan a
  /// [limite] filas para mantener la pantalla fluida.
  Future<List<ResultadoBusquedaDTO>> buscarEspacios(
    String termino, {
    List<String>? categorias,
    int limite = limitePorDefecto,
  }) async {
    var query = _client.client.schema('catalogo').from('espacios').select(
          'id, nombre, descripcion, capacidad, estado_espacio, coordenadas, '
          'pisos(numero, edificios(nombre)), tipos_espacio(nombre, categoria)',
        );

    // Filtro de texto sobre el nombre (búsqueda case-insensitive).
    final texto = termino.trim();
    if (texto.isNotEmpty) {
      query = query.ilike('nombre', '%$texto%');
    }

    // Filtro opcional por categorías. La categoría vive en `tipos_espacio`,
    // así que primero resolvemos los ids de esos tipos y luego filtramos
    // los espacios por `tipo_id`.
    if (categorias != null && categorias.isNotEmpty) {
      final tipos = await _client.client
          .schema('catalogo')
          .from('tipos_espacio')
          .select('id')
          .inFilter('categoria', categorias);

      final ids = (tipos as List)
          .map((tipo) => tipo['id'] as String)
          .toList(growable: false);

      if (ids.isEmpty) return const [];
      query = query.inFilter('tipo_id', ids);
    }

    final response = await query
        .order('nombre', ascending: true)
        .limit(limite <= 0 ? limitePorDefecto : limite);

    return (response as List)
        .map((json) =>
            ResultadoBusquedaDTO.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Obtiene todos los tipos de espacio disponibles.
  Future<List<TipoEspacioDTO>> obtenerTiposEspacio() async {
    final response =
        await _client.client.schema('catalogo').from('tipos_espacio').select();

    return (response as List)
        .map((json) => TipoEspacioDTO.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}
