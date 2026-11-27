-- =============================================================================
-- Potro Mapa - RPC de consulta del campus (PLAN B para PostgREST)
-- =============================================================================
-- PROBLEMA QUE RESUELVE
--   Supabase/PostgREST solo expone el esquema `public`. La app necesita leer
--   informacion de `catalogo` y `navegacion`, pero no depende de exponer esos
--   esquemas: aqui se crean funciones en `public` que consultan las tablas
--   internas con nombres totalmente calificados.
--
-- INSTRUCCIONES DE USO
--   1. Abre https://app.supabase.com y entra a tu proyecto.
--   2. Menu lateral -> SQL Editor -> New query.
--   3. Pega TODO este archivo y pulsa Run.
--   4. Verifica al final con las consultas comentadas.
--   5. En la app, invoca las funciones con client.rpc(...), por ejemplo:
--        supabase.rpc('buscar_espacios', params: {'p_termino': 'aula'})
--        supabase.rpc('espacio_detalle', params: {'p_id': id})
--        supabase.rpc('resumen_campus')
--
-- CARACTERISTICAS
--   - 100% idempotente: se puede ejecutar varias veces sin errores.
--   - No expone `plataforma` ni modifica permisos de otros esquemas.
--   - Solo lectura (LANGUAGE sql STABLE).
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Buscador de espacios
--    Devuelve una fila por espacio activo, con datos de su tipo, edificio y piso,
--    y las coordenadas del centroide si el espacio tiene poligono. Si no tiene
--    poligono, usa las claves "lat"/"lng" del jsonb de coordenadas.
--
--    Parametros:
--      p_termino    Texto a buscar en el nombre (ILIKE). Vacio/NULL = todos.
--      p_categorias Arreglo de categorias: aula, laboratorio, biblioteca,
--                   cafeteria, sanitario, oficina. NULL/vacio = todas.
-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS public.buscar_espacios(text, text[]);

CREATE OR REPLACE FUNCTION public.buscar_espacios(
  p_termino text DEFAULT '',
  p_categorias text[] DEFAULT NULL
)
RETURNS TABLE (
  id uuid,
  nombre text,
  tipo text,
  categoria text,
  edificio text,
  piso int,
  capacidad int,
  estado text,
  lat float8,
  lng float8
)
LANGUAGE sql
STABLE
AS $$
  SELECT
    es.id,
    es.nombre,
    t.nombre AS tipo,
    t.categoria,
    ed.nombre AS edificio,
    p.numero AS piso,
    es.capacidad,
    es.estado_espacio::text AS estado,
    -- Centroide del poligono: promedio de lat (indice 1) y lng (indice 0).
    -- Si no hay arreglo "coordenadas", se usa el punto lat/lng del jsonb.
    COALESCE(
      CASE
        WHEN jsonb_typeof(es.coordenadas -> 'coordenadas') = 'array'
          THEN (
            SELECT avg((elem ->> 1)::float8)
            FROM jsonb_array_elements(es.coordenadas -> 'coordenadas') AS elem
          )
        ELSE NULL
      END,
      (es.coordenadas ->> 'lat')::float8
    ) AS lat,
    COALESCE(
      CASE
        WHEN jsonb_typeof(es.coordenadas -> 'coordenadas') = 'array'
          THEN (
            SELECT avg((elem ->> 0)::float8)
            FROM jsonb_array_elements(es.coordenadas -> 'coordenadas') AS elem
          )
        ELSE NULL
      END,
      (es.coordenadas ->> 'lng')::float8
    ) AS lng
  FROM catalogo.espacios AS es
  JOIN catalogo.pisos AS p ON p.id = es.piso_id
  JOIN catalogo.edificios AS ed ON ed.id = p.edificio_id
  JOIN catalogo.tipos_espacio AS t ON t.id = es.tipo_id
  WHERE es.activo = true
    AND (
      p_termino IS NULL
      OR p_termino = ''
      OR es.nombre ILIKE '%' || p_termino || '%'
    )
    AND (
      p_categorias IS NULL
      OR cardinality(p_categorias) = 0
      OR t.categoria = ANY (p_categorias)
    )
  ORDER BY es.nombre;
$$;

COMMENT ON FUNCTION public.buscar_espacios(text, text[]) IS
  'Busca espacios activos del campus por nombre y/o categoria. Devuelve coordenadas (centroide del poligono o punto lat/lng).';

-- -----------------------------------------------------------------------------
-- 2. Detalle de un espacio
--    Devuelve una sola fila (o ninguna si el id no existe / no esta activo).
-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS public.espacio_detalle(uuid);

