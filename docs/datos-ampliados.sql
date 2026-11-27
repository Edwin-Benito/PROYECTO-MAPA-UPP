-- =============================================================================
-- Potro Mapa - Ampliación del catálogo de espacios (~24 espacios)
-- =============================================================================
-- IMPORTANTE - ORDEN DE EJECUCIÓN
--   Ejecuta PRIMERO `docs/ajustar-pisos.sql`, que deja la estructura real:
--     DOC-1  -> piso 1 (Planta Baja) y 2 (Planta Alta)
--     BIB-01 -> piso 1 (Planta Baja) y 2 (Planta Alta)
--     DOC-2  -> piso -1 (Sótano), 1 (Planta Intermedia) y 2 (Segundo Piso)
--     CAMPUS -> piso 1 (contenedor del perímetro)
--   Este script usa el NÚMERO de piso en los JOIN, nunca el nombre.
--
-- INSTRUCCIONES DE USO
--   1. Supabase -> SQL Editor -> New query.
--   2. Pega TODO este archivo y pulsa Run.
--   3. Revisa las consultas de verificación del final.
--
-- CARACTERÍSTICAS
--   - Idempotente: no duplica espacios; omite los nombres que ya existen.
--   - No repite los nombres sembrados ('Aula ... - P1').
--   - Coordenadas: al no disponer de polígonos individuales, cada espacio
--     nuevo guarda como referencia el centro (lat/lng) de su edificio con
--     "tipo": "punto_referencia". La función public.buscar_espacios sabe leer
--     tanto polígonos como puntos.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Espacios nuevos
--    Columnas de la plantilla:
--      codigo_edificio, numero_piso, tipo, nombre, descripcion, capacidad, estado
--    Capacidades: aula 30-45, laboratorio 20-30, biblioteca 30-60,
--                 oficina 4-10, sanitario NULL.
-- -----------------------------------------------------------------------------
INSERT INTO catalogo.espacios (
  piso_id,
  tipo_id,
  nombre,
  descripcion,
  capacidad,
  activo,
  estado_espacio,
  coordenadas,
  actualizado_en
)
SELECT
  p.id,
  t.id,
  v.nombre,
  v.descripcion,
  v.capacidad,
  true,
  v.estado::catalogo.estado_espacio,
  jsonb_build_object(
    'tipo', 'punto_referencia',
    'lat', ed.coordenadas -> 'lat',
    'lng', ed.coordenadas -> 'lng'
  ),
  now()
