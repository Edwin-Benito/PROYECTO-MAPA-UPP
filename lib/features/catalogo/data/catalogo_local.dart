import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/utils/texto_busqueda.dart';
import '../../busqueda/domain/entities/resultado_busqueda.dart';
import '../../busqueda/domain/entities/tipo_espacio.dart';
import '../../busqueda/domain/repositories/busqueda_repository.dart';
import '../../espacio/data/dto/cubiculo_dto.dart';
import '../../espacio/data/dto/espacio_detalle_dto.dart';
import '../../espacio/domain/entities/cubiculo.dart';
import '../../espacio/domain/entities/espacio_detalle.dart';
import '../../espacio/domain/repositories/cubiculos_repository.dart';
import '../../espacio/domain/repositories/espacio_repository.dart';
import '../../mapa/data/dto/edificio_dto.dart';
import '../../mapa/data/dto/piso_dto.dart';
import '../../mapa/data/dto/plano_dto.dart';
import '../../mapa/domain/entities/edificio.dart';
import '../../mapa/domain/entities/piso.dart';
import '../../mapa/domain/entities/plano.dart';
import '../../mapa/domain/repositories/catalogo_repository.dart';
import 'snapshot_catalogo.dart';

typedef VersionCatalogo = ({int version, DateTime actualizadoEn});

abstract interface class AlmacenCatalogo {
  Future<VersionCatalogo> preparar();
  Future<VersionCatalogo> instalar(SnapshotCatalogo snapshot);
}

