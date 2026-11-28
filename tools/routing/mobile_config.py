"""Exporta los límites y la identidad del grafo desde graph/metrics.json."""
import argparse
import json
import math
from pathlib import Path
import re

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("metrics", type=Path)
args = parser.parse_args()
metrics = json.loads(args.metrics.read_text())
version = metrics["pbf_sha256"]
bbox = metrics["bbox_wgs84"]
if not re.fullmatch(r"[a-f0-9]{64}", version) or len(bbox) != 4 or not all(map(math.isfinite, bbox)):
    parser.error("Métricas de grafo inválidas")
west, south, east, north = bbox
if not (-180 <= west < east <= 180 and -90 <= south < north <= 90):
    parser.error("Envolvente WGS84 inválida")
print(json.dumps({
    "VALHALLA_GRAPH_SHA256": version,
    "VALHALLA_GRAPH_BBOX": ",".join(map(str, bbox)),
}, indent=2))
