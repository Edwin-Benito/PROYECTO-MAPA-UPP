import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'package:potro_mapa/core/red/supabase_client.dart';
import 'package:potro_mapa/features/mapa/data/dto/edificio_dto.dart';
import 'package:potro_mapa/features/mapa/data/dto/piso_dto.dart';
import 'package:potro_mapa/features/mapa/data/dto/plano_dto.dart';

/// DataSource de Supabase para el catálogo de la feature mapa.
class SupabaseCatalogoDataSource {
  SupabaseCatalogoDataSource(this._client);

  /// Cliente de Supabase subyacente.
  final sb.SupabaseClient _client;

  /// Obtiene todos los edificios activos ordenados por nombre.
  Future<List<EdificioDTO>> obtenerEdificios() async {
    final response = await _client
        .schema('catalogo')
        .from('edificios')
        .select('id, nombre, codigo, coordenadas, activo, tipo_edificio')
        .eq('activo', true)
        .order('nombre', ascending: true);

    return (response as List).map((e) => EdificioDTO.fromJson(e)).toList();
  }

  /// Obtiene los pisos activos de un edificio, ordenados por número.
  Future<List<PisoDTO>> obtenerPisosPorEdificio(String edificioId) async {
    final response = await _client
        .schema('catalogo')
        .from('pisos')
        .select()
        .eq('edificio_id', edificioId)
        .eq('activo', true)
        .order('numero', ascending: true);

    return (response as List).map((e) => PisoDTO.fromJson(e)).toList();
  }

  /// Obtiene el plano publicado (última versión) de un piso, si existe.
  Future<PlanoDTO?> obtenerPlanoPorPiso(String pisoId) async {
    final response = await _client
        .schema('catalogo')
        .from('planos')
        .select()
        .eq('piso_id', pisoId)
        .order('version', ascending: false)
        .limit(1);

    final data = response as List;
    if (data.isEmpty) return null;
    return PlanoDTO.fromJson(data.first);
  }
}
