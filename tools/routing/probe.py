"""Run and archive pedestrian probes against the loopback Valhalla service."""
import argparse
import json
from pathlib import Path
from tempfile import mkdtemp
from time import monotonic, sleep
from urllib.error import HTTPError, URLError
from urllib.request import ProxyHandler, Request, build_opener

from audit import ATTRIBUTION, BBOX, feature, inside, meters, write_json

ORIGIN_CANDIDATE = "0820DF5981433C3CD616"  # DOC-1 access 1
DESTINATION_CANDIDATE = "00BD124694433C3F057C"  # BIB-01 access 1 (level unknown)
SEARCH_CUTOFF_M = 50
COVERAGE_ERRORS = {170, 171, 440, 441, 442}


def decode_shape(shape):
    """Decode Valhalla's polyline6 to GeoJSON longitude/latitude order."""
    coordinates, totals = [], [0, 0]
    index = 0
    while index < len(shape):
        for axis in range(2):
            value, shift = 0, 0
            while True:
                if index >= len(shape) or shift > 30:
                    raise ValueError("Polyline6 truncada o inválida")
                chunk = ord(shape[index]) - 63
                if not 0 <= chunk <= 63:
                    raise ValueError("Carácter Polyline6 inválido")
                index += 1
                value |= (chunk & 31) << shift
                if chunk < 32:
                    break
                shift += 5
            totals[axis] += ~(value >> 1) if value & 1 else value >> 1
        coordinates.append([totals[1] / 1e6, totals[0] / 1e6])
    return coordinates


def location(point):
    return {"lon": point[0], "lat": point[1], "search_cutoff": SEARCH_CUTOFF_M}


def route_request(points):
    return {"locations": [location(point) for point in points], "costing": "pedestrian",
            "units": "kilometers", "language": "es-ES"}


def exchange(client, base_url, output, name, action, payload=None):
    write_json(output / (name + ".request.json"), {"action": action, "body": payload})
    request = Request(base_url + "/" + action, data=json.dumps(payload).encode() if payload is not None else None,
                      headers={"Content-Type": "application/json"})
    start = monotonic()
    try:
        response = client.open(request, timeout=15)
    except HTTPError as error:
        response = error
    with response:
        result = {"http_status": response.code, "elapsed_ms": round((monotonic() - start) * 1000),
                  "body": response.read().decode("utf-8", errors="replace")}
    try:
        result["body"] = json.loads(result["body"])
    except ValueError:
        pass
    write_json(output / (name + ".response.json"), result)
    return result


def summarize_route(trip, points):
    if trip["units"] != "kilometers" or trip["status"] != 0:
        raise ValueError("Respuesta con unidades o estado inesperados")
    legs = trip["legs"]
    line, instructions = [], []
    for leg in legs:
        coords = decode_shape(leg["shape"])
        if len(coords) < 2 or (line and line[-1] != coords[0]):
            raise ValueError("Geometría incompleta")
        line.extend(coords if not line else coords[1:])
        instructions.extend(m["instruction"] for m in leg["maneuvers"] if m.get("instruction"))
    distance = 1000 * trip["summary"]["length"]
    duration = trip["summary"]["time"]
    if not (line and instructions and distance > 0 and duration > 0):
        raise ValueError("Ruta sin geometría, instrucciones, distancia o duración")
    snap = [round(meters(point, match), 1) for point, match in zip(points, (line[0], line[-1]))]
    outside_m = 0.0
    for a, b in zip(line, line[1:]):
        # Sample within each segment so an edge between interior points can still leave a concave campus.
        length = meters(a, b)
        pieces = max(1, int(length / 5) + 1)
        for index in range(pieces):
            t = (index + 0.5) / pieces
            if not inside((a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1]))):
                outside_m += length / pieces
    return line, {"distance_m": round(distance, 1), "duration_s": duration, "instructions": instructions,
                  "route_endpoints_lon_lat": [line[0], line[-1]], "endpoint_snap_m": snap,
                  "outside_campus_m_approx": round(outside_m, 1)}


def nearest_correlations(results, points):
    if not isinstance(results, list):
        return None
    correlations = []
    for result, point in zip(results, points):
        edges = [
            {"osm_way_id": edge.get("way_id") or edge.get("edge_info", {}).get("way_id"),
             "coordinate": [edge["correlated_lon"], edge["correlated_lat"]],
             "distance_m": round(meters(point, (edge["correlated_lon"], edge["correlated_lat"])), 1)}
            for edge in result.get("edges") or []
            if "correlated_lon" in edge and "correlated_lat" in edge
        ]
        correlations.append(min(edges, key=lambda edge: edge["distance_m"], default=None))
    return correlations


