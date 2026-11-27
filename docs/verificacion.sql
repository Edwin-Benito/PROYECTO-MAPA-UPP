-- =============================================================================
-- Potro Mapa - Verificación de salud de los datos
-- =============================================================================
-- Este script es SOLO DE LECTURA: no inserta, actualiza ni borra nada.
--
-- ORDEN RECOMENDADO ANTES DE EJECUTARLO
--   1. docs/modelo-datos.sql        (estructura)
--   2. docs/datos-iniciales.sql     (tipos, edificios, pisos, nodos, 3 espacios)
--   3. docs/ajustar-pisos.sql       (estructura real de pisos)
--   4. docs/datos-ampliados.sql     (24 espacios adicionales)
--   5. docs/datos-navegacion.sql    (aristas del perímetro)
--   6. docs/rpc-campus.sql          (funciones en public)
--
-- INSTRUCCIONES DE USO
--   Supabase -> SQL Editor -> New query -> pega todo -> Run.
--   Cada consulta incluye un comentario con lo que se espera obtener.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. CONTEO POR TABLA
--    Esperado con los scripts anteriores:
--      tipos_espacio 6 | edificios 4 | pisos 8 | espacios 27 | nodos 6
--      aristas: hasta 30 (pares dirigidos del perímetro con distancia < 700 m)
-- -----------------------------------------------------------------------------
SELECT 'catalogo.tipos_espacio' AS tabla, count(*) AS registros
FROM catalogo.tipos_espacio
UNION ALL
SELECT 'catalogo.edificios', count(*) FROM catalogo.edificios
UNION ALL
SELECT 'catalogo.pisos', count(*) FROM catalogo.pisos
UNION ALL
SELECT 'catalogo.espacios', count(*) FROM catalogo.espacios
UNION ALL
SELECT 'navegacion.nodos', count(*) FROM navegacion.nodos
UNION ALL
SELECT 'navegacion.aristas', count(*) FROM navegacion.aristas
ORDER BY tabla;

-- -----------------------------------------------------------------------------
-- 2. PISOS POR EDIFICIO (estructura real)
--    Esperado:
--      BIB-01 -> 2 niveles: 1, 2
--      CAMPUS -> 1 nivel: 1
--      DOC-1  -> 2 niveles: 1, 2
--      DOC-2  -> 3 niveles: -1, 1, 2
--    "estado" debe ser OK en las 4 filas. Si dice REVISAR, ejecuta
--    docs/ajustar-pisos.sql y vuelve a comprobar.
-- -----------------------------------------------------------------------------
WITH esperado(codigo, niveles) AS (
  VALUES
    ('DOC-1',  ARRAY[1, 2]),
    ('BIB-01', ARRAY[1, 2]),
    ('DOC-2',  ARRAY[-1, 1, 2]),
    ('CAMPUS', ARRAY[1])
),
real AS (
  SELECT
    ed.codigo,
    array_agg(p.numero ORDER BY p.numero) AS niveles,
    count(p.id) AS total_pisos
  FROM catalogo.edificios AS ed
  LEFT JOIN catalogo.pisos AS p ON p.edificio_id = ed.id
  GROUP BY ed.codigo
)
SELECT
  esp.codigo AS edificio,
  esp.niveles AS niveles_esperados,
  real.niveles AS niveles_reales,
  coalesce(real.total_pisos, 0) AS total_pisos,
  CASE
    WHEN real.niveles = esp.niveles THEN 'OK'
    ELSE 'REVISAR'
  END AS estado
FROM esperado AS esp
LEFT JOIN real ON real.codigo = esp.codigo
ORDER BY esp.codigo;

-- -----------------------------------------------------------------------------
-- 3. ESPACIOS EN PISOS INEXISTENTES
--    Esperado: 0 filas. DOC-1 y BIB-01 solo tienen pisos 1 y 2; DOC-2 tiene
--    -1, 1 y 2; CAMPUS es solo contenedor de nodos y no debe tener espacios.
-- -----------------------------------------------------------------------------
SELECT
  ed.codigo AS edificio,
  p.numero AS piso,
  p.nombre AS nivel,
  count(es.id) AS espacios
