-- =============================================================================
-- Potro Mapa - Ampliación para navegación edificio → edificio
-- =============================================================================
-- Ejecutar en Supabase -> SQL Editor -> New query
-- Requisitos previos: modelo-datos.sql, datos-iniciales.sql, ajustar-pisos.sql,
--                     datos-ampliados.sql, exponer-esquemas.sql
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. AGREGAR tipo_edificio a catalogo.edificios
-- -----------------------------------------------------------------------------
ALTER TABLE catalogo.edificios
  ADD COLUMN IF NOT EXISTS tipo_edificio text
    CHECK (tipo_edificio IN ('acceso_directo', 'modulo_interno', 'cafeteria', 'tienda'));

UPDATE catalogo.edificios SET tipo_edificio = 'acceso_directo' WHERE codigo = 'DOC-1';
UPDATE catalogo.edificios SET tipo_edificio = 'acceso_directo' WHERE codigo = 'DOC-2';
UPDATE catalogo.edificios SET tipo_edificio = 'acceso_directo' WHERE codigo = 'BIB-01';
UPDATE catalogo.edificios SET tipo_edificio = 'acceso_directo' WHERE codigo = 'CAMPUS';

-- -----------------------------------------------------------------------------
-- 2. AMPLIAR CHECK de tipos_espacio.categoria
-- -----------------------------------------------------------------------------
ALTER TABLE catalogo.tipos_espacio
  DROP CONSTRAINT IF EXISTS tipos_espacio_categoria_check;

ALTER TABLE catalogo.tipos_espacio
  ADD CONSTRAINT tipos_espacio_categoria_check
  CHECK (categoria IN (
    'biblioteca','cafeteria','sanitario','laboratorio','aula','oficina',
    'cubiculo','auditorio','sala_conferencias','tienda'
  ));

INSERT INTO catalogo.tipos_espacio (nombre, categoria, icono, estado_catalogo)
SELECT * FROM (VALUES
  ('Cubículo', 'cubiculo', 'account_circle', 'activo'::catalogo.estado_catalogo),
  ('Auditorio', 'auditorio', 'theater_comedy', 'activo'::catalogo.estado_catalogo),
  ('Sala de Conferencias', 'sala_conferencias', 'meeting_room', 'activo'::catalogo.estado_catalogo),
  ('Tienda', 'tienda', 'store', 'activo'::catalogo.estado_catalogo)
) AS v(nombre, categoria, icono, estado_catalogo)
WHERE NOT EXISTS (
  SELECT 1 FROM catalogo.tipos_espacio t WHERE t.nombre = v.nombre
);

