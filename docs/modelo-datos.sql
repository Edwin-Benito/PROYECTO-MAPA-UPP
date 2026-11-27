-- =============================================================================
-- Esquema inicial de base de datos - "Potro Mapa" (Mapa Interactivo UPP)
-- Avance 40%: Mapa, Búsqueda y Ficha de espacio (MVP inicial)
-- Motor: PostgreSQL / Supabase
--
-- Alcance del MVP (40%):
--   * Esquema catalogo: inventario del campus (lectura pública)
--   * Esquema navegacion: grafo para cálculo de rutas (lectura pública)
--   * Esquema plataforma: mínimo para auth futuro (perfiles de usuario)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Extensiones requeridas
-- -----------------------------------------------------------------------------
-- pgcrypto: gen_random_uuid() para claves primarias UUID
-- pg_trgm : búsqueda difusora/trigrama sobre nombres (gin_trgm_ops)
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- -----------------------------------------------------------------------------
-- 1. ESQUEMAS
-- -----------------------------------------------------------------------------
CREATE SCHEMA IF NOT EXISTS catalogo;
CREATE SCHEMA IF NOT EXISTS navegacion;
CREATE SCHEMA IF NOT EXISTS plataforma;

-- -----------------------------------------------------------------------------
-- 2. TIPOS ENUMERADOS (ENUM)
-- -----------------------------------------------------------------------------

-- Estado de un edificio del campus
CREATE TYPE catalogo.estado_edificio AS ENUM (
  'operativo',
  'en_obra',
  'cerrado',
  'en_renovacion',
  'demolido'
);

-- Estado de un piso
CREATE TYPE catalogo.estado_piso AS ENUM (
  'operativo',
  'cerrado',
  'en_renovacion',
  'inaccesible'
);

-- Estado de un espacio (aula, laboratorio, oficina, etc.)
CREATE TYPE catalogo.estado_espacio AS ENUM (
  'disponible',
  'ocupado',
  'mantenimiento',
  'cerrado',
  'reservado'
);

-- Estado de publicación de un tipo de espacio en el catálogo
CREATE TYPE catalogo.estado_catalogo AS ENUM (
  'activo',
  'inactivo',
  'archivado',
  'borrador'
);

-- Tipo de nodo en el grafo de navegación
CREATE TYPE navegacion.tipo_nodo AS ENUM (
  'paso',
  'acceso',
  'interseccion'
);

-- Rol de aplicación del usuario (auth futuro)
CREATE TYPE plataforma.rol_app AS ENUM (
  'anon',
  'authenticated',
  'admin',
  'ti',
  'transparencia'
);

-- -----------------------------------------------------------------------------
-- 3. ESQUEMA catalogo (inventario del campus - lectura pública)
-- -----------------------------------------------------------------------------

-- Edificios del campus
CREATE TABLE catalogo.edificios (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  nombre text NOT NULL,
  codigo text NOT NULL,
  coordenadas jsonb NOT NULL DEFAULT '{}'::jsonb,
  activo boolean NOT NULL DEFAULT true,
  estado_edificio catalogo.estado_edificio NOT NULL DEFAULT 'operativo',
  creado_en timestamptz NOT NULL DEFAULT now(),
  actualizado_en timestamptz NOT NULL DEFAULT now()
);

-- Pisos de cada edificio
CREATE TABLE catalogo.pisos (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  edificio_id uuid NOT NULL REFERENCES catalogo.edificios(id) ON DELETE CASCADE,
  numero int NOT NULL,
  nombre text NOT NULL,
  activo boolean NOT NULL DEFAULT true,
  estado_piso catalogo.estado_piso NOT NULL DEFAULT 'operativo'
);

-- Tipos de espacio (referenciados por espacios)
CREATE TABLE catalogo.tipos_espacio (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  nombre text NOT NULL,
  categoria text NOT NULL
    CHECK (categoria IN ('biblioteca','cafeteria','sanitario','laboratorio','aula','oficina')),
  icono text,
  estado_catalogo catalogo.estado_catalogo NOT NULL DEFAULT 'activo'
);

