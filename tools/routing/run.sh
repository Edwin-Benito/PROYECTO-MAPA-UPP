#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
data=${ROUTING_DATA_DIR:-"$root/routing/data"}
port=${ROUTING_PORT:-8002}
container=${ROUTING_CONTAINER:-potro-valhalla}
image=$(<"$root/routing/valhalla/image")
audit="$root/tools/routing/audit.py"
osm_url=https://download.geofabrik.de/north-america/mexico-latest.osm.pbf

need() {
    command -v "$1" >/dev/null || { echo "Falta $1" >&2; exit 1; }
}
local_dir() {
    mkdir -p -- "$data"
    data=$(cd -- "$data" && pwd)
}
docker_ready() {
    need docker
    local security
    security=$(docker info --format '{{json .SecurityOptions}}')
    docker_user="$(id -u):$(id -g)"
    if [[ "$security" == *name=rootless* ]]; then
        docker_user=0:0  # Root in this namespace maps to the daemon's unprivileged host user.
    fi
}
fresh() {
    if [[ -e "$1" ]]; then
        echo "Ya existe $1. Selecciona otro ROUTING_DATA_DIR para regenerar." >&2
        exit 1
    fi
}

case "${1:-}" in
    bbox) python3 "$audit" bbox ;;
    download)
        need curl
        local_dir
        fresh "$data/mexico.osm.pbf"
        stage=$(mktemp -d "$data/.download.XXXXXX")
        trap 'rm -rf -- "$stage"' EXIT
        curl --fail --location --retry 2 --output "$stage/mexico.osm.pbf" "$osm_url"
        printf 'source=%s\ndownloaded_utc=%s\n' "$osm_url" "$(date -u +%FT%TZ)" \
            > "$stage/source.txt"
        mv -- "$stage/source.txt" "$stage/mexico.osm.pbf" "$data/"
        ;;
    prepare)
        need osmium
        local_dir
        fresh "$data/extract"
        source=${2:-"$data/mexico.osm.pbf"}
        [[ -s "$source" ]] || { echo "Falta el PBF de origen: $source" >&2; exit 1; }
        stage=$(mktemp -d "$data/.extract.XXXXXX")
        trap 'rm -rf -- "$stage"' EXIT
        bbox=$(python3 "$audit" bbox)
        osmium extract -b "$bbox" -s smart -S types=restriction,restriction:foot \
            -o "$stage/upp.osm.pbf" "$source"
        osmium check-refs "$stage/upp.osm.pbf"
        osmium fileinfo -j "$source" > "$stage/source-header.json"
        osmium fileinfo -e -j "$stage/upp.osm.pbf" > "$stage/extract-info.json"
        {
            if [[ "$source" == "$data/mexico.osm.pbf" && -f "$data/source.txt" ]]; then
                cat "$data/source.txt"
            else
                printf 'source_url=%s\nsource_file=%s\n' "${OSM_SOURCE_URL:-no registrada}" "${source##*/}"
            fi
            printf 'prepared_utc=%s\n' "$(date -u +%FT%TZ)"
            osmium --version
            sha256sum "$source"
            (cd "$stage" && sha256sum upp.osm.pbf)
        } > "$stage/provenance.txt"
        osmium cat "$stage/upp.osm.pbf" -o "$stage/upp.osm"
        python3 "$audit" report "$stage/upp.osm" "$stage"
        rm -- "$stage/upp.osm"
        mv -- "$stage" "$data/extract"
        ;;
    install)
        docker_ready
        docker pull "$image"
        ;;
    build)
        docker_ready
        local_dir
        fresh "$data/graph"
        [[ -s "$data/extract/upp.osm.pbf" ]] || { echo "Ejecuta prepare primero." >&2; exit 1; }
        stage=$(mktemp -d "$data/.graph.XXXXXX")
        trap 'rm -rf -- "$stage"' EXIT
        mkdir "$stage/tiles"
        run=(docker run --rm --network none --user "$docker_user"
             --mount "type=bind,source=$stage,target=/graph"
             --mount "type=bind,source=$data/extract,target=/osm,readonly" -w /graph)
        "${run[@]}" --entrypoint valhalla_build_config "$image" |
            python3 "$root/routing/valhalla/configure.py" > "$stage/valhalla.json"
        start=$SECONDS
        "${run[@]}" --entrypoint valhalla_build_tiles "$image" \
            -j 2 -c /graph/valhalla.json /osm/upp.osm.pbf 2>&1 | tee "$stage/build.log"
        tile_seconds=$((SECONDS - start))
        "${run[@]}" --entrypoint valhalla_build_extract "$image" -c /graph/valhalla.json
        python3 - "$data/extract/upp.osm.pbf" "$stage" "$image" "$tile_seconds" <<'PY' > "$stage/metrics.json"
import hashlib
import json
from pathlib import Path
import sys

pbf, stage = map(Path, sys.argv[1:3])
tiles = list((stage / "tiles").rglob("*.gph"))
if not tiles:
    raise SystemExit("Valhalla no produjo archivos .gph")
print(json.dumps({
    "image": sys.argv[3],
    "bbox_wgs84": json.loads((pbf.parent / "coverage.json").read_text())["bbox_wgs84"],
    "pbf_sha256": hashlib.sha256(pbf.read_bytes()).hexdigest(),
    "extract_bytes": pbf.stat().st_size,
    "tile_count": len(tiles),
    "tiles_bytes": sum(tile.stat().st_size for tile in tiles),
    "tar_bytes": (stage / "tiles.tar").stat().st_size,
    "tile_build_seconds": int(sys.argv[4]),
}, indent=2))
PY
        mv -- "$stage" "$data/graph"
        cat "$data/graph/metrics.json"
        ;;
    start)
        docker_ready
        local_dir
        [[ -s "$data/graph/tiles.tar" ]] || { echo "Ejecuta build primero." >&2; exit 1; }
        docker run --rm -d --name "$container" --user "$docker_user" \
            -p "127.0.0.1:$port:8002" \
            --mount "type=bind,source=$data/graph,target=/graph,readonly" \
            --entrypoint valhalla_service "$image" /graph/valhalla.json 2
        ;;
    stop) docker stop "$container" ;;
    test)
        local_dir
        [[ -s "$data/extract/coverage.json" && -s "$data/graph/metrics.json" ]] ||
            { echo "Ejecuta prepare, build y start primero." >&2; exit 1; }
        python3 "$root/tools/routing/probe.py" "$data" "$port"
        ;;
    *)
        echo "Uso: bash tools/routing/run.sh {bbox|download|prepare [archivo.osm.pbf]|install|build|start|test|stop}" >&2
        exit 2
        ;;
esac