-- -----------------------------------------------------------------------------
-- 3. CREAR TABLA catalogo.cubiculos
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS catalogo.cubiculos (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  espacio_id uuid NOT NULL REFERENCES catalogo.espacios(id) ON DELETE CASCADE,
  numero_cubiculo text NOT NULL,
  nombre_ocupante text NOT NULL,
  activo boolean NOT NULL DEFAULT true,
  creado_en timestamptz NOT NULL DEFAULT now(),
  actualizado_en timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_cubiculos_espacio_id ON catalogo.cubiculos(espacio_id);
CREATE INDEX IF NOT EXISTS idx_cubiculos_activo ON catalogo.cubiculos(activo);

GRANT USAGE ON SCHEMA catalogo TO anon, authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA catalogo TO anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA catalogo GRANT SELECT ON TABLES TO anon, authenticated;

-- -----------------------------------------------------------------------------
-- 4. INSERTAR EDIFICIOS NUEVOS
-- -----------------------------------------------------------------------------
INSERT INTO catalogo.edificios (nombre, codigo, coordenadas, activo, estado_edificio, tipo_edificio)
SELECT * FROM (VALUES
  (
    'Cafetería 1', 'CAF-01',
    '{"lat": 19.97938019570384, "lng": -98.6845624077344, "tipo": "edificio", "fuente": "KML Google Earth"}'::jsonb,
    true, 'operativo'::catalogo.estado_edificio, 'cafeteria'
  ),
  (
    'Cafetería 2', 'CAF-02',
    '{"lat": 19.97897595598792, "lng": -98.68672754237643, "tipo": "edificio", "fuente": "KML Google Earth"}'::jsonb,
    true, 'operativo'::catalogo.estado_edificio, 'cafeteria'
  ),
  (
    'Tienda/Papelería 1', 'TIENDA-01',
    '{"lat": 19.98042525617573, "lng": -98.68557976164459, "tipo": "edificio", "fuente": "KML Google Earth"}'::jsonb,
    true, 'operativo'::catalogo.estado_edificio, 'tienda'
  ),
  (
    'Módulo de Salones 1', 'MOD-01',
    '{"lat": 19.97965362356694, "lng": -98.68443822056123, "tipo": "edificio", "fuente": "KML Google Earth"}'::jsonb,
    true, 'operativo'::catalogo.estado_edificio, 'modulo_interno'
  )
) AS v(nombre, codigo, coordenadas, activo, estado_edificio, tipo_edificio)
WHERE NOT EXISTS (
  SELECT 1 FROM catalogo.edificios e WHERE e.codigo = v.codigo
);

-- Pisos para los nuevos edificios (solo Planta Baja)
INSERT INTO catalogo.pisos (edificio_id, numero, nombre, activo, estado_piso)
SELECT e.id, 1, 'Planta Baja', true, 'operativo'::catalogo.estado_piso
FROM catalogo.edificios e
WHERE e.codigo IN ('CAF-01', 'CAF-02', 'TIENDA-01', 'MOD-01')
  AND NOT EXISTS (
    SELECT 1 FROM catalogo.pisos p WHERE p.edificio_id = e.id AND p.numero = 1
  );

-- -----------------------------------------------------------------------------
-- 5. INSERTAR NODOS DE ACCESO en navegacion.nodos
-- -----------------------------------------------------------------------------
INSERT INTO navegacion.nodos (edificio_id, piso_id, x, y, tipo_nodo, accesible)
SELECT e.id, p.id, v.lng, v.lat, 'acceso'::navegacion.tipo_nodo, true
FROM (VALUES
  ('DOC-1', -98.68626519082557, 19.97873011532056),
  ('DOC-1', -98.68597393716394, 19.97882608358492),
  ('DOC-1', -98.68656587983658, 19.97889175148148),
  ('DOC-2', -98.68401362968535, 19.98096536937658),
  ('DOC-2', -98.68390073008935, 19.98123284513671),
  ('BIB-01', -98.683801347312, 19.98013374031852),
  ('BIB-01', -98.68382160195192, 19.9804699906334),
  ('BIB-01', -98.68362555597555, 19.98039816627118),
  ('CAF-01', -98.68464276881417, 19.97941847639545),
  ('CAF-02', -98.68668154716956, 19.97900438542506)
) AS v(codigo_edificio, lng, lat)
JOIN catalogo.edificios e ON e.codigo = v.codigo_edificio
JOIN catalogo.pisos p ON p.edificio_id = e.id AND p.numero = 1
WHERE NOT EXISTS (
  SELECT 1 FROM navegacion.nodos n
  WHERE n.edificio_id = e.id AND n.x = v.lng AND n.y = v.lat
);

-- -----------------------------------------------------------------------------
-- 6. INSERTAR ARISTAS acceso ↔ perímetro
-- -----------------------------------------------------------------------------
INSERT INTO navegacion.aristas (
  nodo_origen, nodo_destino, distancia_m, tiempo_camino, accesible, escaleras
)
WITH access_nodes AS (
  SELECT n.id AS nodo_id, n.x AS lng, n.y AS lat
  FROM navegacion.nodos n
  JOIN catalogo.edificios e ON e.id = n.edificio_id
  WHERE n.tipo_nodo = 'acceso'::navegacion.tipo_nodo
    AND e.codigo <> 'CAMPUS'
),
perimeter_nodes AS (
  SELECT n.id AS nodo_id, n.x AS lng, n.y AS lat
  FROM navegacion.nodos n
  JOIN catalogo.edificios e ON e.id = n.edificio_id
  WHERE e.codigo = 'CAMPUS'
),
distances AS (
  SELECT
    a.nodo_id AS nodo_origen,
    p.nodo_id AS nodo_destino,
    6371000 * 2 * asin(
      sqrt(
        power(sin(radians((p.lat - a.lat) / 2)), 2)
        + cos(radians(a.lat)) * cos(radians(p.lat))
          * power(sin(radians((p.lng - a.lng) / 2)), 2)
      )
    ) AS distancia_m
  FROM access_nodes a
  CROSS JOIN perimeter_nodes p
),
nearest AS (
  SELECT DISTINCT ON (nodo_origen) nodo_origen, nodo_destino, distancia_m
  FROM distances
  ORDER BY nodo_origen, distancia_m ASC
)
SELECT
  nodo_origen,
  nodo_destino,
  round(distancia_m::numeric, 2)::float8 AS distancia_m,
  GREATEST(1, round(distancia_m::numeric / 1.4))::int AS tiempo_camino,
  true AS accesible,
  false AS escaleras
FROM nearest
WHERE NOT EXISTS (
  SELECT 1 FROM navegacion.aristas ar
  WHERE ar.nodo_origen = nearest.nodo_origen
    AND ar.nodo_destino = nearest.nodo_destino
);

-- =============================================================================
-- VERIFICACIÓN
-- =============================================================================
SELECT codigo, nombre, tipo_edificio FROM catalogo.edificios ORDER BY codigo;
SELECT nombre, categoria FROM catalogo.tipos_espacio ORDER BY categoria;
SELECT count(*) AS total_cubiculos FROM catalogo.cubiculos;
SELECT e.codigo AS edificio, n.x AS lng, n.y AS lat FROM navegacion.nodos n JOIN catalogo.edificios e ON e.id = n.edificio_id WHERE n.tipo_nodo = 'acceso'::navegacion.tipo_nodo AND e.codigo <> 'CAMPUS' ORDER BY e.codigo;
SELECT e.codigo AS edificio, count(a.id) AS aristas FROM navegacion.aristas a JOIN navegacion.nodos n ON n.id = a.nodo_origen JOIN catalogo.edificios e ON e.id = n.edificio_id WHERE e.codigo <> 'CAMPUS' GROUP BY e.codigo ORDER BY e.codigo;