-- Espacios físicos (aulas, laboratorios, baños, oficinas, cafeterías, etc.)
CREATE TABLE catalogo.espacios (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  piso_id uuid NOT NULL REFERENCES catalogo.pisos(id) ON DELETE CASCADE,
  tipo_id uuid NOT NULL REFERENCES catalogo.tipos_espacio(id) ON DELETE RESTRICT,
  nombre text NOT NULL,
  descripcion text,
  capacidad int,
  activo boolean NOT NULL DEFAULT true,
  estado_espacio catalogo.estado_espacio NOT NULL DEFAULT 'disponible',
  coordenadas jsonb NOT NULL DEFAULT '{}'::jsonb,
  actualizado_en timestamptz NOT NULL DEFAULT now()
);

-- Planos de cada piso (imagen/CAD del nivel)
CREATE TABLE catalogo.planos (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  piso_id uuid NOT NULL REFERENCES catalogo.pisos(id) ON DELETE CASCADE,
  version int NOT NULL DEFAULT 1,
  url text NOT NULL,
  formato text NOT NULL,
  sha256 text,
  publicado_en timestamptz NOT NULL DEFAULT now()
);

-- -----------------------------------------------------------------------------
-- 4. ESQUEMA navegacion (grafo para rutas - lectura pública)
-- -----------------------------------------------------------------------------

-- Nodos del grafo (pasos, accesos e intersecciones dentro de un piso)
CREATE TABLE navegacion.nodos (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  edificio_id uuid NOT NULL REFERENCES catalogo.edificios(id) ON DELETE CASCADE,
  piso_id uuid NOT NULL REFERENCES catalogo.pisos(id) ON DELETE CASCADE,
  x float8 NOT NULL,
  y float8 NOT NULL,
  tipo_nodo navegacion.tipo_nodo NOT NULL DEFAULT 'paso',
  accesible boolean NOT NULL DEFAULT true
);

-- Aristas del grafo (conexiones entre nodos con distancia y tiempo)
CREATE TABLE navegacion.aristas (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  nodo_origen uuid NOT NULL REFERENCES navegacion.nodos(id) ON DELETE CASCADE,
  nodo_destino uuid NOT NULL REFERENCES navegacion.nodos(id) ON DELETE CASCADE,
  distancia_m float8 NOT NULL,
  tiempo_camino int NOT NULL,
  accesible boolean NOT NULL DEFAULT true,
  escaleras boolean NOT NULL DEFAULT false,
  CONSTRAINT aristas_nodos_diferentes CHECK (nodo_origen <> nodo_destino)
);

-- -----------------------------------------------------------------------------
-- 5. ESQUEMA plataforma (mínimo para auth futuro)
-- -----------------------------------------------------------------------------

-- Perfiles de aplicación vinculados a Supabase Auth (auth.users)
CREATE TABLE plataforma.perfiles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  auth_user_id uuid NOT NULL UNIQUE,
  rol_app plataforma.rol_app NOT NULL DEFAULT 'authenticated',
  nombre text,
  correo text,
  creado_en timestamptz NOT NULL DEFAULT now(),
  actualizado_en timestamptz NOT NULL DEFAULT now()
);

-- -----------------------------------------------------------------------------
-- 6. RESTRICCIONES UNICAS ADICIONALES
-- -----------------------------------------------------------------------------

-- Un piso no puede repetir su número dentro del mismo edificio
ALTER TABLE catalogo.pisos
  ADD CONSTRAINT pisos_edificio_id_numero_key UNIQUE (edificio_id, numero);

-- El nombre del tipo de espacio debe ser único
ALTER TABLE catalogo.tipos_espacio
  ADD CONSTRAINT tipos_espacio_nombre_key UNIQUE (nombre);

