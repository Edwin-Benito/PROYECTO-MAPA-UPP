#!/usr/bin/env python3
"""Convierte el KML versionado del campus en cuatro colecciones GeoJSON."""

import argparse
import json
import math
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
NS = {"k": "http://www.opengis.net/kml/2.2"}
PERIMETER = "09D9F59FCA3AD674BD20"

# Identificadores del KML: punto, polígono y accesos asociados.
# Solamente se asigna building_code cuando existe en el catálogo de Supabase.
SITES = (
    ("docencia-1", "DOC-1", "0915051182432CA2CF53", "081F64B61D432CA3A76C",
     ("03259D9C5F433C3C3900", "0820DF5981433C3CD616", "0B18F69AFA433C3D6987")),
    ("docencia-2", "DOC-2", "0C35D7CEE4432CA4BF90", "0CDCB9574A432CA51A67",
     ("041D7535DC433C3DFFB3", "016FBD72E1433C3E3B51")),
    ("biblioteca", "BIB-01", "0A3B2A97C5432CA4200F", "077A851766432CA48B41",
     ("00BD124694433C3F057C", "076CDFBE37433C3FB154", "05BBC663A9433C40A770")),
    ("cafeteria-1", None, "03A796D341433C41B347", "0A6E8FCCC2433C4220B3",
     ("023263CE98433C4251AB",)),
    ("cafeteria-2", None, "01F1C2624F433C4343B4", "0914A8256C433C42EE7C",
     ("0C8F5E79D3433C43972E",)),
    ("modulo-salones-1", None, "080D1EBE02433C447EA7", "0598E61879433C444A28", ()),
    ("tienda-papeleria-1", None, "0DB6D82BDC433C4612B6", "02182498CB433C458824", ()),
)
UPPER_LIBRARY_ACCESS = {"076CDFBE37433C3FB154", "05BBC663A9433C40A770"}


def positions(element):
    raw = element.findtext("k:coordinates", namespaces=NS)
    result = []
    for position in (raw or "").split():
        values = position.split(",")
        if len(values) not in (2, 3):
            raise ValueError(f"Posición KML inválida: {position}")
        lng, lat = map(float, values[:2])
        if not (math.isfinite(lng) and math.isfinite(lat) and
                -180 <= lng <= 180 and -90 <= lat <= 90):
            raise ValueError(f"Posición fuera de rango: {position}")
        result.append([lng, lat])
    return result


def ring(element, *, exterior):
    points = positions(element)
    if len(points) < 4 or points[0] != points[-1]:
        raise ValueError("El anillo del KML debe estar cerrado")
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(points, points[1:]))
    if area == 0:
        raise ValueError("Anillo sin área")
    # RFC 7946: exterior antihorario e interiores horarios.
    return points if (area > 0) == exterior else points[::-1]


def feature(placemark, kind, **properties):
    element = placemark.find(f"k:{kind}", NS)
    if element is None:
        raise ValueError(f"Se esperaba {kind} en {placemark.get('id')}")
    if kind == "Point":
        point, = positions(element)
        coordinates = point
    else:
        outer = element.find("k:outerBoundaryIs/k:LinearRing", NS)
        if outer is None:
            raise ValueError(f"Polígono sin anillo exterior: {placemark.get('id')}")
        coordinates = [ring(outer, exterior=True)]
        coordinates.extend(
            ring(inner, exterior=False)
            for inner in element.findall("k:innerBoundaryIs/k:LinearRing", NS)
        )
    return {
        "type": "Feature",
        "id": placemark.get("id"),
        "properties": {
            "name": placemark.findtext("k:name", namespaces=NS),
            **properties,
        },
        "geometry": {"type": kind, "coordinates": coordinates},
    }


def convert(source):
    placemarks = ET.parse(source).findall(".//k:Placemark", NS)
    indexed = {p.get("id"): p for p in placemarks}
    if None in indexed or len(indexed) != len(placemarks):
        raise ValueError("Cada Placemark necesita un identificador KML único")

    boundary = [feature(indexed.pop(PERIMETER), "Polygon", building_code="CAMPUS")]
    buildings = []
    accesses = []
    for site, code, point, polygon, entrances in SITES:
        properties = {"site_id": site, "building_code": code}
        buildings.extend((
            feature(indexed.pop(point), "Point", **properties),
            feature(indexed.pop(polygon), "Polygon", **properties),
        ))
        for entrance in entrances:
            floor = 2 if entrance in UPPER_LIBRARY_ACCESS else None
            accesses.append(feature(
                indexed.pop(entrance), "Point", **properties,
                level=floor,
                exterior_status="unverified",
                routing_destination=False,
            ))

    vertices = {
        p.findtext("k:name", namespaces=NS): p for p in indexed.values()
    }
    if len(indexed) != 6 or set(vertices) != set("ABCDEF"):
        raise ValueError("Hay marcas sin clasificar o faltan vértices A–F")
    pois = [
        feature(vertices[name], "Point", kind_detail="boundary_vertex")
        for name in "ABCDEF"
    ]
    return {
        "campus_boundary.geojson": boundary,
        "buildings.geojson": buildings,
        "access_points.geojson": accesses,
        "points_of_interest.geojson": pois,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Comprueba los archivos generados")
    args = parser.parse_args()
    target = ROOT / "assets/geo"
    if not args.check:
        target.mkdir(parents=True, exist_ok=True)
    for name, features in convert(ROOT / "docs/UPP.kml").items():
        path = target / name
        output = json.dumps(
            {"type": "FeatureCollection", "features": features},
            ensure_ascii=False, indent=2, allow_nan=False,
        ) + "\n"
        if args.check:
            if not path.exists() or path.read_text(encoding="utf-8") != output:
                parser.exit(1, f"Actualiza {path.relative_to(ROOT)}\n")
        else:
            path.write_text(output, encoding="utf-8")
        print(f"{path.relative_to(ROOT)} — {len(features)} entidades")


if __name__ == "__main__":
    main()
