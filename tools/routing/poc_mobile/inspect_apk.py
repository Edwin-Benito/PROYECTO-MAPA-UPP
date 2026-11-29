"""Measure a finished per-ABI APK and inspect its native libraries."""
import argparse
import json
from pathlib import Path
import shutil
import tempfile
from zipfile import ZipFile

from preflight import file_info, inspect_elf


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    parser.add_argument("--baseline", type=Path)
    args = parser.parse_args()
    report = {"apk": file_info(args.apk), "native": {}}
    if args.baseline:
        report["baseline"] = file_info(args.baseline)
        report["increment_bytes"] = report["apk"]["size_bytes"] - report["baseline"]["size_bytes"]
    with ZipFile(args.apk) as apk, tempfile.TemporaryDirectory() as folder:
        for entry in apk.infolist():
            if not entry.filename.startswith("lib/") or not entry.filename.endswith(".so"):
                continue
            target = Path(folder) / "library.so"
            with apk.open(entry) as source, target.open("wb") as destination:
                shutil.copyfileobj(source, destination)
            data = inspect_elf(target)
            data.pop("file")
            report["native"][entry.filename] = {**data, "apk_entry_bytes": entry.compress_size}
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