-- La versión de un plano debe ser única por piso
ALTER TABLE catalogo.planos
  ADD CONSTRAINT planos_piso_id_version_key UNIQUE (piso_id, version);

-- -----------------------------------------------------------------------------
-- 7. ÍNDICES PARA BÚSQUEDAS
-- -----------------------------------------------------------------------------

-- Búsqueda difusora (trigrama) sobre nombres -> uso en buscador del MVP
CREATE INDEX idx_edificios_nombre_trgm
  ON catalogo.edificios USING gin (nombre gin_trgm_ops);

CREATE INDEX idx_pisos_nombre_trgm
  ON catalogo.pisos USING gin (nombre gin_trgm_ops);

CREATE INDEX idx_espacios_nombre_trgm
  ON catalogo.espacios USING gin (nombre gin_trgm_ops);

CREATE INDEX idx_tipos_espacio_nombre_trgm
  ON catalogo.tipos_espacio USING gin (nombre gin_trgm_ops);

-- Claves foráneas y filtros frecuentes en consultas del mapa y la ficha
CREATE INDEX idx_pisos_edificio_id
  ON catalogo.pisos (edificio_id);

CREATE INDEX idx_pisos_activo
  ON catalogo.pisos (activo);

CREATE INDEX idx_espacios_piso_id
  ON catalogo.espacios (piso_id);

CREATE INDEX idx_espacios_tipo_id
  ON catalogo.espacios (tipo_id);

CREATE INDEX idx_espacios_activo
  ON catalogo.espacios (activo);

CREATE INDEX idx_espacios_estado_espacio
  ON catalogo.espacios (estado_espacio);

CREATE INDEX idx_planos_piso_id
  ON catalogo.planos (piso_id);

CREATE INDEX idx_tipos_espacio_estado_catalogo
  ON catalogo.tipos_espacio (estado_catalogo);

-- Grafo de navegación: rutas por edificio/piso y accesibilidad
CREATE INDEX idx_nodos_edificio_piso
  ON navegacion.nodos (edificio_id, piso_id);

CREATE INDEX idx_nodos_piso_id
  ON navegacion.nodos (piso_id);

CREATE INDEX idx_nodos_accesible
  ON navegacion.nodos (accesible);

CREATE INDEX idx_aristas_nodo_origen
  ON navegacion.aristas (nodo_origen);

CREATE INDEX idx_aristas_nodo_destino
  ON navegacion.aristas (nodo_destino);

CREATE INDEX idx_aristas_accesible
  ON navegacion.aristas (accesible);

-- Perfil: lookup rápido por usuario de auth
CREATE INDEX idx_perfiles_auth_user_id
  ON plataforma.perfiles (auth_user_id);

-- -----------------------------------------------------------------------------
-- 8. TRIGGERS PARA actualizado_en (auto-actualizado en cada UPDATE)
-- -----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION plataforma.actualizar_actualizado_en()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.actualizado_en = now();
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_edificios_actualizado_en
  BEFORE UPDATE ON catalogo.edificios
  FOR EACH ROW EXECUTE FUNCTION plataforma.actualizar_actualizado_en();

CREATE TRIGGER trg_espacios_actualizado_en
  BEFORE UPDATE ON catalogo.espacios
  FOR EACH ROW EXECUTE FUNCTION plataforma.actualizar_actualizado_en();

CREATE TRIGGER trg_perfiles_actualizado_en
  BEFORE UPDATE ON plataforma.perfiles
  FOR EACH ROW EXECUTE FUNCTION plataforma.actualizar_actualizado_en();

