-- =============================================================================
-- Potro Mapa - Grafo peatonal del perímetro (CAMPUS)
-- =============================================================================
-- OBJETIVO
--   Conectar los 6 nodos A-F del perímetro del campus con aristas en ambos
--   sentidos cuando la distancia entre ellos sea menor a 700 m.
--
-- INSTRUCCIONES DE USO
--   1. Ejecuta antes `docs/datos-iniciales.sql` (crea los 6 nodos).
--   2. Supabase -> SQL Editor -> New query.
--   3. Pega TODO este archivo y pulsa Run.
--   4. Revisa las consultas de verificación del final.
--
-- CÁLCULOS
--   - Los nodos guardan x = longitud (lng) e y = latitud (lat).
--   - Distancia Haversine en metros, radio terrestre 6 371 000 m.
--   - Velocidad peatonal 1.4 m/s; tiempo_camino en segundos, mínimo 1.
--   - Idempotente: WHERE NOT EXISTS evita duplicar el par origen-destino.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Insertar aristas dirigidas entre pares de nodos del CAMPUS
-- -----------------------------------------------------------------------------
WITH pares AS (
  SELECT
    n1.id AS nodo_origen,
    n2.id AS nodo_destino,
    -- Haversine (x = lng, y = lat)
    6371000 * 2 * asin(
      sqrt(
        power(sin(radians((n2.y - n1.y) / 2)), 2)
        + cos(radians(n1.y)) * cos(radians(n2.y))
          * power(sin(radians((n2.x - n1.x) / 2)), 2)
      )
    ) AS distancia_m,
    (n1.accesible AND n2.accesible) AS accesible
  FROM navegacion.nodos AS n1
  JOIN navegacion.nodos AS n2 ON n2.id <> n1.id
  JOIN catalogo.edificios AS e1 ON e1.id = n1.edificio_id
  JOIN catalogo.edificios AS e2 ON e2.id = n2.edificio_id
  WHERE e1.codigo = 'CAMPUS'
    AND e2.codigo = 'CAMPUS'
)
INSERT INTO navegacion.aristas (
  nodo_origen,
  nodo_destino,
  distancia_m,
  tiempo_camino,
  accesible,
  escaleras
)
SELECT
  pares.nodo_origen,
  pares.nodo_destino,
  round(pares.distancia_m::numeric, 2)::float8 AS distancia_m,
  GREATEST(
    1,
    round((pares.distancia_m::numeric / 1.4))::int
  ) AS tiempo_camino,
  pares.accesible,
  false AS escaleras
FROM pares
WHERE pares.distancia_m < 700
  AND NOT EXISTS (
    SELECT 1
    FROM navegacion.aristas AS a
    WHERE a.nodo_origen = pares.nodo_origen
      AND a.nodo_destino = pares.nodo_destino
  );

-- =============================================================================
-- VERIFICACIÓN
-- =============================================================================

-- 1. Nodos del perímetro: deben ser 6 (vértices A-F).
SELECT count(*) AS total_nodos_campus
FROM navegacion.nodos AS n
JOIN catalogo.edificios AS e ON e.id = n.edificio_id
WHERE e.codigo = 'CAMPUS';

-- 2. Aristas del perímetro: máximo 30 (6 nodos x 5 destinos). Las diagonales
--    que superan 700 m no se insertan, por lo que el resultado puede ser menor.
SELECT count(*) AS total_aristas_campus
FROM navegacion.aristas AS a
JOIN navegacion.nodos AS n ON n.id = a.nodo_origen
JOIN catalogo.edificios AS e ON e.id = n.edificio_id
WHERE e.codigo = 'CAMPUS';

-- 3. Pares no dirigidos distintos (cada par debe aparecer 2 veces: ida y vuelta).
SELECT count(*) AS pares_no_dirigidos
FROM (
  SELECT DISTINCT
    LEAST(a.nodo_origen, a.nodo_destino) AS nodo_a,
    GREATEST(a.nodo_origen, a.nodo_destino) AS nodo_b
  FROM navegacion.aristas AS a
  JOIN navegacion.nodos AS n ON n.id = a.nodo_origen
  JOIN catalogo.edificios AS e ON e.id = n.edificio_id
  WHERE e.codigo = 'CAMPUS'
) AS pares;

-- 4. Rango de distancias y tiempos (distancias esperadas: < 700 m).
SELECT
  round(min(distancia_m)::numeric, 2) AS distancia_min_m,
  round(max(distancia_m)::numeric, 2) AS distancia_max_m,
  min(tiempo_camino) AS tiempo_min_s,
  max(tiempo_camino) AS tiempo_max_s
FROM navegacion.aristas AS a
JOIN navegacion.nodos AS n ON n.id = a.nodo_origen
JOIN catalogo.edificios AS e ON e.id = n.edificio_id
WHERE e.codigo = 'CAMPUS';

-- 5. Grado de cada nodo (todas las filas deben tener grado > 0).
SELECT
  n.id,
  n.x AS lng,
  n.y AS lat,
  count(a.id) AS aristas_salientes
FROM navegacion.nodos AS n
JOIN catalogo.edificios AS e ON e.id = n.edificio_id
LEFT JOIN navegacion.aristas AS a ON a.nodo_origen = n.id
WHERE e.codigo = 'CAMPUS'
GROUP BY n.id, n.x, n.y
ORDER BY n.id;