def run(data, port):
    coverage = json.loads((data / "extract/coverage.json").read_text())
    metrics = json.loads((data / "graph/metrics.json").read_text())
    archive = data / "probes"
    archive.mkdir(exist_ok=True)
    output = Path(mkdtemp(prefix="run-", dir=archive))
    base = f"http://127.0.0.1:{port}"
    client = build_opener(ProxyHandler({}))

    def call(name, action, body=None):
        return exchange(client, base, output, name, action, body)

    deadline = monotonic() + 30
    while True:
        try:
            status = call("status", "status")
            if status["http_status"] == 200:
                break
        except (OSError, URLError):
            pass
        if monotonic() >= deadline:
            raise SystemExit(f"Valhalla no respondió en {base}. Revisa docker logs del contenedor.")
        sleep(1)

    access = {item["access_id"]: item for item in coverage["access_points"]}
    origin, destination = (access[key] for key in (ORIGIN_CANDIDATE, DESTINATION_CANDIDATE))
    if any(item["level"] == 2 or item["routing_destination"] for item in (origin, destination)):
        raise ValueError("Los fixtures requieren candidatos excluidos de nivel distinto de 2")
    probes = coverage["probe_points"]
    gps = probes["gps_simulated"]
    control = probes["connected_control"]
    cases = [
        ("control-red", control, "success"),
        ("origen-gps-simulado", [gps, destination["coordinate"]], "diagnostic"),
        ("origen-edificio-candidato", [origin["coordinate"], destination["coordinate"]], "diagnostic"),
        ("componente-aislado", [gps, probes["disconnected_candidate"]], "disconnected"),
        ("segmento-foot-no", [gps, probes["explicit_no_foot_candidate"]], "restricted"),
        ("fuera-del-extracto", [gps or origin["coordinate"], [BBOX[2] + 0.1, BBOX[3] + 0.1]], "outside"),
    ]
    summary, geometries = {}, []
    for name, points, expectation in cases:
        case = summary[name] = {"expectation": expectation, "points_lon_lat": points, "valid_for_public_use": False}
        if len(points) != 2 or None in points or points[0] == points[1]:
            case["result"] = "skipped_no_suitable_mapped_points"
            continue
        if name == "origen-edificio-candidato":
            case["access_ids"] = [ORIGIN_CANDIDATE, DESTINATION_CANDIDATE]
        if name == "origen-gps-simulado":
            case["access_ids"] = [DESTINATION_CANDIDATE]
        payload = route_request(points)
        located = call(name + ".locate", "locate", {**payload, "verbose": True})
        case["nearest_locate_candidates"] = nearest_correlations(located["body"], points)
        result = call(name + ".route", "route", payload)
        body = result["body"]
        case["http_status"] = result["http_status"]
        if result["http_status"] != 200 or not isinstance(body, dict) or "trip" not in body:
            error = body.get("error_code") if isinstance(body, dict) else None
            case.update(result="coverage_error" if error in COVERAGE_ERRORS else "unexpected_error",
                        valhalla_error_code=error)
            continue
        try:
            line, details = summarize_route(body["trip"], points)
        except (KeyError, TypeError, ValueError) as error:
            case.update(result="invalid_route_response", detail=str(error))
            continue
        case.update(result="technical_route", **details)
        geometries.append(feature("LineString", line, case=name, valid_for_public_use=False))

        edge_ids = set()
        trace_complete = True
        for i, leg in enumerate(body["trip"]["legs"]):
            trace = call(f"{name}.trace-{i}", "trace_attributes", {
                "costing": "pedestrian", "shape_match": "edge_walk", "encoded_polyline": leg["shape"],
                "filters": {"action": "include", "attributes": ["edge.way_id"]},
            })
            trace_body = trace["body"]
            edges = trace_body.get("edges", []) if isinstance(trace_body, dict) else []
            if trace["http_status"] != 200 or not edges or any(not edge.get("way_id") for edge in edges):
                trace_complete = False
            edge_ids.update(edge["way_id"] for edge in edges if edge.get("way_id"))
        case["traversed_osm_way_ids"] = sorted(edge_ids)
        case["restricted_osm_way_ids_used"] = sorted(edge_ids.intersection(coverage["restricted_way_ids"]))
        case["restriction_review"] = "osm_way_ids_compared" if trace_complete else "trace_incomplete"
        if max(details["endpoint_snap_m"]) > SEARCH_CUTOFF_M + 1:
            case["result"] = "snap_exceeds_test_cutoff"

    write_json(output / "routes.geojson", {"type": "FeatureCollection", "attribution": ATTRIBUTION,
                                          "features": geometries})
    write_json(output / "summary.json", {"attribution": ATTRIBUTION, "graph": metrics, "cases": summary})
    for name, case in summary.items():
        print(f"{name}: {case['result']}")
    print(f"Solicitudes, respuestas e informe: {output}")
    passed = (summary["control-red"]["result"] == "technical_route"
              and summary["fuera-del-extracto"]["result"] == "coverage_error"
              and summary["segmento-foot-no"]["result"] in {
                  "coverage_error", "skipped_no_suitable_mapped_points"
              }
              and not any(case.get("restricted_osm_way_ids_used") for case in summary.values()))
    return 0 if passed else 1


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("data", type=Path)
    parser.add_argument("port", type=int)
    args = parser.parse_args()
    raise SystemExit(run(args.data, args.port))
