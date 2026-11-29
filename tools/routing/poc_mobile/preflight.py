"""Inspect the exact Valhalla Mobile publication and the provisional graph."""

import argparse
import hashlib
import io
import json
import os
from pathlib import Path
import shutil
import struct
import subprocess
import tarfile
import tempfile
import xml.etree.ElementTree as ET
from zipfile import BadZipFile, ZipFile


VERSION = "0.6.6"
GROUP = "io.github.rallista"
ARTIFACT = "valhalla-mobile"
GRAPH_SHA256 = "3f64df79e79facf89e0ee6dffd870bcb850d8f2cbf8bf31e651939dce4881358"
ROOT = Path(__file__).resolve().parents[3]


def file_info(path):
    with path.open("rb") as source:
        digest = hashlib.file_digest(source, "sha256").hexdigest()
    return {"file": path.name, "size_bytes": path.stat().st_size, "sha256": digest}


def inspect_graph(path):
    info = file_info(path)
    if info["sha256"] != GRAPH_SHA256:
        raise ValueError(f"SHA-256 inesperado para {path.name}: {info['sha256']}")
    with tarfile.open(path, "r:") as archive:
        names = [member.name for member in archive if member.isfile()]
    tiles = [name for name in names if name.endswith(".gph")]
    if len(tiles) != 3 or "index.bin" not in names:
        raise ValueError("El grafo de referencia debe contener tres tiles e index.bin")
    return {**info, "tiles": tiles, "indexed": True}


def inspect_pom(path):
    root = ET.parse(path).getroot()
    coordinate = {
        key: root.findtext(f"{{*}}{key}")
        for key in ("groupId", "artifactId", "version", "packaging")
    }
    if tuple(coordinate.values()) != (GROUP, ARTIFACT, VERSION, "aar"):
        raise ValueError(f"Coordenadas inesperadas en el POM: {coordinate}")
    dependencies = [
        {
            key: dep.findtext(f"{{*}}{key}", "compile" if key == "scope" else "")
            for key in ("groupId", "artifactId", "version", "scope")
        }
        for dep in root.findall("{*}dependencies/{*}dependency")
    ]
    return {**file_info(path), "coordinate": coordinate, "dependencies": dependencies}


def inspect_elf(path):
    output = subprocess.run(
        ["readelf", "-h", "-lW", "-dW", "-SW", str(path)],
        check=True,
        text=True,
        capture_output=True,
        env={**os.environ, "LC_ALL": "C"},
    ).stdout
    machine = next(
        (line.split(":", 1)[1].strip() for line in output.splitlines()
         if line.strip().startswith("Machine:")),
        None,
    )
    if not machine:
        raise ValueError(f"readelf omitió el campo Machine en {path.name}")
    loads = [
        int(line.split()[-1], 16) for line in output.splitlines()
        if line.split()[:1] == ["LOAD"]
    ]
    if not loads:
        raise ValueError(f"{path.name} no contiene segmentos LOAD")
    return {
        **file_info(path),
        "machine": machine,
        "load_alignments_bytes": loads,
        "elf_16kb": min(loads) >= 16384,
        "debug_sections": [
            line.split("]", 1)[1].split()[0]
            for line in output.splitlines()
            if "]" in line and line.split("]", 1)[1].lstrip().startswith(".debug_")
        ],
        "symbol_table": any(".symtab " in line for line in output.splitlines()),
        "needed": [
            line.split("[", 1)[1].split("]", 1)[0]
            for line in output.splitlines() if "(NEEDED)" in line
        ],
    }


def inspect_aar(path):
    info = file_info(path)
    libraries = {}
    with ZipFile(path) as aar, tempfile.TemporaryDirectory() as temp:
        for name in aar.namelist():
            parts = name.split("/")
            if len(parts) == 3 and parts[0] == "jni" and name.endswith(".so"):
                target = Path(temp) / "library.so"
                with aar.open(name) as source, target.open("wb") as destination:
                    shutil.copyfileobj(source, destination)
                library = inspect_elf(target)
                library["file"] = parts[2]
                libraries.setdefault(parts[1], []).append(library)
        with ZipFile(io.BytesIO(aar.read("classes.jar"))) as classes:
            majors = set()
            for name in classes.namelist():
                if name.endswith(".class"):
                    with classes.open(name) as bytecode:
                        magic, _, major = struct.unpack(">IHH", bytecode.read(8))
                    if magic != 0xCAFEBABE:
                        raise ValueError(f"Cabecera de clase inválida: {name}")
                    majors.add(major)
    if not majors:
        raise ValueError("classes.jar no contiene bytecode")
    return {**info, "classfile_majors": sorted(majors), "jni": libraries}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--graph", type=Path, default=ROOT / "routing/data/graph/tiles.tar")
    parser.add_argument("--aar", type=Path)
    parser.add_argument("--pom", type=Path)
    parser.add_argument("--module", type=Path, help="Published Gradle module metadata, if available")
    args = parser.parse_args()
    if bool(args.aar) != bool(args.pom):
        parser.error("--aar y --pom se deben indicar juntos")
    if args.module and not args.aar:
        parser.error("--module requiere --aar y --pom")
    try:
        report = {
            "graph": inspect_graph(args.graph),
            "artifact_inspected": args.aar is not None,
        }
        failures = []
        if args.aar:
            report["pom"] = inspect_pom(args.pom)
            report["aar"] = inspect_aar(args.aar)
            if args.module:
                published = json.loads(args.module.read_text())
                if published.get("component", {}).get("version") != VERSION:
                    raise ValueError("Versión inesperada en metadatos Gradle")
                checksums = {
                    entry["sha256"]
                    for variant in published["variants"]
                    for entry in variant.get("files", [])
                    if entry["name"] == f"{ARTIFACT}-{VERSION}.aar" and "sha256" in entry
                }
                report["module"] = {
                    **file_info(args.module),
                    "aar_published_sha256": sorted(checksums),
                    "variants": [
                        {key: value for key, value in variant.items() if key != "files"}
                        for variant in published["variants"]
                    ],
                }
                if checksums and checksums != {report["aar"]["sha256"]}:
                    failures.append("El SHA-256 del AAR difiere de los metadatos Gradle")
            arm64 = report["aar"]["jni"].get("arm64-v8a", [])
            if not arm64 or any(lib["machine"] != "AArch64" for lib in arm64):
                failures.append("Falta un conjunto JNI arm64-v8a válido")
            if any(not lib["elf_16kb"] for lib in arm64):
                failures.append("Una biblioteca arm64 no cumple la alineación ELF de 16 KB")
        report["failures"] = failures
    except (OSError, ValueError, KeyError, BadZipFile, ET.ParseError, tarfile.TarError,
            struct.error, subprocess.CalledProcessError) as error:
        message = f"Comprobación interrumpida ({type(error).__name__}): {error}"
        if isinstance(error, subprocess.CalledProcessError) and error.stderr:
            message += f"\nreadelf stderr: {error.stderr.strip()}"
        parser.exit(1, f"{message}\n")
    print(json.dumps(report, indent=2, ensure_ascii=False))
    return int(bool(failures))


if __name__ == "__main__":
    raise SystemExit(main())