/// Fuente común de lectura para mapa, búsqueda y fichas.
final class CatalogoLocal
    implements
        AlmacenCatalogo,
        CatalogoRepository,
        BusquedaRepository,
        EspacioRepository,
        CubiculosRepository {
  CatalogoLocal(this._abrir, this._leerInicial, {DateTime Function()? ahora})
    : _ahora = ahora ?? DateTime.now;

  final Future<Database> Function() _abrir;
  final Future<SnapshotCatalogo> Function() _leerInicial;
  final DateTime Function() _ahora;
  Future<VersionCatalogo>? _preparacion;
  VersionCatalogo? _preparada;

  @override
  Future<VersionCatalogo> preparar() {
    final preparada = _preparada;
    if (preparada != null) return Future.value(preparada);
    return _preparacion ??= _preparar();
  }

  Future<VersionCatalogo> _preparar() async {
    try {
      final base = await _abrir();
      return _preparada =
          await _version(base) ?? await _instalar(base, await _leerInicial());
    } finally {
      _preparacion = null;
    }
  }

  Future<Database> _base() async {
    // Después de preparar solo se publican reemplazos transaccionales.
    await preparar();
    return _abrir();
  }

  @override
  Future<VersionCatalogo> instalar(SnapshotCatalogo snapshot) async {
    final instalada = await _instalar(await _base(), snapshot);
    if (_preparada!.version <= instalada.version) _preparada = instalada;
    return instalada;
  }

  Future<VersionCatalogo> _instalar(Database base, SnapshotCatalogo snapshot) =>
      base.transaction((transaccion) async {
        final anterior = await _version(transaccion);
        if (anterior != null && anterior.version >= snapshot.version) {
          return anterior;
        }
        if (anterior != null) await _validarIdentidad(transaccion, snapshot);
        final lote = transaccion.batch();
        for (final tabla in tablasCatalogo.reversed) {
          lote.delete('catalogo_$tabla');
        }
        for (final tabla in tablasCatalogo) {
          for (final fila in snapshot.filas(tabla)) {
            lote.insert('catalogo_$tabla', _persistir(tabla, fila));
          }
        }
        final actualizadoEn = _ahora().toUtc();
        lote.insert('catalogo_estado', {
          'id': 1,
          'version': snapshot.version,
          'actualizado_en': actualizadoEn.toIso8601String(),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        await lote.commit(noResult: true);
        return (version: snapshot.version, actualizadoEn: actualizadoEn);
      });

  Future<void> _validarIdentidad(
    Transaction transaccion,
    SnapshotCatalogo snapshot,
  ) async {
    final edificios = {
      for (final fila in await transaccion.query(
        'catalogo_edificios',
        columns: ['codigo', 'id'],
      ))
        fila['codigo']: fila['id'],
    };
    final pisos = {
      for (final fila in await transaccion.query('catalogo_pisos'))
        (fila['edificio_id'], fila['numero']): fila['id'],
    };
    for (final fila in snapshot.filas('edificios')) {
      final anterior = edificios[fila['codigo']];
      if (anterior != null && fila['id'] != anterior) {
        throw const FormatException('Cambió el identificador de un edificio.');
      }
    }
    for (final fila in snapshot.filas('pisos')) {
      final anterior = pisos[(fila['edificio_id'], fila['numero'])];
      if (anterior != null && fila['id'] != anterior) {
        throw const FormatException('Cambió el identificador de un piso.');
      }
    }
  }

  Future<VersionCatalogo?> _version(DatabaseExecutor base) async {
    final filas = await base.rawQuery('''
      SELECT version, actualizado_en FROM catalogo_estado
      WHERE id = 1 AND EXISTS (SELECT 1 FROM catalogo_edificios)
    ''');
    if (filas.isEmpty) return null;
    final fila = filas.single;
    final fecha = DateTime.tryParse(fila['actualizado_en'] as String);
    if (fecha == null) return null;
    return (version: fila['version'] as int, actualizadoEn: fecha);
  }

  static FilaCatalogo _persistir(String tabla, FilaCatalogo fila) {
    return switch (tabla) {
      'edificios' => {
        'id': fila['id'],
        'codigo': fila['codigo'],
        'nombre': fila['nombre'],
        'busqueda': normalizarBusqueda(
          [
            fila['id'],
            fila['nombre'],
            fila['codigo'],
            ...fila['alias'] as List<String>,
          ].join(' '),
        ),
        'datos': jsonEncode(fila),
      },
      'espacios' => {
        'id': fila['id'],
        'piso_id': fila['piso_id'],
        'tipo_id': fila['tipo_id'],
        'nombre': fila['nombre'],
        'busqueda': normalizarBusqueda(
          [
            fila['id'],
            fila['nombre'],
            fila['codigo'],
            fila['descripcion'],
            ...fila['alias'] as List<String>,
          ].whereType<String>().join(' '),
        ),
        'datos': jsonEncode(fila),
      },
      'tipos' => {
        ...fila,
        'busqueda': normalizarBusqueda(
          fila['nombre'].toString() + ' ' + fila['categoria'].toString(),
        ),
      },
      'cubiculos' => {
        ...fila,
        'busqueda': normalizarBusqueda(
          "cubículo ${fila['numero_cubiculo']} ${fila['id']}",
        ),
      },
      'planos' => {
        'id': fila['id'],
        'piso_id': fila['piso_id'],
        'version': fila['version'],
        'datos': jsonEncode(fila),
      },
      _ => fila,
    };
  }

  static Map<String, dynamic> _datos(FilaCatalogo fila) =>
      jsonDecode(fila['datos'] as String) as Map<String, dynamic>;

  @override
  Future<List<Edificio>> obtenerEdificios() async {
    final filas = await (await _base()).query(
      'catalogo_edificios',
      orderBy: 'nombre COLLATE NOCASE, id',
    );
    return filas
        .map((fila) => EdificioDTO.fromJson(_datos(fila)).toEntity())
        .toList();
  }

  @override
  Future<List<Piso>> obtenerPisosPorEdificio(String edificioId) async {
    final filas = await (await _base()).query(
      'catalogo_pisos',
      where: 'edificio_id = ?',
      whereArgs: [edificioId],
      orderBy: 'numero',
    );
    return filas.map((fila) => PisoDTO.fromJson(fila).toEntity()).toList();
  }

  @override
  Future<Plano?> obtenerPlanoPorPiso(String pisoId) async {
    final filas = await (await _base()).query(
      'catalogo_planos',
      where: 'piso_id = ?',
      whereArgs: [pisoId],
      orderBy: 'version DESC',
      limit: 1,
    );
    return filas.isEmpty
        ? null
        : PlanoDTO.fromJson(_datos(filas.single)).toEntity();
  }

  static const _contexto = '''
    p.edificio_id, p.nombre AS piso_nombre, p.numero AS piso,
    e.nombre AS edificio, e.busqueda AS busqueda_edificio
  ''';
  static const _uniones = '''
    JOIN catalogo_pisos p ON p.id = s.piso_id
    JOIN catalogo_edificios e ON e.id = p.edificio_id
    JOIN catalogo_tipos t ON t.id = s.tipo_id
  ''';

  @override
  Future<EspacioDetalle?> obtenerEspacio(String espacioId) async {
    final filas = await (await _base()).rawQuery(
      '''
      SELECT s.datos, t.nombre AS tipo, t.categoria, $_contexto
      FROM catalogo_espacios s $_uniones WHERE s.id = ?
    ''',
      [espacioId],
    );
    if (filas.isEmpty) return null;
    final fila = filas.single;
    return EspacioDetalleDTO.fromJson({..._datos(fila), ...fila}).toEntity();
  }

  @override
  Future<List<Cubiculo>> obtenerCubiculosPorEspacio(String espacioId) async {
    final filas = await (await _base()).query(
      'catalogo_cubiculos',
      where: 'espacio_id = ?',
      whereArgs: [espacioId],
      orderBy: 'numero_cubiculo COLLATE NOCASE, id',
    );
    return [
      for (final fila in filas)
        CubiculoDTO.fromJson({...fila, 'nombre_ocupante': ''}).toEntity(),
    ];
  }

  @override
  Future<List<TipoEspacio>> obtenerTiposEspacio() async {
    final filas = await (await _base()).query(
      'catalogo_tipos',
      orderBy: 'nombre COLLATE NOCASE, id',
    );
    return [
      for (final fila in filas)
        TipoEspacio(
          id: fila['id'] as String,
          nombre: fila['nombre'] as String,
          categoria: fila['categoria'] as String,
          icono: fila['icono'] as String? ?? '',
        ),
    ];
  }

  @override
  Future<List<ResultadoBusqueda>> buscarEspacios(
    String termino, {
    List<String>? categorias,
    String? edificioId,
    String? pisoId,
    int desplazamiento = 0,
    int limite = 50,
  }) async {
    if (!consultaBusquedaValida(termino)) return const [];
    final base = await _base();
    final filtros = categorias?.toSet().toList() ?? const <String>[];
    final texto = normalizarBusqueda(termino);
    final fragmentos = texto.isEmpty
        ? const <String>[]
        : texto.split(' ').take(24).toList();

    final filtrosSql = [
      if (filtros.isNotEmpty)
        "categoria IN (${List.filled(filtros.length, '?').join(',')})"
      else if (texto.isEmpty)
        "espacio_padre_id IS NULL",
      if (edificioId != null) 'edificio_id = ?',
      if (pisoId != null) 'piso_id = ?',
      for (final _ in fragmentos)
        "(instr(busqueda, ?) > 0 OR instr(busqueda_edificio, ?) > 0)",
    ];
    final condicion = filtrosSql.isEmpty
        ? ''
        : 'WHERE ${filtrosSql.join(' AND ')}';
    final filas = await base.rawQuery(
      '''
      SELECT * FROM (
        SELECT s.id, s.nombre, t.nombre AS tipo, t.categoria, $_contexto,
               s.piso_id, NULL AS espacio_padre_id,
               s.busqueda || ' ' || t.busqueda AS busqueda
        FROM catalogo_espacios s $_uniones
        UNION ALL
        SELECT c.id, 'Cubículo ' || c.numero_cubiculo AS nombre,
               'Cubículo' AS tipo, 'cubiculo' AS categoria, $_contexto,
               s.piso_id, s.id AS espacio_padre_id, c.busqueda
        FROM catalogo_cubiculos c
        JOIN catalogo_espacios s ON s.id = c.espacio_id $_uniones
      )
      $condicion
      ORDER BY nombre COLLATE NOCASE, id
      LIMIT ? OFFSET ?
    ''',
      [
        ...filtros,
        if (edificioId != null) edificioId,
        if (pisoId != null) pisoId,
        for (final palabra in fragmentos) ...[palabra, palabra],
        limite > 0 ? limite : 50,
        desplazamiento < 0 ? 0 : desplazamiento,
      ],
    );
    return [
      for (final fila in filas)
        ResultadoBusqueda(
          id: fila['id'] as String,
          nombre: fila['nombre'] as String,
          tipo: fila['tipo'] as String,
          categoria: fila['categoria'] as String,
          edificio: fila['edificio'] as String,
          edificioId: fila['edificio_id'] as String,
          piso: fila['piso'] as int,
          pisoNombre: fila['piso_nombre'] as String,
          espacioPadreId: fila['espacio_padre_id'] as String?,
        ),
    ];
  }
}
