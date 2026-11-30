"""Publish a lab-only package from the unchanged bundled reference graph."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import tempfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path, help="routing_offline directory from prepare.py")
    parser.add_argument("output", type=Path, help="new directory served by the lab")
    parser.add_argument("--version", type=int, required=True)
    parser.add_argument("--lab-private-key", type=Path, required=True)
    args = parser.parse_args()
    if not 2 <= args.version <= 2147483647:
        parser.error("version must be between 2 and 2147483647")
    bundle = args.bundle.resolve()
    output = args.output.resolve()
    key = args.lab_private_key.resolve()
    if key.is_relative_to(output.parent):
        parser.error("keep the private key outside the directory served by the lab")

    manifest = json.loads((bundle / "manifest.json").read_bytes())
    if manifest["key_id"] != "apk" or manifest["version"] != 1:
        parser.error("expected the bundled manifest")
    tiles = bundle / "tiles.tar"
    with tiles.open("rb") as source:
        digest = hashlib.file_digest(source, "sha256").hexdigest()
    if tiles.stat().st_size != manifest["artifact"]["size"] or digest != manifest["artifact"]["sha256"]:
        parser.error("bundled graph integrity check failed")

    manifest.update(version=args.version, key_id="lab")
    if output.exists():
        parser.error("output already exists")
    with tempfile.TemporaryDirectory(dir=output.parent) as temp:
        staging = Path(temp) / "package"
        staging.mkdir()
        path = staging / "manifest.json"
        path.write_bytes((json.dumps(manifest, indent=2, allow_nan=False) + "\n").encode("utf-8"))
        subprocess.run(
            ["openssl", "dgst", "-sha256", "-sign", str(key), "-out", str(staging / "manifest.sig"), str(path)],
            check=True,
        )
        shutil.copyfile(tiles, staging / "tiles.tar")
        staging.rename(output)


if __name__ == "__main__":
    main()