-- -----------------------------------------------------------------------------
-- 9. FUNCION DE AYUDA PARA RLS (admin / ti)
-- -----------------------------------------------------------------------------
-- Devuelve true si el usuario autenticado tiene rol admin o ti.
-- SECURITY DEFINER para evitar recursividad infinita al consultar
-- plataforma.perfiles desde políticas de RLS sobre la misma tabla.
CREATE OR REPLACE FUNCTION plataforma.es_admin_o_ti()
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1
    FROM plataforma.perfiles
    WHERE auth_user_id = auth.uid()
      AND rol_app IN ('admin', 'ti')
  );
END;
$$;

-- -----------------------------------------------------------------------------
-- 10. ROW LEVEL SECURITY (RLS)
-- -----------------------------------------------------------------------------
-- Lectura pública para catalogo y navegacion.
-- Escritura restringida a roles admin y ti.
-- plataforma.perfiles: lectura propia; admin/ti gestionan todos los perfiles.

-- Habilitar RLS
ALTER TABLE catalogo.edificios ENABLE ROW LEVEL SECURITY;
ALTER TABLE catalogo.pisos ENABLE ROW LEVEL SECURITY;
ALTER TABLE catalogo.espacios ENABLE ROW LEVEL SECURITY;
ALTER TABLE catalogo.tipos_espacio ENABLE ROW LEVEL SECURITY;
ALTER TABLE catalogo.planos ENABLE ROW LEVEL SECURITY;

ALTER TABLE navegacion.nodos ENABLE ROW LEVEL SECURITY;
ALTER TABLE navegacion.aristas ENABLE ROW LEVEL SECURITY;

ALTER TABLE plataforma.perfiles ENABLE ROW LEVEL SECURITY;

-- ---- Políticas de lectura pública (anon + authenticated) ----
-- Catálogo público: solo elementos activos aparecen en el mapa público
CREATE POLICY "edificios: lectura pública (solo activos)"
  ON catalogo.edificios
  FOR SELECT TO anon, authenticated
  USING (activo = true);

CREATE POLICY "pisos: lectura pública (solo activos)"
  ON catalogo.pisos
  FOR SELECT TO anon, authenticated
  USING (activo = true);

CREATE POLICY "espacios: lectura pública (solo activos)"
  ON catalogo.espacios
  FOR SELECT TO anon, authenticated
  USING (activo = true);

CREATE POLICY "tipos_espacio: lectura pública (solo activos en catálogo)"
  ON catalogo.tipos_espacio
  FOR SELECT TO anon, authenticated
  USING (estado_catalogo = 'activo');

CREATE POLICY "planos: lectura pública"
  ON catalogo.planos
  FOR SELECT TO anon, authenticated
  USING (true);

-- Navegación pública: necesaria para calcular rutas (anon puede leerla)
CREATE POLICY "nodos: lectura pública"
  ON navegacion.nodos
  FOR SELECT TO anon, authenticated
  USING (true);

CREATE POLICY "aristas: lectura pública"
  ON navegacion.aristas
  FOR SELECT TO anon, authenticated
  USING (true);

-- ---- Políticas de escritura para admin / ti ----
CREATE POLICY "edificios: escritura admin/ti"
  ON catalogo.edificios
  FOR ALL TO authenticated
  USING (plataforma.es_admin_o_ti())
  WITH CHECK (plataforma.es_admin_o_ti());

CREATE POLICY "pisos: escritura admin/ti"
  ON catalogo.pisos
  FOR ALL TO authenticated
  USING (plataforma.es_admin_o_ti())
  WITH CHECK (plataforma.es_admin_o_ti());

CREATE POLICY "espacios: escritura admin/ti"
  ON catalogo.espacios
  FOR ALL TO authenticated
  USING (plataforma.es_admin_o_ti())
  WITH CHECK (plataforma.es_admin_o_ti());

CREATE POLICY "tipos_espacio: escritura admin/ti"
  ON catalogo.tipos_espacio
  FOR ALL TO authenticated
  USING (plataforma.es_admin_o_ti())
  WITH CHECK (plataforma.es_admin_o_ti());