CREATE OR REPLACE FUNCTION public.espacio_detalle(p_id uuid)
RETURNS TABLE (
  id uuid,
  nombre text,
  tipo text,
  categoria text,
  edificio text,
  piso int,
  descripcion text,
  capacidad int,
  estado text,
  coordenadas jsonb,
  lat float8,
  lng float8
)
LANGUAGE sql
STABLE
AS $$
  SELECT
    es.id,
    es.nombre,
    t.nombre AS tipo,
    t.categoria,
    ed.nombre AS edificio,
    p.numero AS piso,
    es.descripcion,
    es.capacidad,
    es.estado_espacio::text AS estado,
    es.coordenadas,
    COALESCE(
      CASE
        WHEN jsonb_typeof(es.coordenadas -> 'coordenadas') = 'array'
          THEN (
            SELECT avg((elem ->> 1)::float8)
            FROM jsonb_array_elements(es.coordenadas -> 'coordenadas') AS elem
          )
        ELSE NULL
      END,
      (es.coordenadas ->> 'lat')::float8
    ) AS lat,
    COALESCE(
      CASE
        WHEN jsonb_typeof(es.coordenadas -> 'coordenadas') = 'array'
          THEN (
            SELECT avg((elem ->> 0)::float8)
            FROM jsonb_array_elements(es.coordenadas -> 'coordenadas') AS elem
          )
        ELSE NULL
      END,
      (es.coordenadas ->> 'lng')::float8
    ) AS lng
  FROM catalogo.espacios AS es
  JOIN catalogo.pisos AS p ON p.id = es.piso_id
  JOIN catalogo.edificios AS ed ON ed.id = p.edificio_id
  JOIN catalogo.tipos_espacio AS t ON t.id = es.tipo_id
  WHERE es.id = p_id
    AND es.activo = true;
$$;

COMMENT ON FUNCTION public.espacio_detalle(uuid) IS
  'Devuelve el detalle de un espacio activo por su id, incluyendo coordenadas y centroide.';

-- -----------------------------------------------------------------------------
-- 3. Resumen general del campus
--    Un unico jsonb con los totales que usa la pantalla de inicio.
--    Se cuentan solo registros activos de catalogo y todos los nodos.
-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS public.resumen_campus();

CREATE OR REPLACE FUNCTION public.resumen_campus()
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
  SELECT jsonb_build_object(
    'total_edificios', (
      SELECT count(*) FROM catalogo.edificios AS ed WHERE ed.activo = true
    ),
    'total_pisos', (
      SELECT count(*)
      FROM catalogo.pisos AS p
      JOIN catalogo.edificios AS ed ON ed.id = p.edificio_id
      WHERE p.activo = true
        AND ed.activo = true
    ),
    'total_espacios', (
      SELECT count(*) FROM catalogo.espacios AS es WHERE es.activo = true
    ),
    'total_categorias', (
      SELECT count(DISTINCT t.categoria)
      FROM catalogo.tipos_espacio AS t
      WHERE t.estado_catalogo = 'activo'::catalogo.estado_catalogo
    ),
    'total_nodos', (
      SELECT count(*) FROM navegacion.nodos AS n
    )
  );
$$;

COMMENT ON FUNCTION public.resumen_campus() IS
  'Totales del campus en un jsonb: edificios, pisos, espacios, categorias y nodos.';

-- -----------------------------------------------------------------------------
-- 4. Permisos
--    El esquema public ya suele tener USAGE para anon/authenticated, pero se
--    declara de forma explicita. Solo se conceden las tres funciones RPC;
--    `plataforma` no se toca.
-- -----------------------------------------------------------------------------
GRANT USAGE ON SCHEMA public TO anon, authenticated;

GRANT EXECUTE ON FUNCTION public.buscar_espacios(text, text[]) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.espacio_detalle(uuid) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.resumen_campus() TO anon, authenticated;

-- =============================================================================
-- PRUEBAS (descomenta y ejecuta por separado si quieres validar)
-- =============================================================================

-- Debe devolver las aulas cuyo nombre contiene "aula" (incluye las sembradas
-- como 'Aula Docencia 1 - P1', etc.).
-- SELECT * FROM public.buscar_espacios('aula', NULL);

-- Debe devolver bibliotecas y laboratorios, sin importar el nombre.
-- SELECT * FROM public.buscar_espacios('', ARRAY['biblioteca', 'laboratorio']);

-- Debe devolver una fila con descripcion, coordenadas, lat y lng.
-- SELECT * FROM public.espacio_detalle(
--   (SELECT id FROM catalogo.espacios ORDER BY nombre LIMIT 1)
-- );

-- Debe devolver un jsonb con total_edificios, total_pisos, total_espacios,
-- total_categorias y total_nodos.
-- SELECT public.resumen_campus();
