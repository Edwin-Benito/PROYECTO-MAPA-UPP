import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'package:potro_mapa/core/red/supabase_client.dart';
import 'package:potro_mapa/core/utils/texto_busqueda.dart';
import 'package:potro_mapa/features/busqueda/data/dto/resultado_busqueda_dto.dart';
import 'package:potro_mapa/features/busqueda/data/dto/tipo_espacio_dto.dart';

class SupabaseBusquedaDataSource {
  static const int limitePorDefecto = 50;
  static const _contexto =
      'pisos!inner(numero, nombre, activo, edificio_id, edificios!inner(id, nombre, activo))';
  final SupabaseClient _client;

  SupabaseBusquedaDataSource(this._client);

  Future<List<ResultadoBusquedaDTO>> buscarEspacios(
    String termino, {
    List<String>? categorias,
    String? edificioId,
    String? pisoId,
    int desplazamiento = 0,
    int limite = limitePorDefecto,
  }) async {
    final texto = normalizarBusqueda(termino);
    final fragmentos = texto.isEmpty ? const <String>[] : texto.split(' ');
    final categoriasEspacio = categorias
        ?.where((c) => c != 'edificio' && c != 'cubiculo')
        .toList();
    final buscarEspacios =
        categorias == null ||
        categorias.isEmpty ||
        categoriasEspacio!.isNotEmpty;
    final buscarCubiculos =
        (fragmentos.isNotEmpty || categorias?.contains('cubiculo') == true) &&
        (categorias == null ||
            categorias.isEmpty ||
            categorias.contains('cubiculo'));
    final maximo = limite > 0 ? limite : limitePorDefecto;

    final resultados = await Future.wait([
      if (buscarEspacios)
        _espacios(
          fragmentos,
          categoriasEspacio,
          edificioId,
          pisoId,
          desplazamiento,
          maximo,
        ),
      if (buscarCubiculos)
        _cubiculos(fragmentos, edificioId, pisoId, desplazamiento, maximo),
    ]);
    return [
      for (var i = 0; i < maximo; i++)
        for (final lista in resultados)
          if (i < lista.length) lista[i],
    ].take(maximo).toList();
  }

  Future<List<ResultadoBusquedaDTO>> _espacios(
    List<String> fragmentos,
    List<String>? categorias,
    String? edificioId,
    String? pisoId,
    int desplazamiento,
    int limite,
  ) async {
    var query = _client.client
        .schema('catalogo')
        .from('espacios')
        .select(
          'id, nombre, $_contexto, tipos_espacio!inner(nombre, categoria)',
        )
        .eq('activo', true)
        .eq('pisos.activo', true)
        .eq('pisos.edificios.activo', true);
    for (final fragmento in fragmentos) {
      query = query.imatchRegex('nombre', patronBusqueda(fragmento));
    }
    if (categorias != null && categorias.isNotEmpty) {
      query = query.inFilter('tipos_espacio.categoria', categorias);
    }
    if (pisoId != null) query = query.eq('piso_id', pisoId);
    if (edificioId != null) query = query.eq('pisos.edificio_id', edificioId);

    final filas = await query
        .order('nombre')
        .order('id')
        .range(desplazamiento, desplazamiento + limite - 1);
    return filas.map(ResultadoBusquedaDTO.fromJson).toList();
  }

  Future<List<ResultadoBusquedaDTO>> _cubiculos(
    List<String> fragmentos,
    String? edificioId,
    String? pisoId,
    int desplazamiento,
    int limite,
  ) async {
    var query = _client.client
        .schema('catalogo')
        .from('cubiculos')
        .select(
          'id, numero_cubiculo, nombre_ocupante, espacio_id, espacios!inner(activo, piso_id, $_contexto)',
        )
        .eq('activo', true)
        .eq('espacios.activo', true)
        .eq('espacios.pisos.activo', true)
        .eq('espacios.pisos.edificios.activo', true);
    for (final fragmento in fragmentos) {
      final patron = patronBusqueda(fragmento)
          .replaceAll(r'\', r'\\')
          .replaceAll('"', r'\"');
      query = query.or(
        'nombre_ocupante.imatch."$patron",numero_cubiculo.imatch."$patron"',
      );
    }
    if (pisoId != null) query = query.eq('espacios.piso_id', pisoId);
    if (edificioId != null) {
      query = query.eq('espacios.pisos.edificio_id', edificioId);
    }
    try {
      final filas = await query
          .order('nombre_ocupante')
          .order('id')
          .range(desplazamiento, desplazamiento + limite - 1);
      return [
        for (final fila in filas)
          ResultadoBusquedaDTO.fromJson({
            'id': fila['id'],
            'espacio_padre_id': fila['espacio_id'],
            'nombre': [
              if ((fila['nombre_ocupante'] as String? ?? '').trim().isNotEmpty)
                fila['nombre_ocupante'],
              'Cubículo ${fila['numero_cubiculo']}',
            ].join(' · '),
            'tipo': 'Cubículo',
            'categoria': 'cubiculo',
            'pisos': fila['espacios']['pisos'],
          }),
      ];
    } on PostgrestException catch (error) {
      // El catálogo inicial no incluye esta extensión.
      if (error.code == 'PGRST205' || error.code == '42P01') return const [];
      rethrow;
    }
  }

  Future<List<TipoEspacioDTO>> obtenerTiposEspacio() async {
    final filas = await _client.client
        .schema('catalogo')
        .from('tipos_espacio')
        .select();
    return filas.map(TipoEspacioDTO.fromJson).toList();
  }
}
