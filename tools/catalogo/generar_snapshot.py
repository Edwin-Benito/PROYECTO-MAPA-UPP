"""Build the public, verified seed from versioned institutional sources."""
import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TARGET = ROOT / 'assets/catalogo/inicial.json'


def generar():
    inicial = (ROOT / 'docs/datos-iniciales.sql').read_text()
    ampliacion = (ROOT / 'docs/navegacion-edificios.sql').read_text()
    geo = json.loads((ROOT / 'assets/geo/buildings.geojson').read_text())
    sql = inicial + ampliacion
    tipos_edificio = dict(
        (codigo, tipo)
        for tipo, codigo in re.findall(
            r"SET tipo_edificio = '([^']+)' WHERE codigo = '([^']+)'", sql
        )
    )
    for codigo, tipo in re.findall(
        r"'([A-Z0-9-]+)',\s*'\{[^']+\}'::jsonb,\s*true, "
        r"'operativo'::catalogo.estado_edificio, '([^']+)'", ampliacion
    ):
        tipos_edificio[codigo] = tipo
    edificios = []
    for feature in geo['features']:
        if feature['geometry']['type'] != 'Point':
            continue
        lng, lat = feature['geometry']['coordinates']
        # Corroborate coordinates against the public SQL catalog, allowing
        # the last decimal of precision to differ after conversion from KML.
        matches = []
        for nombre, codigo, coordenadas in re.findall(
            r"\(\s*'([^'\n]+)',\s*'([A-Z0-9-]+)',\s*'(\{[^']+\})'::jsonb", sql
        ):
            pos = json.loads(coordenadas)
            if abs(pos['lat'] - lat) < 1e-12 and abs(pos['lng'] - lng) < 1e-12:
                matches.append((nombre, codigo))
        if len(matches) != 1:
            raise ValueError(f"Falta coincidencia inequívoca para {feature['id']}")
        nombre, codigo = matches[0]
        if feature['properties']['building_code'] not in (None, codigo):
            raise ValueError(f'Código incoherente para {codigo}')
        edificios.append(dict(id=f'edificio:{codigo}', codigo=codigo, nombre=nombre,
                              tipo_edificio=tipos_edificio[codigo],
                              coordenadas=dict(lat=lat, lng=lng)))
    pisos = [
        dict(id=f'piso:{codigo}:{numero}', edificio_id=f'edificio:{codigo}',
             numero=int(numero), nombre=nombre)
        for codigo, numero, nombre in re.findall(
            r"\('([A-Z0-9-]+)',\s*(-?\d+), '([^']+)'\)", inicial
        )
        if codigo != 'CAMPUS'
    ]
    tipos = [
        dict(id=f'tipo:{categoria}', nombre=nombre, categoria=categoria, icono=icono)
        for nombre, categoria, icono in re.findall(
            r"\('([^']+)', '([a-z_]+)', '([^']+)', 'activo'::catalogo.estado_catalogo\)", sql
        )
    ]
    if len(edificios) != 7 or len(pisos) != 7 or len(tipos) != 10:
        raise ValueError('Revisar cambios de las fuentes institucionales antes de publicar')
    tablas = dict(edificios=edificios, pisos=pisos, tipos=tipos, espacios=[],
                  cubiculos=[], planos=[])
    return json.dumps(dict(esquema=1, version=1, completo=True,
                           conteos={k: len(v) for k, v in tablas.items()},
                           **{k: sorted(v, key=lambda fila: fila['id'])
                              for k, v in tablas.items()}),
                      ensure_ascii=False, indent=2) + '\n'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    snapshot = generar()
    if args.check:
        if not TARGET.exists() or TARGET.read_text() != snapshot:
            parser.exit(1, 'El snapshot inicial difiere de las fuentes.\n')
        print('Snapshot inicial reproducible')
    else:
        TARGET.write_text(snapshot)


if __name__ == '__main__':
    main()
