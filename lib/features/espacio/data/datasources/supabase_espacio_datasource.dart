import 'package:potro_mapa/core/red/supabase_client.dart';

/// Fuente de datos de espacios basada en Supabase.
///
/// Consulta la tabla `catalogo.espacios` por identificador con join a las
/// tablas `pisos` y `edificios` para resolver el nombre del edificio y el
/// número de piso.
class SupabaseEspacioDataSource {
  SupabaseEspacioDataSource(this._supabaseClient);

  final SupabaseClient _supabaseClient;

  /// Obtiene el registro crudo del espacio con [espacioId], incluyendo los
  /// joins con pisos y edificios, o `null` si no se encuentra.
  Future<Map<String, dynamic>?> obtenerEspacioPorId(String espacioId) async {
    final client = _supabaseClient.client;

    final data = await client
        .schema('catalogo')
        .from('espacios')
        .select(
          'id, nombre, descripcion, capacidad, estado_espacio, coordenadas, '
          'pisos(numero, edificios(nombre)), tipos_espacio(nombre, categoria)',
        )
        .eq('id', espacioId)
        .limit(1);

    final lista = data as List;
    if (lista.isEmpty) return null;
    return lista.first as Map<String, dynamic>;
  }
}