FROM catalogo.espacios AS es
JOIN catalogo.pisos AS p ON p.id = es.piso_id
JOIN catalogo.edificios AS ed ON ed.id = p.edificio_id
WHERE (ed.codigo IN ('DOC-1', 'BIB-01') AND p.numero NOT IN (1, 2))
   OR (ed.codigo = 'DOC-2' AND p.numero NOT IN (-1, 1, 2))
   OR (ed.codigo = 'CAMPUS')
GROUP BY ed.codigo, p.numero, p.nombre
ORDER BY ed.codigo, p.numero;

-- -----------------------------------------------------------------------------
-- 4. ESPACIOS POR EDIFICIO Y PISO
--    Esperado (27 espacios activos):
--      BIB-01 piso 1: 4 | BIB-01 piso 2: 4
--      DOC-1  piso 1: 5 | DOC-1  piso 2: 5
--      DOC-2  piso -1: 2 | piso 1: 4 | piso 2: 3
--      CAMPUS piso 1: 0
--    (Se incluyen los 3 espacios sembrados en el piso 1 de cada edificio.)
-- -----------------------------------------------------------------------------
SELECT
  ed.codigo AS edificio,
  p.numero AS piso,
  p.nombre AS nivel,
  count(es.id) AS espacios,
  coalesce(sum(es.capacidad), 0) AS capacidad_total,
  coalesce(sum(es.capacidad) FILTER (WHERE es.estado_espacio = 'disponible'), 0)
    AS capacidad_disponible
FROM catalogo.edificios AS ed
JOIN catalogo.pisos AS p ON p.edificio_id = ed.id
LEFT JOIN catalogo.espacios AS es
  ON es.piso_id = p.id
 AND es.activo = true
GROUP BY ed.codigo, ed.nombre, p.numero, p.nombre
ORDER BY ed.codigo, p.numero;

-- -----------------------------------------------------------------------------
-- 5. ESPACIOS POR CATEGORÍA
--    Esperado (27 en total):
--      aula 10 | laboratorio 4 | biblioteca 4 | oficina 5 | sanitario 3
--      cafeteria 1
-- -----------------------------------------------------------------------------
SELECT
  t.categoria,
  count(DISTINCT t.id) AS tipos,
  count(es.id) AS espacios,
  coalesce(sum(es.capacidad), 0) AS capacidad_total
FROM catalogo.tipos_espacio AS t
LEFT JOIN catalogo.espacios AS es
  ON es.tipo_id = t.id
 AND es.activo = true
GROUP BY t.categoria
ORDER BY espacios DESC, t.categoria;

-- -----------------------------------------------------------------------------
-- 6. ESPACIOS SIN COORDENADAS O SIN TIPO
--    Esperado: 0 filas. "Sin tipo" no debería ocurrir porque tipo_id es
--    NOT NULL + FK, pero se comprueba por si hay datos migrados a mano.
--    Un espacio válido tiene un polígono con "coordenadas" (arreglo) o las
--    claves "lat" y "lng".
-- -----------------------------------------------------------------------------
SELECT
  es.id,
  es.nombre,
  t.nombre AS tipo,
  es.coordenadas,
  CASE
    WHEN es.tipo_id IS NULL OR t.id IS NULL THEN 'sin tipo'
    WHEN es.coordenadas IS NULL OR es.coordenadas = '{}'::jsonb THEN 'sin coordenadas'
    WHEN NOT (
      jsonb_typeof(es.coordenadas -> 'coordenadas') = 'array'
      OR (es.coordenadas ? 'lat' AND es.coordenadas ? 'lng')
    ) THEN 'coordenadas con formato desconocido'
    ELSE 'ok'
  END AS diagnostico
