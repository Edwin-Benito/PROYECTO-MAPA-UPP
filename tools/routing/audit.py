"""Inventory OSM geometry and campus access candidates. Does not build routes."""
import argparse
from collections import Counter, defaultdict
import json
from math import cos, dist, radians
from pathlib import Path
import xml.etree.ElementTree as ET

GEO = Path(__file__).resolve().parents[2] / "assets/geo"
ATTRIBUTION = "© OpenStreetMap contributors, ODbL 1.0"
MARGIN_M = 1000
BLOCKED = {"no", "private"}
WALK_TYPES = {
    "footway", "path", "pedestrian", "steps", "living_street", "residential",
    "service", "track", "unclassified", "tertiary", "tertiary_link", "secondary",
    "secondary_link", "primary", "primary_link", "road", "bridleway",
    "trunk", "trunk_link", "cycleway",
}


def features(name):
    return json.loads((GEO / (name + ".geojson")).read_text())["features"]


CAMPUS = features("campus_boundary")[0]
RING = CAMPUS["geometry"]["coordinates"][0]
WEST, SOUTH = map(min, zip(*RING))
EAST, NORTH = map(max, zip(*RING))
Y_SCALE = 111_195
X_SCALE = Y_SCALE * cos(radians((SOUTH + NORTH) / 2))
BBOX = [round(v, 7) for v in (
    WEST - MARGIN_M / X_SCALE, SOUTH - MARGIN_M / Y_SCALE,
    EAST + MARGIN_M / X_SCALE, NORTH + MARGIN_M / Y_SCALE,
)]


