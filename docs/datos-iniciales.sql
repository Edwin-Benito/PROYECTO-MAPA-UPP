-- =============================================================================
-- Datos iniciales para "Potro Mapa" - Campus UPP
-- Extraído del archivo UPP.kml (Google Earth)
--
-- Estructura del KML:
--   - "Area y Perimetro de la Universidad": polígono del perímetro del campus
--   - Puntos A-F: vértices del perímetro (van en navegacion.nodos)
--   - Edificios reales: Docencia 1, Biblioteca, Docencia 2 (van en catalogo.edificios)
--   - Espacios dentro de cada edificio: polígonos (van en catalogo.espacios)
-- =============================================================================

-- 1. TIPOS DE ESPACIO (categorías para búsqueda y filtros)
-- NOTA: Se omite 'Coordinación' porque el CHECK constraint de la tabla
-- no acepta ese valor en la columna categoria.
INSERT INTO catalogo.tipos_espacio (nombre, categoria, icono, estado_catalogo)
SELECT * FROM (VALUES
  ('Aula', 'aula', 'school', 'activo'::catalogo.estado_catalogo),
  ('Laboratorio', 'laboratorio', 'science', 'activo'::catalogo.estado_catalogo),
  ('Biblioteca', 'biblioteca', 'library_books', 'activo'::catalogo.estado_catalogo),
  ('Cafetería', 'cafeteria', 'local_cafe', 'activo'::catalogo.estado_catalogo),
  ('Sanitario', 'sanitario', 'restroom', 'activo'::catalogo.estado_catalogo),
  ('Oficina', 'oficina', 'business', 'activo'::catalogo.estado_catalogo)
) AS v(nombre, categoria, icono, estado_catalogo)
WHERE NOT EXISTS (
  SELECT 1 FROM catalogo.tipos_espacio t WHERE t.nombre = v.nombre
);

-- 2. EDIFICIOS del campus (solo construcciones reales + edificio contenedor para perímetro)
INSERT INTO catalogo.edificios (nombre, codigo, coordenadas, activo, estado_edificio)
SELECT * FROM (VALUES
  (
    'Edificio de Docencia 1',
    'DOC-1',
    '{"lat": 19.97883466691549, "lng": -98.68624950071452, "fuente": "KML Google Earth", "altitud_m": 2369.15, "tipo": "edificio"}'::jsonb,
    true, 'operativo'::catalogo.estado_edificio
  ),
  (
    'Biblioteca',
    'BIB-01',
    '{"lat": 19.9802995599431, "lng": -98.68376311668089, "fuente": "KML Google Earth", "altitud_m": 2374.13, "tipo": "edificio"}'::jsonb,
    true, 'operativo'::catalogo.estado_edificio
  ),
  (
    'Edificio de Docencia 2',
    'DOC-2',
    '{"lat": 19.98110777819995, "lng": -98.68396688850463, "fuente": "KML Google Earth", "altitud_m": 2377.56, "tipo": "edificio"}'::jsonb,
    true, 'operativo'::catalogo.estado_edificio
  ),
  (
    'Campus UPP (Perímetro)',
    'CAMPUS',
    '{"lat": 19.98063864046382, "lng": -98.68524438487113, "fuente": "KML Google Earth", "tipo": "perimetro"}'::jsonb,
    true, 'operativo'::catalogo.estado_edificio
  )
) AS v(nombre, codigo, coordenadas, activo, estado_edificio)
WHERE NOT EXISTS (
  SELECT 1 FROM catalogo.edificios e WHERE e.codigo = v.codigo
);

-- 3. PISOS por edificio (incluye el edificio Campus para asociar los nodos del perímetro)
-- Estructura real del campus:
--   DOC-1  -> 2 niveles: Planta Baja, Planta Alta
--   BIB-01 -> 2 niveles: Planta Baja, Planta Alta
--   DOC-2  -> 3 niveles: Sótano (-1), Planta Intermedia (1), Segundo Piso (2)
--   CAMPUS -> 1 nivel contenedor para los nodos del perímetro
INSERT INTO catalogo.pisos (edificio_id, numero, nombre, activo, estado_piso)
SELECT e.id, p.numero, p.nombre, true, 'operativo'::catalogo.estado_piso
FROM catalogo.edificios e
JOIN (VALUES
  ('DOC-1',  1, 'Planta Baja'),
  ('DOC-1',  2, 'Planta Alta'),
  ('BIB-01', 1, 'Planta Baja'),
  ('BIB-01', 2, 'Planta Alta'),
  ('DOC-2', -1, 'Sótano'),
  ('DOC-2',  1, 'Planta Intermedia'),
  ('DOC-2',  2, 'Segundo Piso'),
  ('CAMPUS', 1, 'Planta Baja')
) AS p(codigo_edificio, numero, nombre) ON p.codigo_edificio = e.codigo
WHERE NOT EXISTS (
  SELECT 1 FROM catalogo.pisos pi
  WHERE pi.edificio_id = e.id AND pi.numero = p.numero
);