CREATE POLICY "planos: escritura admin/ti"
  ON catalogo.planos
  FOR ALL TO authenticated
  USING (plataforma.es_admin_o_ti())
  WITH CHECK (plataforma.es_admin_o_ti());

CREATE POLICY "nodos: escritura admin/ti"
  ON navegacion.nodos
  FOR ALL TO authenticated
  USING (plataforma.es_admin_o_ti())
  WITH CHECK (plataforma.es_admin_o_ti());

CREATE POLICY "aristas: escritura admin/ti"
  ON navegacion.aristas
  FOR ALL TO authenticated
  USING (plataforma.es_admin_o_ti())
  WITH CHECK (plataforma.es_admin_o_ti());

-- ---- Políticas para plataforma.perfiles ----
CREATE POLICY "perfiles: lectura propio"
  ON plataforma.perfiles
  FOR SELECT TO authenticated
  USING (auth_user_id = auth.uid());

CREATE POLICY "perfiles: lectura admin/ti"
  ON plataforma.perfiles
  FOR SELECT TO authenticated
  USING (plataforma.es_admin_o_ti());

CREATE POLICY "perfiles: insert propio (registro de usuario)"
  ON plataforma.perfiles
  FOR INSERT TO authenticated
  WITH CHECK (auth_user_id = auth.uid());

CREATE POLICY "perfiles: update propio o admin/ti"
  ON plataforma.perfiles
  FOR UPDATE TO authenticated
  USING (auth_user_id = auth.uid() OR plataforma.es_admin_o_ti())
  WITH CHECK (auth_user_id = auth.uid() OR plataforma.es_admin_o_ti());

CREATE POLICY "perfiles: delete admin/ti"
  ON plataforma.perfiles
  FOR DELETE TO authenticated
  USING (plataforma.es_admin_o_ti());

-- ---- Permisos SQL para lectura pública del catálogo desde PostgREST ----
GRANT USAGE ON SCHEMA catalogo TO anon, authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA catalogo TO anon, authenticated;
GRANT USAGE ON SCHEMA navegacion TO anon, authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA navegacion TO anon, authenticated;

-- -----------------------------------------------------------------------------
-- 11. COMENTARIOS EN SQL (documentación de cada tabla)
-- -----------------------------------------------------------------------------

COMMENT ON TABLE catalogo.edificios IS 'Inventario de edificios del campus (lectura pública para el mapa).';
COMMENT ON COLUMN catalogo.edificios.id IS 'Identificador único del edificio (UUID).';
COMMENT ON COLUMN catalogo.edificios.nombre IS 'Nombre legible del edificio (búsqueda trigrama).';
COMMENT ON COLUMN catalogo.edificios.codigo IS 'Código institucional del edificio.';
COMMENT ON COLUMN catalogo.edificios.coordenadas IS 'Coordenadas geográficas del edificio (GeoJSON simplificado, JSONB).';
COMMENT ON COLUMN catalogo.edificios.activo IS 'Indica si el edificio está activo y visible públicamente.';
COMMENT ON COLUMN catalogo.edificios.estado_edificio IS 'Estado constructivo/operativo del edificio.';
COMMENT ON COLUMN catalogo.edificios.creado_en IS 'Fecha de creación del registro.';
COMMENT ON COLUMN catalogo.edificios.actualizado_en IS 'Fecha de última actualización (trigger automático).';

COMMENT ON TABLE catalogo.pisos IS 'Pisos o niveles de cada edificio.';
COMMENT ON COLUMN catalogo.pisos.edificio_id IS 'FK al edificio al que pertenece el piso.';
COMMENT ON COLUMN catalogo.pisos.numero IS 'Número del piso (único por edificio).';
COMMENT ON COLUMN catalogo.pisos.nombre IS 'Nombre del piso (ej. "Planta baja", "Segundo nivel").';
COMMENT ON COLUMN catalogo.pisos.activo IS 'Indica si el piso está operativo.';
COMMENT ON COLUMN catalogo.pisos.estado_piso IS 'Estado del piso.';

