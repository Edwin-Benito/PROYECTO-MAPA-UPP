import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'package:potro_mapa/features/mapa/data/dto/arista_navegacion_dto.dart';
import 'package:potro_mapa/features/mapa/data/dto/nodo_navegacion_dto.dart';
import 'package:potro_mapa/features/mapa/domain/entities/arista_navegacion.dart';
import 'package:potro_mapa/features/mapa/domain/entities/nodo_navegacion.dart';

/// Fuente de datos de navegación basada en Supabase.
///
/// Proporciona acceso a los nodos y aristas del grafo peatonal del campus
/// almacenados en el esquema `navegacion`.
class SupabaseNavegacionDataSource {
  SupabaseNavegacionDataSource(this._client);

  final sb.SupabaseClient _client;

  /// Obtiene todos los nodos de navegación.
  ///
  /// Si se proporciona [edificioId], filtra solo los nodos de ese edificio.
  Future<List<NodoNavegacion>> obtenerNodos({
    String? edificioId,
  }) async {
    var query = _client
        .schema('navegacion')
        .from('nodos')
        .select();

    if (edificioId != null && edificioId.isNotEmpty) {
      query = query.eq('edificio_id', edificioId);
    }

    final response = await query;

    return (response as List)
        .map((json) => NodoNavegacionDTO.fromJson(json).toEntity())
        .toList(growable: false);
  }

  /// Obtiene todas las aristas de navegación.
  Future<List<AristaNavegacion>> obtenerAristas() async {
    final response = await _client
        .schema('navegacion')
        .from('aristas')
        .select();

    return (response as List)
        .map((json) => AristaNavegacionDTO.fromJson(json).toEntity())
        .toList(growable: false);
  }

  /// Obtiene los nodos de acceso de un edificio específico.
  Future<List<NodoNavegacion>> obtenerNodosAccesoEdificio(
    String edificioId,
  ) async {
    return obtenerNodos(edificioId: edificioId);
  }
}
