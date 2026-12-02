import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';

import 'package:potro_mapa/features/mapa/domain/entities/arista_navegacion.dart';
import 'package:potro_mapa/features/mapa/domain/entities/nodo_navegacion.dart';

import '../../../catalogo/data/esquema_catalogo.dart';

// Ruta base para la base de datos offline.
const String _dbName = 'potro_mapa_offline.db';
const int _dbVersion = 2;

// SQLs de creación de tablas.
const _sqlCreateNodos = '''
  CREATE TABLE IF NOT EXISTS nodos_navegacion (
    id TEXT PRIMARY KEY,
    edificio_id TEXT NOT NULL,
    piso_id TEXT NOT NULL,
    lat REAL NOT NULL,
    lng REAL NOT NULL,
    tipo_nodo TEXT NOT NULL DEFAULT 'paso',
    accesible INTEGER NOT NULL DEFAULT 1
  )
''';

const _sqlCreateAristas = '''
  CREATE TABLE IF NOT EXISTS aristas_navegacion (
    id TEXT PRIMARY KEY,
    nodo_origen TEXT NOT NULL,
    nodo_destino TEXT NOT NULL,
    distancia_metros REAL NOT NULL,
    tiempo_camino_segundos INTEGER NOT NULL,
    accesible INTEGER NOT NULL DEFAULT 1,
    escaleras INTEGER NOT NULL DEFAULT 0
  )
''';

// SQLs de inserción por lote.
const _sqlInsertNodo = '''
  INSERT OR REPLACE INTO nodos_navegacion (id, edificio_id, piso_id, lat, lng, tipo_nodo, accesible)
  VALUES (?, ?, ?, ?, ?, ?, ?)
''';

const _sqlInsertArista = '''
  INSERT OR REPLACE INTO aristas_navegacion (id, nodo_origen, nodo_destino, distancia_metros, tiempo_camino_segundos, accesible, escaleras)
  VALUES (?, ?, ?, ?, ?, ?, ?)
''';

/// Clase que gestiona la base de datos SQLite local para persistencia offline
/// de datos del grafo de navegación y estructuras del campus.
class OfflineDatabase {
  /// Instancia única de la base de datos (patrón Singleton).
  static final OfflineDatabase _instance = OfflineDatabase._internal();

  factory OfflineDatabase() => _instance;

  OfflineDatabase._internal();

  Future<Database>? _apertura;

  /// Comparte la apertura y permite reintentar si falla.
  Future<Database> get database => _apertura ??= _initDatabase();

  Future<Database> _initDatabase() async {
    try {
      final directorio = await getApplicationDocumentsDirectory();
      return await abrir(join(directorio.path, _dbName));
    } catch (_) {
      _apertura = null;
      rethrow;
    }
  }

  static Future<Database> abrir(String ruta) => openDatabase(
    ruta,
    version: _dbVersion,
    onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    onCreate: (db, version) async {
      await db.execute(_sqlCreateNodos);
      await db.execute(_sqlCreateAristas);
      await crearTablasCatalogo(db);
    },
    onUpgrade: (db, anterior, nueva) async {
      if (anterior < 2) await crearTablasCatalogo(db);
    },
  );

  /// Inserta o actualiza un nodo en la base de datos.
  Future<void> insertarNodo(NodoNavegacion nodo) async {
    final db = await database;
    await db.execute(_sqlInsertNodo, [
      nodo.id,
      nodo.edificioId,
      nodo.pisoId,
      nodo.lat,
      nodo.lng,
      nodo.tipoNodo,
      _accesibleAInt(nodo.accesible),
    ]);
  }

  /// Inserta o actualiza una arista en la base de datos.
  Future<void> insertarArista(AristaNavegacion arista) async {
    final db = await database;
    await db.execute(_sqlInsertArista, [
      arista.id,
      arista.nodoOrigen,
      arista.nodoDestino,
      arista.distanciaMetros,
      arista.tiempoCaminoSegundos,
      _accesibleAInt(arista.accesible),
      arista.escaleras ? 1 : 0,
    ]);
  }

  /// Convierte un bool a entero para SQLite (0 o 1).
  static int _accesibleAInt(bool valor) => valor ? 1 : 0;

  /// Obtiene todos los nodos de la base de datos.
  Future<List<NodoNavegacion>> obtenerNodos() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('nodos_navegacion');

    return maps
        .map(
          (map) => NodoNavegacion(
            id: map['id'],
            edificioId: map['edificio_id'],
            pisoId: map['piso_id'],
            lat: map['lat'].toDouble(),
            lng: map['lng'].toDouble(),
            tipoNodo: map['tipo_nodo'] ?? 'paso',
            accesible: map['accesible'] == 1,
          ),
        )
        .toList();
  }

  /// Obtiene todas las aristas de la base de datos.
  Future<List<AristaNavegacion>> obtenerAristas() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'aristas_navegacion',
    );

    return maps
        .map(
          (map) => AristaNavegacion(
            id: map['id'],
            nodoOrigen: map['nodo_origen'],
            nodoDestino: map['nodo_destino'],
            distanciaMetros: map['distancia_metros'].toDouble(),
            tiempoCaminoSegundos: map['tiempo_camino_segundos'].toInt(),
            accesible: map['accesible'] == 1,
            escaleras: map['escaleras'] == 1,
          ),
        )
        .toList();
  }

  /// Cierra la conexión de la base de datos.
  Future<void> close() async {
    final apertura = _apertura;
    if (apertura != null) {
      await (await apertura).close();
      _apertura = null;
    }
  }
}