def write_json(path, value):
    path.write_text(json.dumps(value, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def inside(point, ring=RING):
    x, y = point
    return sum(
        (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax
        for (ax, ay), (bx, by) in zip(ring, ring[1:])
    ) % 2 == 1


def meters(a, b):
    return dist(((a[0] - b[0]) * X_SCALE, (a[1] - b[1]) * Y_SCALE), (0, 0))


def projection(point, a, b):
    dx, dy = (b[0] - a[0]) * X_SCALE, (b[1] - a[1]) * Y_SCALE
    px, py = (point[0] - a[0]) * X_SCALE, (point[1] - a[1]) * Y_SCALE
    norm = dx * dx + dy * dy
    t = min(1, max(0, (px * dx + py * dy) / norm)) if norm else 0
    return [a[0] + t * dx / X_SCALE, a[1] + t * dy / Y_SCALE]


def ring_distance(point, ring=RING):
    return min(meters(point, projection(point, a, b)) for a, b in zip(ring, ring[1:]))


def crosses(a, b, c, d):
    def side(p, q, r):
        return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])

    return side(a, b, c) * side(a, b, d) < 0 and side(c, d, a) * side(c, d, b) < 0


def foot_policy(tags):
    explicit = tags.get("foot")
    if "foot:conditional" in tags or "access:conditional" in tags:
        return "review"
    if explicit in {"yes", "designated", "permissive", "official"}:
        return "candidate"
    if (explicit or tags.get("access")) in BLOCKED:
        return "restricted"
    if explicit or tags.get("access") not in {None, "yes", "designated", "permissive", "official"}:
        return "review"
    if tags.get("highway") in WALK_TYPES and tags.get("motorroad") != "yes":
        return "candidate"
    return "review"


def inventory(path):
    nodes, node_tags, ways, restrictions = {}, {}, {}, []
    events = iter(ET.iterparse(path, events=("start", "end")))
    _, root = next(events)
    if root.tag != "osm":
        raise ValueError("El archivo no es OSM XML")
    for event, element in events:
        if event != "end" or element.tag not in {"node", "way", "relation"}:
            continue
        tags = {tag.get("k"): tag.get("v") for tag in element.findall("tag")}
        osm_id = int(element.get("id"))
        if element.tag == "node":
            nodes[osm_id] = (float(element.get("lon")), float(element.get("lat")))
            if "barrier" in tags or "entrance" in tags or "crossing" in tags or tags.get("highway") == "crossing":
                node_tags[osm_id] = tags
        elif element.tag == "way" and ("highway" in tags or "barrier" in tags):
            ways[osm_id] = ([int(nd.get("ref")) for nd in element.findall("nd")], tags)
        elif element.tag == "relation" and tags.get("type", "").startswith("restriction"):
            restrictions.append({"osm_id": osm_id, "tags": tags, "members": [
                {"type": m.get("type"), "ref": int(m.get("ref")), "role": m.get("role")}
                for m in element.findall("member")
            ]})
        root.remove(element)
    return nodes, node_tags, ways, restrictions


def components(candidates):
    by_node = defaultdict(set)
    for way, refs in candidates.items():
        for node in refs:
            by_node[node].add(way)
    pending = set(candidates)
    groups = []
    while pending:
        group, stack = [], [min(pending)]
        pending.remove(stack[0])
        while stack:
            way = stack.pop()
            group.append(way)
            for node in candidates[way]:
                linked = by_node.pop(node, set()) & pending
                pending.difference_update(linked)
                stack.extend(sorted(linked))
        groups.append(sorted(group))
    return sorted(groups, key=lambda group: (-len(group), group[0]))


def nearest(point, lines):
    best = None
    for way, line in lines.items():
        for a, b in zip(line, line[1:]):
            match = projection(point, a, b)
            distance = meters(point, match)
            if best is None or (distance, way) < (best[0], best[1]):
                best = distance, way, match
    if best is None:
        return None
    distance, way, match = best
    return {"distance_m": round(distance, 1), "osm_way_id": way, "coordinate": match}


def feature(geometry_type, coords, **props):
    return {"type": "Feature", "geometry": {"type": geometry_type, "coordinates": coords}, "properties": props}


def report(source, output):
    nodes, tagged, ways, restrictions = inventory(source)
    lines = {way: [nodes[n] for n in refs] for way, (refs, _) in ways.items() if len(refs) >= 2}
    candidates = {
        way: refs for way, (refs, tags) in ways.items()
        if way in lines and "highway" in tags and foot_policy(tags) == "candidate"
        and tags.get("area") != "yes" and "indoor" not in tags
    }
    walk_lines = {way: lines[way] for way in candidates}
    groups = components(candidates)
    group_ids = {way: i for i, group in enumerate(groups, 1) for way in group}
    local = {node for node, coord in nodes.items() if inside(coord)}
    touching, crossing = set(), set()
    for way, line in lines.items():
        refs, _ = ways[way]
        hits_edge = any(crosses(a, b, c, d) for a, b in zip(line, line[1:])
                        for c, d in zip(RING, RING[1:]))
        if hits_edge or (local.intersection(refs) and not local.issuperset(refs)):
            crossing.add(way)
        if hits_edge or local.intersection(refs):
            touching.add(way)
    polygons = {f["properties"]["site_id"]: f["geometry"]["coordinates"][0]
                for f in features("buildings") if f["geometry"]["type"] == "Polygon"}
    access = []
    layer = [CAMPUS]
    for f in features("access_points"):
        properties, point = f["properties"], f["geometry"]["coordinates"]
        outline = polygons[properties["site_id"]]
        row = {
            **properties, "access_id": f["id"], "coordinate": point,
            "inside_associated_polygon": inside(point, outline),
            "distance_to_building_outline_m": round(ring_distance(point, outline), 1),
            "nearest_candidate_osm_segment": nearest(point, walk_lines),
            "nearest_mapped_entrance": min((
                {"distance_m": round(meters(point, nodes[node]), 1), "osm_node_id": node,
                 "tags": tags} for node, tags in tagged.items() if "entrance" in tags
            ), key=lambda hit: (hit["distance_m"], hit["osm_node_id"]), default=None),
            "survey": "verificar nivel, puerta exterior, horario, barreras y conexión continua",
        }
        access.append(row)
        layer.append(feature("Point", point, kind="access_to_survey", **row))
    for way, line in lines.items():
        tags = ways[way][1]
        layer.append(feature("LineString", line, kind="osm_way", osm_way_id=way, tags=tags,
                             pedestrian_policy=foot_policy(tags), component=group_ids.get(way),
                             touches_campus=way in touching, crosses_campus_boundary=way in crossing))
    for node, tags in tagged.items():
        layer.append(feature("Point", nodes[node], kind="osm_tagged_node", osm_node_id=node, tags=tags))

    # Node ID adjacency is only a map diagnostic. Barriers and levels can change
    # actual reachability, which is checked separately by Valhalla and in the field.
    incidence = Counter()
    for refs in candidates.values():
        for a, b in zip(refs, refs[1:]):
            if a != b:
                incidence.update((a, b))
    for node in sorted(local):
        if incidence[node] != 1:
            continue
        point = nodes[node]
        layer.append(feature("Point", point, kind="mapped_dead_end_to_survey", osm_node_id=node,
                             tags=tagged.get(node, {})))

    def counts(ids):
        tags = [ways[way][1] for way in ids]
        return {
            "highway": Counter(t["highway"] for t in tags if "highway" in t),
            "sidewalk_tags": Counter(f"{key}={value}" for t in tags for key, value in t.items()
                                     if key == "sidewalk" or key in {
                                         "sidewalk:left", "sidewalk:right", "sidewalk:both", "footway"
                                     }),
            "barrier_ways": Counter(t["barrier"] for t in tags if "barrier" in t),
            "foot_policy": Counter(foot_policy(t) for t in tags if "highway" in t),
        }

    def midpoints(group):
        return [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
                for way in group for a, b in zip(lines[way], lines[way][1:]) if meters(a, b) >= 10
                and BBOX[0] < (a[0] + b[0]) / 2 < BBOX[2]
                and BBOX[1] < (a[1] + b[1]) / 2 < BBOX[3]]

    main_points = midpoints(groups[0]) if groups else []
    gps = min((p for p in main_points if not inside(p)), key=ring_distance, default=None)
    control = [gps, max(main_points, key=lambda p: meters(p, gps))] if gps else []
    main_lines = {way: lines[way] for way in groups[0]} if groups else {}
    isolated = next((p for group in groups[1:] for p in midpoints(group)
                     if inside(p) and nearest(p, main_lines)["distance_m"] > 100), None)
    no_foot = next((p for p in midpoints(way for way in sorted(lines)
                                       if ways[way][1].get("foot") == "no"
                                       and foot_policy(ways[way][1]) == "restricted")
                    if walk_lines and nearest(p, walk_lines)["distance_m"] > 100), None)

    write_json(output / "coverage.geojson", {"type": "FeatureCollection", "attribution": ATTRIBUTION,
                                            "features": layer})
    write_json(output / "coverage.json", {
        "attribution": ATTRIBUTION, "bbox_wgs84": BBOX, "margin_m_approx": MARGIN_M,
        "region": counts(lines), "campus": counts(touching),
        "campus_crossing_way_ids": sorted(crossing.intersection(candidates)),
        "campus_shared_nodes": sum(incidence[node] >= 3 for node in local),
        "campus_barriers": {node: tags for node, tags in tagged.items() if node in local and "barrier" in tags},
        "osm_restrictions": restrictions,
        "components": [{"way_count": len(group), "campus_way_ids": sorted(touching.intersection(group)),
                        "crossing_way_ids": sorted(crossing.intersection(group))} for group in groups],
        "probe_points": {"gps_simulated": gps, "connected_control": control,
                         "disconnected_candidate": isolated, "explicit_no_foot_candidate": no_foot},
        "restricted_way_ids": sorted(way for way, (_, tags) in ways.items() if foot_policy(tags) == "restricted"),
        "access_points": access,
    })
    print(f"OSM: {len(nodes)} nodos, {len(ways)} vías/barreras, {len(groups)} componentes candidatos, "
          f"{len(touching)} vías/barreras en contacto con el campus, {len(access)} accesos por verificar")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    commands.add_parser("bbox")
    analyze = commands.add_parser("report")
    analyze.add_argument("source", type=Path)
    analyze.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.action == "bbox":
        print(",".join(map(str, BBOX)))
    else:
        args.output.mkdir(parents=True, exist_ok=True)
        report(args.source, args.output)


if __name__ == "__main__":
    main()
