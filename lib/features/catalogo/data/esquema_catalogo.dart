import 'package:sqflite/sqflite.dart';

/// Las relaciones solo pertenecen al catálogo. Los datos legados no se tocan.
const sentenciasCatalogo = [
  '''
CREATE TABLE catalogo_estado (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  version INTEGER NOT NULL CHECK (version >= 1),
  actualizado_en TEXT NOT NULL
)
''',
  '''
CREATE TABLE catalogo_edificios (
  id TEXT PRIMARY KEY NOT NULL,
  codigo TEXT NOT NULL COLLATE NOCASE UNIQUE,
  nombre TEXT NOT NULL,
  busqueda TEXT NOT NULL,
  datos TEXT NOT NULL
)
''',
  '''
CREATE TABLE catalogo_pisos (
  id TEXT PRIMARY KEY NOT NULL,
  edificio_id TEXT NOT NULL REFERENCES catalogo_edificios(id),
  numero INTEGER NOT NULL,
  nombre TEXT NOT NULL,
  UNIQUE (edificio_id, numero)
)
''',
  '''
CREATE TABLE catalogo_tipos (
  id TEXT PRIMARY KEY NOT NULL,
  nombre TEXT NOT NULL,
  categoria TEXT NOT NULL,
  busqueda TEXT NOT NULL,
  icono TEXT
)
''',
  '''
CREATE TABLE catalogo_espacios (
  id TEXT PRIMARY KEY NOT NULL,
  piso_id TEXT NOT NULL REFERENCES catalogo_pisos(id),
  tipo_id TEXT NOT NULL REFERENCES catalogo_tipos(id),
  nombre TEXT NOT NULL,
  busqueda TEXT NOT NULL,
  datos TEXT NOT NULL
)
''',
  '''
CREATE TABLE catalogo_cubiculos (
  id TEXT PRIMARY KEY NOT NULL,
  espacio_id TEXT NOT NULL REFERENCES catalogo_espacios(id),
  numero_cubiculo TEXT NOT NULL,
  busqueda TEXT NOT NULL,
  UNIQUE (espacio_id, numero_cubiculo)
)
''',
  '''
CREATE TABLE catalogo_planos (
  id TEXT PRIMARY KEY NOT NULL,
  piso_id TEXT NOT NULL REFERENCES catalogo_pisos(id),
  version INTEGER NOT NULL,
  datos TEXT NOT NULL,
  UNIQUE (piso_id, version)
)
''',
  'CREATE INDEX catalogo_espacios_piso ON catalogo_espacios(piso_id)',
  'CREATE INDEX catalogo_espacios_tipo ON catalogo_espacios(tipo_id)',
];

Future<void> crearTablasCatalogo(Database db) async {
  for (final sentencia in sentenciasCatalogo) {
    await db.execute(sentencia);
  }
}
