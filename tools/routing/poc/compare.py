"""Compare the native PoC report with the archived HTTP technical routes."""
import argparse
import json
from pathlib import Path
import sys

ROUTING_TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROUTING_TOOLS))
from audit import meters
from probe import decode_shape

REFERENCE = ROUTING_TOOLS.parents[1] / "routing/data/probes/run-3fqh13zt"
CASES = ("origen-edificio-candidato", "origen-gps-simulado", "control-red")


def unpack(body):
    trip = body["trip"]
    if trip["status"] != 0 or trip["units"] != "kilometers":
        raise ValueError("Estado o unidades inesperados")
    geometry, instructions = [], []
    for leg in trip["legs"]:
        points = decode_shape(leg["shape"])
        if len(points) < 2 or (geometry and geometry[-1] != points[0]):
            raise ValueError("Geometría discontinua")
        geometry.extend(points[1:] if geometry else points)
        instructions.extend((item.get("type"), item["instruction"]) for item in leg["maneuvers"])
    if len(geometry) < 2 or not instructions:
        raise ValueError("Respuesta sin recorrido o sin instrucciones")
    return trip["summary"], geometry, instructions


def compare(actual, expected, request):
    current, geometry, instructions = unpack(actual)
    reference, expected_geometry, expected_instructions = unpack(expected)
    differences = {
        "distance_m": current["length"] * 1000,
        "distance_delta_m": (current["length"] - reference["length"]) * 1000,
        "duration_s": current["time"],
        "duration_delta_s": current["time"] - reference["time"],
        "maneuvers": len(instructions),
        "maneuvers_match": instructions == expected_instructions,
        "geometry_matches": geometry == expected_geometry,
        "endpoint_delta_m": [meters(geometry[i], expected_geometry[i]) for i in (0, -1)],
        "snap_m": [
            meters(geometry[i], [request["locations"][i]["lon"], request["locations"][i]["lat"]])
            for i in (0, -1)
        ],
    }
    if geometry != expected_geometry:
        differences["review"] = "Revisar ambas geometrías sobre la red OSM y sus restricciones"
    return differences


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("report", type=Path)
    parser.add_argument("--reference", type=Path, default=REFERENCE)
    args = parser.parse_args()
    report = json.loads(args.report.read_text())
    result = {}
    for case in CASES:
        route = report.get("routes", {}).get(case, {})
        if "body" not in route:
            result[case] = {"error": route.get("error", "sin respuesta")}
            continue
        expected = json.loads((args.reference / f"{case}.route.response.json").read_text())
        request = json.loads((args.reference / f"{case}.route.request.json").read_text())
        result[case] = compare(route["body"], expected["body"], request["body"])
    print(json.dumps(result, ensure_ascii=False, indent=2))
    return int(any("error" in case for case in result.values()))


if __name__ == "__main__":
    raise SystemExit(main())