COMMENT ON TABLE catalogo.tipos_espacio IS 'Catálogo de tipos de espacio (aula, laboratorio, sanitario, etc.).';
COMMENT ON COLUMN catalogo.tipos_espacio.nombre IS 'Nombre del tipo de espacio.';
COMMENT ON COLUMN catalogo.tipos_espacio.categoria IS 'Categoría estandarizada: biblioteca, cafeteria, sanitario, laboratorio, aula u oficina.';
COMMENT ON COLUMN catalogo.tipos_espacio.icono IS 'Icono para mostrar en el mapa y ficha.';
COMMENT ON COLUMN catalogo.tipos_espacio.estado_catalogo IS 'Estado de publicación en el catálogo público.';

COMMENT ON TABLE catalogo.espacios IS 'Espacios físicos localizados en un piso (aulas, baños, oficinas...).';
COMMENT ON COLUMN catalogo.espacios.piso_id IS 'FK al piso donde se ubica el espacio.';
COMMENT ON COLUMN catalogo.espacios.tipo_id IS 'FK al tipo de espacio.';
COMMENT ON COLUMN catalogo.espacios.nombre IS 'Nombre del espacio (búsqueda trigrama).';
COMMENT ON COLUMN catalogo.espacios.descripcion IS 'Descripción detallada del espacio.';
COMMENT ON COLUMN catalogo.espacios.capacidad IS 'Capacidad máxima de personas.';
COMMENT ON COLUMN catalogo.espacios.activo IS 'Indica si el espacio está activo y visible públicamente.';
COMMENT ON COLUMN catalogo.espacios.estado_espacio IS 'Estado del espacio (disponible, ocupado, mantenimiento...).';
COMMENT ON COLUMN catalogo.espacios.coordenadas IS 'Coordenadas del espacio dentro del plano del piso (JSONB).';
COMMENT ON COLUMN catalogo.espacios.actualizado_en IS 'Fecha de última actualización (trigger automático).';

COMMENT ON TABLE catalogo.planos IS 'Planos de planta de cada piso (imagen/CAD).';
COMMENT ON COLUMN catalogo.planos.piso_id IS 'FK al piso al que pertenece el plano.';
COMMENT ON COLUMN catalogo.planos.version IS 'Versión del plano.';
COMMENT ON COLUMN catalogo.planos.url IS 'URL del archivo del plano en Storage.';
COMMENT ON COLUMN catalogo.planos.formato IS 'Formato del archivo (png, jpg, pdf, dwg...).';
COMMENT ON COLUMN catalogo.planos.sha256 IS 'Huella SHA-256 para control de versiones del archivo.';
COMMENT ON COLUMN catalogo.planos.publicado_en IS 'Fecha en que se publicó esta versión.';

COMMENT ON TABLE navegacion.nodos IS 'Nodos del grafo de navegación (pasos, accesos e intersecciones).';
COMMENT ON COLUMN navegacion.nodos.edificio_id IS 'FK al edificio donde está el nodo.';
COMMENT ON COLUMN navegacion.nodos.piso_id IS 'FK al piso donde está el nodo.';
COMMENT ON COLUMN navegacion.nodos.x IS 'Coordenada X en el plano del piso.';
COMMENT ON COLUMN navegacion.nodos.y IS 'Coordenada Y en el plano del piso.';
COMMENT ON COLUMN navegacion.nodos.tipo_nodo IS 'Tipo de nodo: paso, acceso o interseccion.';
COMMENT ON COLUMN navegacion.nodos.accesible IS 'Indica si el nodo es accesible (movilidad reducida).';

