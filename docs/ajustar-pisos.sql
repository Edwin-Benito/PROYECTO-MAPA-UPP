-- =============================================================================
-- Potro Mapa - Ajuste de pisos a la estructura REAL del campus
-- =============================================================================
-- Este script corrige la base que ya tenía 3 pisos genéricos por edificio.
-- Estructura objetivo:
--   DOC-1  (Edificio de Docencia 1) -> 2 niveles
--           1  Planta Baja
--           2  Planta Alta
--   BIB-01 (Biblioteca)            -> 2 niveles
--           1  Planta Baja
--           2  Planta Alta
--   DOC-2  (Edificio de Docencia 2) -> 3 niveles
--          -1  Sótano
--           1  Planta Intermedia
--           2  Segundo Piso
--   CAMPUS (Perímetro)             -> 1 nivel contenedor
--           1  Planta Baja
--
-- ES IDEMPOTENTE: puedes ejecutarlo varias veces sin duplicar ni romper datos.
--
-- INSTRUCCIONES
--   1. Supabase -> SQL Editor -> New query.
--   2. Pega todo este archivo y pulsa Run.
--   3. Revisa la consulta de verificación del final (debe listar 8 filas).
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. DOC-2: renumerar los 3 pisos existentes a Sótano / Planta Intermedia /
--    Segundo Piso. Solo se ejecuta si todavía existe el piso número 3, para
--    que el script sea idempotente. Se usan los ids originales para evitar
--    colisiones al renumerar.
-- -----------------------------------------------------------------------------
DO $$
DECLARE
  v_edificio uuid;
  v_piso_1   uuid;
  v_piso_2   uuid;
  v_piso_3   uuid;
BEGIN
  SELECT id INTO v_edificio
  FROM catalogo.edificios
  WHERE codigo = 'DOC-2';

  IF v_edificio IS NULL THEN
    RAISE NOTICE 'No existe el edificio DOC-2; se omite la renumeración.';
    RETURN;
  END IF;

  IF EXISTS (
    SELECT 1 FROM catalogo.pisos
    WHERE edificio_id = v_edificio AND numero = 3
  ) THEN
    SELECT id INTO v_piso_1 FROM catalogo.pisos
      WHERE edificio_id = v_edificio AND numero = 1;
    SELECT id INTO v_piso_2 FROM catalogo.pisos
      WHERE edificio_id = v_edificio AND numero = 2;
    SELECT id INTO v_piso_3 FROM catalogo.pisos
      WHERE edificio_id = v_edificio AND numero = 3;

    UPDATE catalogo.pisos SET numero = -1, nombre = 'Sótano'
      WHERE id = v_piso_1;
    UPDATE catalogo.pisos SET numero = 1, nombre = 'Planta Intermedia'
      WHERE id = v_piso_2;
    UPDATE catalogo.pisos SET numero = 2, nombre = 'Segundo Piso'
      WHERE id = v_piso_3;

    RAISE NOTICE 'DOC-2 renumerado a Sótano / Planta Intermedia / Segundo Piso.';
  END IF;
END $$;

-- -----------------------------------------------------------------------------
-- 2. DOC-1 y BIB-01: renombrar el segundo nivel y eliminar cualquier piso
--    sobrante (3 en adelante). Al borrar un piso se borran en cascada sus
--    espacios y nodos, que no deben existir en un nivel inexistente.
-- -----------------------------------------------------------------------------
UPDATE catalogo.pisos p
SET nombre = 'Planta Alta'
FROM catalogo.edificios e
WHERE p.edificio_id = e.id
  AND e.codigo IN ('DOC-1', 'BIB-01')
  AND p.numero = 2;

DELETE FROM catalogo.pisos p
USING catalogo.edificios e
WHERE p.edificio_id = e.id
  AND e.codigo IN ('DOC-1', 'BIB-01')
  AND p.numero NOT IN (1, 2);

-- -----------------------------------------------------------------------------
-- 2.1 DOC-2: mover el espacio sembrado que quedó en el Sótano tras renumerar
--     los pisos originales. Debe vivir en la Planta Intermedia (número 1).
--     Es idempotente: solo actúa si el espacio sigue en el nivel -1.
-- -----------------------------------------------------------------------------
UPDATE catalogo.espacios es
SET piso_id = destino.id
FROM catalogo.edificios e,
     catalogo.pisos actual,
     catalogo.pisos destino
WHERE es.piso_id = actual.id
  AND actual.edificio_id = e.id
  AND e.codigo = 'DOC-2'
  AND actual.numero = -1
  AND destino.edificio_id = e.id
  AND destino.numero = 1
  AND es.nombre IN ('Aula Docencia 2 - P1', 'Aula 110');

-- -----------------------------------------------------------------------------
-- 3. CAMPUS: conservar solo el nivel contenedor (Planta Baja) donde viven los
--    nodos del perímetro.
-- -----------------------------------------------------------------------------
DELETE FROM catalogo.pisos p
USING catalogo.edificios e
WHERE p.edificio_id = e.id
  AND e.codigo = 'CAMPUS'
  AND p.numero <> 1;

-- -----------------------------------------------------------------------------
-- 4. Garantizar que existan todos los pisos objetivo (por si faltara alguno).
-- -----------------------------------------------------------------------------
INSERT INTO catalogo.pisos (edificio_id, numero, nombre, activo, estado_piso)
SELECT e.id, v.numero, v.nombre, true, 'operativo'::catalogo.estado_piso
FROM (VALUES
  ('DOC-1',  1, 'Planta Baja'),
  ('DOC-1',  2, 'Planta Alta'),
  ('BIB-01', 1, 'Planta Baja'),
  ('BIB-01', 2, 'Planta Alta'),
  ('DOC-2', -1, 'Sótano'),
  ('DOC-2',  1, 'Planta Intermedia'),
  ('DOC-2',  2, 'Segundo Piso'),
  ('CAMPUS', 1, 'Planta Baja')
) AS v(codigo_edificio, numero, nombre)
JOIN catalogo.edificios e ON e.codigo = v.codigo_edificio
WHERE NOT EXISTS (
  SELECT 1 FROM catalogo.pisos p
  WHERE p.edificio_id = e.id AND p.numero = v.numero
);

-- -----------------------------------------------------------------------------
-- VERIFICACIÓN: deben aparecer 8 filas (2 + 2 + 3 + 1)
-- -----------------------------------------------------------------------------
SELECT e.codigo AS edificio,
       p.numero,
       p.nombre,
       p.activo
FROM catalogo.pisos p
JOIN catalogo.edificios e ON e.id = p.edificio_id
ORDER BY e.codigo, p.numero;

-- Distribución de espacios por piso (para detectar datos huérfanos)
SELECT e.codigo AS edificio,
       p.numero,
       p.nombre AS piso,
       count(es.id) AS espacios
FROM catalogo.pisos p
JOIN catalogo.edificios e ON e.id = p.edificio_id
LEFT JOIN catalogo.espacios es ON es.piso_id = p.id
GROUP BY e.codigo, p.numero, p.nombre
ORDER BY e.codigo, p.numero;