-- 4. PUNTOS DEL PERÍMETRO (vértices A-F que delimitan el campus)
-- Se asocian al edificio "Campus UPP (Perímetro)" y su piso "Planta Baja"
WITH campus_piso AS (
  SELECT p.id AS piso_id
  FROM catalogo.pisos p
  JOIN catalogo.edificios e ON e.id = p.edificio_id
  WHERE e.codigo = 'CAMPUS' AND p.numero = 1
  LIMIT 1
)
INSERT INTO navegacion.nodos (edificio_id, piso_id, x, y, tipo_nodo, accesible)
SELECT
  e.id,
  cp.piso_id,
  v.x,
  v.y,
  'acceso'::navegacion.tipo_nodo,
  true
FROM catalogo.edificios e
CROSS JOIN campus_piso cp
CROSS JOIN (VALUES
  (-98.68579657001486, 19.97737891390045),
  (-98.68515283720981, 19.97915779473003),
  (-98.68261842037501, 19.97830454470597),
  (-98.6817663769675, 19.98132658742261),
  (-98.68543642920623, 19.98237880246438),
  (-98.68717126439702, 19.97785574223694)
) AS v(x, y)
WHERE e.codigo = 'CAMPUS';

-- 5. ESPACIOS dentro de cada edificio (coordenadas de polígono del KML)
-- Los espacios se asocian al piso 1 (Planta Baja) de cada edificio real
INSERT INTO catalogo.espacios (piso_id, tipo_id, nombre, descripcion, capacidad, activo, estado_espacio, coordenadas, actualizado_en)
SELECT
  p.id,
  t.id,
  e.nombre_espacio,
  e.descripcion,
  e.capacidad,
  true,
  'disponible'::catalogo.estado_espacio,
  e.coordenadas,
  now()
FROM (
  VALUES
    ('DOC-1', 'Aula Docencia 1 - P1', 'Aula en Edificio de Docencia 1', 40,
     '{"tipo": "poligono", "coordenadas": [[-98.68651009542651, 19.97904405963849], [-98.68659410952554, 19.97884859336203], [-98.68601107224291, 19.97863708539787], [-98.68592841606768, 19.97883451997723], [-98.68651009542651, 19.97904405963849]]}'::jsonb),
    ('BIB-01', 'Aula Biblioteca - P1', 'Aula en Biblioteca', 35,
     '{"tipo": "poligono", "coordenadas": [[-98.68393071618364, 19.98050187959691], [-98.68399805724981, 19.98032507625564], [-98.68384905529314, 19.98027562945461], [-98.68388395998538, 19.98017226597391], [-98.6837085644956, 19.98011909205675], [-98.68368636200456, 19.98017608967205], [-98.68360129657056, 19.980147297558], [-98.68352083457891, 19.98037146027599], [-98.68393071618364, 19.98050187959691]]}'::jsonb),
    ('DOC-2', 'Aula Docencia 2 - P1', 'Aula en Edificio de Docencia 2', 45,
     '{"tipo": "poligono", "coordenadas": [[-98.68417543742554, 19.98132972657525], [-98.68427629072114, 19.98104734189782], [-98.68374221623696, 19.98088051572734], [-98.68364419363678, 19.98116059927123], [-98.68417543742554, 19.98132972657525]]}'::jsonb)
) AS e(codigo_edificio, nombre_espacio, descripcion, capacidad, coordenadas)
JOIN catalogo.edificios eb ON eb.codigo = e.codigo_edificio
JOIN catalogo.pisos p ON p.edificio_id = eb.id AND p.numero = 1
JOIN catalogo.tipos_espacio t ON t.nombre = 'Aula'
WHERE NOT EXISTS (
  SELECT 1 FROM catalogo.espacios es
  WHERE es.nombre = e.nombre_espacio
);

-- =============================================================================
-- Mensaje de confirmación y verificaciones
-- =============================================================================
SELECT 'Datos iniciales insertados correctamente' AS mensaje;

SELECT 'Tipos de espacio: ' || count(*) AS total FROM catalogo.tipos_espacio;
SELECT 'Edificios: ' || count(*) AS total FROM catalogo.edificios;
SELECT 'Puntos perímetro (A-F): ' || count(*) AS total FROM navegacion.nodos;
SELECT 'Pisos: ' || count(*) AS total FROM catalogo.pisos;
SELECT 'Espacios: ' || count(*) AS total FROM catalogo.espacios;

-- Verificar edificios con coordenadas
SELECT nombre, codigo, coordenadas->>'lat' AS latitud, coordenadas->>'lng' AS longitud
FROM catalogo.edificios
ORDER BY nombre;

-- Verificar puntos del perímetro
SELECT id, x AS longitud, y AS latitud, tipo_nodo, accesible
FROM navegacion.nodos
ORDER BY id;

-- Verificar espacios con sus edificios
SELECT es.nombre AS espacio, p.numero AS piso, ed.nombre AS edificio
FROM catalogo.espacios es
JOIN catalogo.pisos p ON p.id = es.piso_id
JOIN catalogo.edificios ed ON ed.id = p.edificio_id
ORDER BY ed.nombre, p.numero;
