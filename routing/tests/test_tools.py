"""Offline checks for the routing lab tools. XML and responses are synthetic."""
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
import xml.etree.ElementTree as ET

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools/routing"))
from audit import BBOX, RING, components, features, foot_policy, meters, projection, report
from probe import decode_shape, nearest_correlations, route_request, summarize_route


class GeographicTests(unittest.TestCase):
    def test_bbox_includes_boundary_with_one_km_margin(self):
        west, south, east, north = BBOX
        for x, y in RING:
            self.assertLess(west, x)
            self.assertLess(south, y)
            self.assertGreater(east, x)
            self.assertGreater(north, y)
            for boundary in ((west, y), (east, y), (x, south), (x, north)):
                self.assertGreaterEqual(meters((x, y), boundary), 999.9)

    def test_foot_access_and_shared_nodes(self):
        self.assertEqual("restricted", foot_policy({"highway": "footway", "foot": "no"}))
        self.assertEqual("candidate", foot_policy({"highway": "service", "access": "private", "foot": "yes"}))
        self.assertEqual("review", foot_policy({"highway": "service", "foot:conditional": "no @ (Mo)"}))
        self.assertEqual("review", foot_policy({"highway": "motorway"}))
        self.assertEqual([[1, 2], [3]], components({3: [6, 7], 2: [2, 4], 1: [1, 2, 3]}))

    def test_projection_clamps_to_segment(self):
        self.assertEqual([0, 0], projection((-1, 2), (0, 0), (1, 0)))
        self.assertAlmostEqual(0.5, projection((0.5, 2), (0, 0), (1, 0))[0])

    def test_inventory_keeps_all_accesses_excluded(self):
        with TemporaryDirectory() as tmp:
            directory = Path(tmp)
            source = directory / "fixture.osm"
            root = ET.Element("osm")
            for i, (x, y) in enumerate([
                (-98.6848, 19.9800), (-98.6847, 19.9800), (-98.6850, 19.9800),
                (-98.6848, 19.9760), (-98.6848, 19.9810),
            ], 1):
                node = ET.SubElement(root, "node", id=str(i), lat=str(y), lon=str(x))
                if i == 2:
                    ET.SubElement(node, "tag", k="barrier", v="gate")
            for way_id, refs, tags in [
                (10, [4, 1, 5], {"highway": "footway", "footway": "sidewalk"}),
                (11, [1, 2], {"highway": "steps"}),
                (12, [1, 3], {"highway": "service", "foot": "no"}),
            ]:
                way = ET.SubElement(root, "way", id=str(way_id))
                for ref in refs:
                    ET.SubElement(way, "nd", ref=str(ref))
                for key, value in tags.items():
                    ET.SubElement(way, "tag", k=key, v=value)
            ET.ElementTree(root).write(source)
            report(source, directory)
            results = json.loads((directory / "coverage.json").read_text())
            access = results["access_points"]
            self.assertEqual({f["id"] for f in features("access_points")},
                             {row["access_id"] for row in access})
            self.assertTrue(all(not row["routing_destination"] for row in access))
            self.assertEqual(2, sum(row["level"] == 2 for row in access))
            self.assertEqual([10], results["campus_crossing_way_ids"])
            self.assertEqual([12], results["restricted_way_ids"])
            self.assertEqual({"footway": 1, "steps": 1, "service": 1}, results["campus"]["highway"])
            self.assertIn("2", results["campus_barriers"])
            self.assertTrue(all(row["nearest_candidate_osm_segment"] for row in access))


class ApiTests(unittest.TestCase):
    def test_decode_polyline6_with_signed_coordinates_and_delta(self):
        self.assertEqual([[-0.000030, 0.000015], [-0.000029, 0.000014]], decode_shape("]z@@A"))
        with self.assertRaises(ValueError):
            decode_shape("]")

    def test_route_metrics_and_geometry_use_consistent_units(self):
        points = [[-0.000030, 0.000015], [-0.000029, 0.000014]]
        trip = {"units": "kilometers", "status": 0, "summary": {"length": 0.001, "time": 1},
                "legs": [{"shape": "]z@@A", "maneuvers": [{"instruction": "Continúe."}]}]}
        line, details = summarize_route(trip, points)
        self.assertEqual(points, line)
        self.assertEqual([0.0, 0.0], details["endpoint_snap_m"])
        self.assertEqual(1, details["distance_m"])
        self.assertEqual(1, details["duration_s"])
        self.assertEqual(["Continúe."], details["instructions"])
        self.assertEqual("pedestrian", route_request(points)["costing"])

    def test_locate_uses_nearest_nonfiltered_edge(self):
        origin = [-98.6848, 19.98]
        locate = [{
            "edges": [
                {"correlated_lon": -98.6847, "correlated_lat": 19.98, "way_id": 10},
                {"correlated_lon": origin[0], "correlated_lat": origin[1], "edge_info": {"way_id": 11}},
                {},
            ],
            "filtered_edges": [{"way_id": 12}],
        }]
        self.assertEqual([{"osm_way_id": 11, "coordinate": origin, "distance_m": 0.0}],
                         nearest_correlations(locate, [origin]))


if __name__ == "__main__":
    unittest.main()
