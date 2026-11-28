"""Apply the campus lab settings to the pinned Valhalla defaults."""
import json
import sys

config = json.load(sys.stdin)
config["mjolnir"].update(
    tile_dir="/graph/tiles",
    tile_extract="/graph/tiles.tar",
    concurrency=2,
)
config["mjolnir"]["data_processing"]["use_admin_db"] = False
config["loki"]["actions"] = ["status", "locate", "route", "trace_attributes"]
json.dump(config, sys.stdout, indent=2)
print()