COMMENT ON TABLE navegacion.aristas IS 'Aristas del grafo de navegación (conexiones entre nodos).';
COMMENT ON COLUMN navegacion.aristas.nodo_origen IS 'FK al nodo de origen.';
COMMENT ON COLUMN navegacion.aristas.nodo_destino IS 'FK al nodo de destino.';
COMMENT ON COLUMN navegacion.aristas.distancia_m IS 'Distancia entre nodos en metros.';
COMMENT ON COLUMN navegacion.aristas.tiempo_camino IS 'Tiempo estimado de recorrido en segundos.';
COMMENT ON COLUMN navegacion.aristas.accesible IS 'Indica si la arista es accesible.';
COMMENT ON COLUMN navegacion.aristas.escaleras IS 'Indica si la arista incluye escaleras.';

COMMENT ON TABLE plataforma.perfiles IS 'Perfiles de aplicación vinculados a Supabase Auth (mínimo para auth futuro).';
COMMENT ON COLUMN plataforma.perfiles.auth_user_id IS 'ID del usuario en auth.users (Supabase Auth).';
COMMENT ON COLUMN plataforma.perfiles.rol_app IS 'Rol en la app: anon, authenticated, admin, ti, transparencia.';
COMMENT ON COLUMN plataforma.perfiles.nombre IS 'Nombre completo del usuario.';
COMMENT ON COLUMN plataforma.perfiles.correo IS 'Correo electrónico del usuario.';
COMMENT ON COLUMN plataforma.perfiles.creado_en IS 'Fecha de creación del perfil.';
COMMENT ON COLUMN plataforma.perfiles.actualizado_en IS 'Fecha de última actualización (trigger automático).';

-- -----------------------------------------------------------------------------
-- 12. INSTRUCCIONES PARA APLICAR EL ESQUEMA EN SUPABASE
-- -----------------------------------------------------------------------------
-- 1. Inicie sesión en https://app.supabase.com y seleccione el proyecto del UPP.
-- 2. Abra el menú lateral y vaya a SQL Editor.
-- 3. Cree una nueva consulta (New query) y pegue el contenido completo de este
--    archivo (docs/modelo-datos.sql).
-- 4. Ejecute la consulta pulsando "Run". Verifique que finalice sin errores.
-- 5. Opcional: en Schema > Tables podrá inspeccionar las tablas creadas en los
--    esquemas catalogo, navegacion y plataforma.
-- 6. Para habilitar el acceso desde la app Flutter, asegúrese de que la clave
--    anon (public) esté configurada en el cliente de Supabase y agregue el
--    esquema catalogo en Settings > API > Exposed schemas. Los permisos SQL y
--    las políticas RLS permiten la lectura pública del catálogo.
--
-- Nota: la escritura (INSERT/UPDATE/DELETE) sobre catálogo y navegación está
-- restringida a usuarios autenticados con rol_app 'admin' o 'ti' en la tabla
-- plataforma.perfiles. Ese rol debe asignarse manualmente en la base de datos
-- (o mediante un trigger de Auth en el futuro).

-- -----------------------------------------------------------------------------
-- 13. TABLAS LEÍDAS DESDE FLUTTER (MVP - avance 40%)
-- -----------------------------------------------------------------------------
-- La aplicación Flutter consume las siguientes tablas (lectura pública, rol anon):
--
--   catalogo.edificios      -> lista de edificios y su ubicación en el mapa
--   catalogo.pisos          -> niveles de cada edificio seleccionado
--   catalogo.espacios       -> espacios de un piso para la ficha de espacio
--   catalogo.tipos_espacio  -> tipos/categorías e iconos de los espacios
--   navegacion.nodos        -> nodos del grafo para calcular rutas
--   navegacion.aristas      -> conexiones entre nodos para calcular rutas
--
-- Para consultarlas con PostgREST, agregue catalogo y navegacion en
-- Settings > API > Exposed schemas del proyecto Supabase. La app selecciona
-- cada esquema con client.schema(...), usa la clave anon y los permisos SQL
-- junto con RLS habilitan únicamente la lectura pública permitida.
