-- =============================================================================
-- Potro Mapa - Exponer esquemas personalizados en la API REST (PostgREST)
-- =============================================================================
-- PROBLEMA QUE RESUELVE
--   La app consulta tablas en los esquemas `catalogo` y `navegacion` usando
--   client.schema('catalogo'), pero Supabase por defecto solo expone el
--   esquema `public`. Sin esto, la app recibe:
--
--     PGRST106: Invalid schema: catalogo
--
-- INSTRUCCIONES
--   1. Abre https://app.supabase.com y entra al proyecto.
--   2. Menú lateral -> SQL Editor -> New query.
--   3. Pega TODO este archivo y pulsa Run.
--   4. Ejecuta la consulta de verificación del final.
--   5. Vuelve a la app y pulsa "Reintentar" (o reinicia la app).
--
-- NOTA: se conservan los esquemas que Supabase ya expone por defecto
-- (public, storage, graphql_public). No se expone `plataforma` porque
-- contiene datos de usuarios y no es necesaria para el avance actual.
-- =============================================================================

ALTER ROLE authenticator
  SET pgrst.db_schemas = 'public, storage, graphql_public, catalogo, navegacion';

-- Recarga la configuración y el caché de esquema de PostgREST sin reiniciar.
NOTIFY pgrst, 'reload config';
NOTIFY pgrst, 'reload schema';

-- -----------------------------------------------------------------------------
-- PERMISOS DE LECTURA
-- Las políticas RLS ya existen, pero `anon`/`authenticated` también necesitan
-- USAGE sobre el esquema y SELECT sobre las tablas. Sin esto PostgREST responde
-- 401 "permission denied for schema navegacion".
-- -----------------------------------------------------------------------------
GRANT USAGE ON SCHEMA catalogo TO anon, authenticated;
GRANT USAGE ON SCHEMA navegacion TO anon, authenticated;

GRANT SELECT ON ALL TABLES IN SCHEMA catalogo TO anon, authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA navegacion TO anon, authenticated;

-- Aplica los mismos permisos a tablas que se creen en el futuro.
ALTER DEFAULT PRIVILEGES IN SCHEMA catalogo
  GRANT SELECT ON TABLES TO anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA navegacion
  GRANT SELECT ON TABLES TO anon, authenticated;

-- -----------------------------------------------------------------------------
-- VERIFICACIÓN (debe mostrar el valor con los 5 esquemas)
-- -----------------------------------------------------------------------------
SELECT rolname,
       rolconfig
FROM pg_roles
WHERE rolname = 'authenticator';

-- -----------------------------------------------------------------------------
-- PRUEBA DIRECTA DE LECTURA (debe devolver 4 edificios)
-- -----------------------------------------------------------------------------
-- Si esta consulta falla con "permission denied", ejecuta:
--   GRANT USAGE ON SCHEMA catalogo TO anon, authenticated;
--   GRANT SELECT ON ALL TABLES IN SCHEMA catalogo TO anon, authenticated;
SELECT codigo, nombre, coordenadas
FROM catalogo.edificios
WHERE activo = true
ORDER BY nombre;