FROM (
  VALUES
    -- ===================== DOC-1: pisos 1 y 2 ==============================
    ('DOC-1',  1, 'Aula',
     'Aula 101',
     'Aula de usos múltiples en planta baja del Edificio de Docencia 1',
     40, 'disponible'),
    ('DOC-1',  1, 'Aula',
     'Aula 102',
     'Aula con proyector en planta baja del Edificio de Docencia 1',
     35, 'disponible'),
    ('DOC-1',  1, 'Sanitario',
     'Sanitarios Docencia 1 - Planta Baja',
     'Sanitarios de planta baja del Edificio de Docencia 1',
     NULL, 'disponible'),
    ('DOC-1',  1, 'Oficina',
     'Oficina de Servicios Escolares',
     'Atención a estudiantes y trámites escolares',
     6, 'disponible'),
    ('DOC-1',  2, 'Aula',
     'Aula 201',
     'Aula en planta alta del Edificio de Docencia 1',
     40, 'disponible'),
    ('DOC-1',  2, 'Aula',
     'Aula 202',
     'Aula en planta alta del Edificio de Docencia 1',
     35, 'disponible'),
    ('DOC-1',  2, 'Laboratorio',
     'Laboratorio de Cómputo 1',
     'Laboratorio con 25 equipos de cómputo',
     25, 'disponible'),
    ('DOC-1',  2, 'Oficina',
     'Coordinación Académica',
     'Oficina de coordinación académica',
     8, 'disponible'),
    ('DOC-1',  2, 'Oficina',
     'Sala de Tutorías',
     'Espacio para tutorías y asesorías académicas',
     10, 'disponible'),

    -- ===================== BIB-01: pisos 1 y 2 =============================
    ('BIB-01', 1, 'Biblioteca',
     'Sala de Lectura',
     'Sala principal de lectura de la biblioteca',
     60, 'disponible'),
    ('BIB-01', 1, 'Biblioteca',
     'Hemeroteca',
     'Colección de revistas y publicaciones periódicas',
     40, 'disponible'),
    ('BIB-01', 1, 'Sanitario',
     'Sanitarios Biblioteca - Planta Baja',
     'Sanitarios de planta baja de la biblioteca',
     NULL, 'disponible'),
    ('BIB-01', 2, 'Biblioteca',
     'Sala de Estudio Grupal',
     'Sala para trabajo colaborativo en grupo',
     30, 'disponible'),
    ('BIB-01', 2, 'Oficina',
     'Oficina de Biblioteca',
     'Administración y préstamo de la biblioteca',
     5, 'disponible'),
    ('BIB-01', 2, 'Laboratorio',
     'Laboratorio de Digitalización',
     'Digitalización de acervo y documentos',
     20, 'disponible'),
    ('BIB-01', 2, 'Biblioteca',
     'Archivo Bibliográfico',
     'Resguardo de acervo histórico y tesis',
     10, 'disponible'),

    -- ===================== DOC-2: pisos -1, 1 y 2 ==========================
    ('DOC-2', -1, 'Laboratorio',
     'Laboratorio de Física',
     'Laboratorio de física con equipo especializado',
     20, 'mantenimiento'),
    ('DOC-2', -1, 'Oficina',
     'Archivo General',
     'Archivo administrativo en el sótano del Edificio de Docencia 2',
     4, 'disponible'),
    ('DOC-2',  1, 'Aula',
     'Aula 111',
     'Aula en planta intermedia del Edificio de Docencia 2',
     45, 'disponible'),
    ('DOC-2',  1, 'Cafetería',
     'Cafetería Central',
     'Cafetería principal del campus',
     60, 'disponible'),
    ('DOC-2',  1, 'Sanitario',
     'Sanitarios Docencia 2 - Planta Intermedia',
     'Sanitarios de planta intermedia del Edificio de Docencia 2',
     NULL, 'disponible'),
    ('DOC-2',  2, 'Aula',
     'Aula 211',
     'Aula en segundo piso del Edificio de Docencia 2',
     40, 'disponible'),
    ('DOC-2',  2, 'Aula',
     'Aula 212',
     'Aula en segundo piso del Edificio de Docencia 2',
     35, 'disponible'),
    ('DOC-2',  2, 'Laboratorio',
     'Laboratorio de Redes',
     'Laboratorio de redes y telecomunicaciones',
     24, 'disponible')
) AS v(
  codigo_edificio,
  numero_piso,
  tipo,
  nombre,
  descripcion,
  capacidad,
  estado
)
JOIN catalogo.edificios AS ed ON ed.codigo = v.codigo_edificio
JOIN catalogo.pisos AS p
  ON p.edificio_id = ed.id
 AND p.numero = v.numero_piso
JOIN catalogo.tipos_espacio AS t ON t.nombre = v.tipo
WHERE NOT EXISTS (
  SELECT 1
  FROM catalogo.espacios AS x
  WHERE x.nombre = v.nombre
);

-- =============================================================================
-- VERIFICACIÓN
-- =============================================================================

-- 1. Conteo total y por estado (debe haber 27: 3 sembrados + 24 nuevos).
SELECT 'Total de espacios: ' || count(*) AS total
FROM catalogo.espacios
WHERE activo = true;

SELECT estado_espacio, count(*) AS espacios
FROM catalogo.espacios
WHERE activo = true
GROUP BY estado_espacio
ORDER BY estado_espacio;

-- 2. Conteo por edificio y piso (debe respetar los niveles reales; DOC-1 y
--    BIB-01 solo 1 y 2; DOC-2 -1, 1 y 2; CAMPUS sin espacios).
SELECT
  ed.codigo AS edificio,
  p.numero AS piso,
  p.nombre AS nivel,
  count(es.id) AS espacios,
  coalesce(sum(es.capacidad), 0) AS capacidad_total
FROM catalogo.edificios AS ed
JOIN catalogo.pisos AS p ON p.edificio_id = ed.id
LEFT JOIN catalogo.espacios AS es
  ON es.piso_id = p.id
 AND es.activo = true
GROUP BY ed.codigo, ed.nombre, p.numero, p.nombre
ORDER BY ed.codigo, p.numero;

-- 3. Listado de los espacios nuevos con su tipo y ubicación.
SELECT
  ed.codigo AS edificio,
  p.numero AS piso,
  t.nombre AS tipo,
  es.nombre AS espacio,
  es.capacidad,
  es.estado_espacio
FROM catalogo.espacios AS es
JOIN catalogo.pisos AS p ON p.id = es.piso_id
JOIN catalogo.edificios AS ed ON ed.id = p.edificio_id
JOIN catalogo.tipos_espacio AS t ON t.id = es.tipo_id
WHERE es.nombre NOT LIKE '% - P1'
ORDER BY ed.codigo, p.numero, es.nombre;
