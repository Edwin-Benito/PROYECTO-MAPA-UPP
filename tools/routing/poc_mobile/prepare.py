"""Stage the unchanged graph and archived technical requests as Flutter assets."""
import argparse
import json
from pathlib import Path
import shutil

from preflight import ROOT, inspect_graph

DATA = ROOT / "routing/data"
OUT = Path(__file__).resolve().parent / "assets/generated"
CASES = ("origen-edificio-candidato", "origen-gps-simulado", "control-red", "fuera-del-extracto")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--android-assets", type=Path)
    args = parser.parse_args()
    graph = DATA / "graph/tiles.tar"
    info = inspect_graph(graph)
    config = json.loads((DATA / "graph/valhalla.json").read_text())
    config["mjolnir"].update(max_cache_size=8 * 1024 * 1024, concurrency=1)
    for key in ("tile_url", "tile_url_gz"):
        config["mjolnir"].pop(key, None)
    config["loki"]["actions"] = ["route"]
    metrics = json.loads((DATA / "graph/metrics.json").read_text())
    manifest = {"graph_version": "3.9.3", "sha256": info["sha256"], "bbox": metrics["bbox_wgs84"]}
    output = args.android_assets / "routing_offline" if args.android_assets else OUT
    payloads = {"config": config, "manifest": manifest}
    if args.android_assets is not None:
        fixtures = ROOT / "test/features/mapa/data/fixtures/valhalla_probes.json"
        points = json.loads(fixtures.read_text())["control-red"]["request"]["locations"]
        payloads["manifest"] = {
            "schema": 1, "graph_id": "potro-campus", "version": 1,
            "engine": "valhalla", "generator": "3.9.3", "wrapper": "0.6.6",
            "native": "3.9.2", "profile": "pedestrian", "bbox": manifest["bbox"],
            "artifact": {"name": "tiles.tar", "size": graph.stat().st_size, "sha256": info["sha256"]},
            "key_id": "apk",
            "probe": {label: [point["lon"], point["lat"]]
                      for label, point in zip(("from", "to"), points)},
        }
    else:
        references = DATA / "probes/run-3fqh13zt"
        payloads["requests"] = {
            case: json.loads((references / f"{case}.route.request.json").read_text())["body"]
            for case in CASES
        }
    output.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(graph, output / "tiles.tar")
    for name, payload in payloads.items():
        (output / f"{name}.json").write_text(json.dumps(payload, indent=2) + "\n")
    print(f"Assets de prueba preparados con tar SHA-256 {info['sha256']}")


if __name__ == "__main__":
    main()
