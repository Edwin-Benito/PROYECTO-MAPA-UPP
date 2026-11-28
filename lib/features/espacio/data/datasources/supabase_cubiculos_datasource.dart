import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'package:potro_mapa/core/red/supabase_client.dart';
import 'package:potro_mapa/features/espacio/data/dto/cubiculo_dto.dart';
import 'package:potro_mapa/features/espacio/domain/entities/cubiculo.dart';

/// Fuente de datos de cubículos basada en Supabase.
///
/// Proporciona acceso a los cubículos almacenados en `catalogo.cubiculos`.
class SupabaseCubiculosDataSource {
  SupabaseCubiculosDataSource(this._client);

  final SupabaseClient _client;

  /// Obtiene todos los cubículos de un [espacioId].
  Future<List<Cubiculo>> obtenerCubiculosPorEspacio(String espacioId) async {
    try {
      final response = await _client.client
          .schema('catalogo')
          .from('cubiculos')
          .select()
          .eq('espacio_id', espacioId)
          .eq('activo', true);

      return (response as List)
          .map((json) => CubiculoDTO.fromJson(json).toEntity())
          .toList(growable: false);
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST205' || error.code == '42P01') return const [];
      rethrow;
    }
  }
}