FROM catalogo.espacios AS es
LEFT JOIN catalogo.tipos_espacio AS t ON t.id = es.tipo_id
WHERE es.activo = true
  AND (
    es.tipo_id IS NULL
    OR t.id IS NULL
    OR es.coordenadas IS NULL
    OR es.coordenadas = '{}'::jsonb
    OR NOT (
      jsonb_typeof(es.coordenadas -> 'coordenadas') = 'array'
      OR (es.coordenadas ? 'lat' AND es.coordenadas ? 'lng')
    )
  )
ORDER BY es.nombre;

-- -----------------------------------------------------------------------------
-- 7. POLÍGONOS INVÁLIDOS
--    Esperado: 0 filas. Un polígono necesita al menos 3 vértices.
-- -----------------------------------------------------------------------------
SELECT
  es.nombre,
  jsonb_array_length(es.coordenadas -> 'coordenadas') AS vertices
FROM catalogo.espacios AS es
WHERE es.activo = true
  AND jsonb_typeof(es.coordenadas -> 'coordenadas') = 'array'
  AND jsonb_array_length(es.coordenadas -> 'coordenadas') < 3
ORDER BY es.nombre;

-- -----------------------------------------------------------------------------
-- 8. NOMBRES DE ESPACIO DUPLICADOS
--    Esperado: 0 filas. Los scripts de ampliación son idempotentes por nombre;
--    un duplicado indicaría que se ejecutó datos-iniciales.sql dos veces o
--    que se insertó manualmente.
-- -----------------------------------------------------------------------------
SELECT nombre, count(*) AS repeticiones
FROM catalogo.espacios
GROUP BY nombre
HAVING count(*) > 1
ORDER BY repeticiones DESC, nombre;

-- -----------------------------------------------------------------------------
-- 9. ARISTAS DUPLICADAS
--    Esperado: 0 filas. Cada par origen-destino debe existir una sola vez.
-- -----------------------------------------------------------------------------
SELECT nodo_origen, nodo_destino, count(*) AS repeticiones
FROM navegacion.aristas
GROUP BY nodo_origen, nodo_destino
HAVING count(*) > 1
ORDER BY repeticiones DESC;

-- -----------------------------------------------------------------------------
-- 10. PRUEBA DE LA RPC: BUSCADOR
--     Esperado: 10 filas (3 aulas sembradas + 7 aulas nuevas). Cada fila debe
--     traer tipo, categoria, edificio, piso, capacidad y lat/lng no nulos.
-- -----------------------------------------------------------------------------
SELECT * FROM public.buscar_espacios('aula', NULL);

-- -----------------------------------------------------------------------------
-- 11. PRUEBA DE LA RPC: FILTRO POR CATEGORÍA
--     Esperado: 8 filas (4 biblioteca + 4 laboratorio).
-- -----------------------------------------------------------------------------
SELECT * FROM public.buscar_espacios('', ARRAY['biblioteca', 'laboratorio']);

-- -----------------------------------------------------------------------------
-- 12. PRUEBA DE LA RPC: BÚSQUEDA POR NOMBRE
--     Esperado: 1 fila ('Cafetería Central').
-- -----------------------------------------------------------------------------
SELECT * FROM public.buscar_espacios('cafetería', NULL);

-- -----------------------------------------------------------------------------
-- 13. PRUEBA DE LA RPC: DETALLE DE UN ESPACIO
--     Esperado: 1 fila con descripcion, coordenadas, lat y lng.
-- -----------------------------------------------------------------------------
SELECT * FROM public.espacio_detalle(
  (SELECT id FROM catalogo.espacios ORDER BY nombre LIMIT 1)
);

-- -----------------------------------------------------------------------------
-- 14. PRUEBA DE LA RPC: RESUMEN DEL CAMPUS
--     Esperado: {"total_edificios": 4, "total_pisos": 8, "total_espacios": 27,
--                "total_categorias": 6, "total_nodos": 6}
-- -----------------------------------------------------------------------------
SELECT public.resumen_campus();
