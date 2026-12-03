#!/usr/bin/env bash
set -euo pipefail

usage="usage: scripts/data.sh osm | rail | stations | inca | sta | trains1x | trains10x | obs | variants | all"

if [ $# -ne 1 ]; then
    echo "$usage" >&2
    exit 2
fi

cd "$(dirname "${BASH_SOURCE[0]}")/.."

host_user="$(id -u):$(id -g)"

run_osm() {
    docker compose run --rm osm2pgsql
}

run_rail() {
    docker compose run --rm train-simulator python build_rail_lines.py
}

run_stations() {
    docker compose run --rm --user "$host_user" train-simulator python select_weather_stations.py
}

run_inca() {
    docker run --rm --user "$host_user" \
        -v "$PWD/data:/data" \
        -v "$PWD/data/prepare_inca.py:/scripts/prepare_inca.py:ro" \
        --entrypoint python3 geopython/pygeoapi:0.24.0 -W ignore /scripts/prepare_inca.py
    docker compose restart pygeoapi
}

run_sta() {
    docker compose run --rm sta-loader
}

run_trains1x() {
    docker compose run --rm train-simulator python load_trains.py 1x
}

run_trains10x() {
    docker compose run --rm train-simulator python load_trains.py 10x
}

run_obs() {
    docker compose run --rm train-simulator python copy_observations.py
}

run_variants() {
    for variant in noise0 noise10 sampling5 bunching chained; do
        docker compose run --rm train-simulator python load_trains.py "1x-$variant"
    done
    docker compose run --rm train-simulator python copy_observations.py --variants
}

case $1 in
    osm) run_osm ;;
    rail) run_rail ;;
    stations) run_stations ;;
    inca) run_inca ;;
    sta) run_sta ;;
    trains1x) run_trains1x ;;
    trains10x) run_trains10x ;;
    obs) run_obs ;;
    variants) run_variants ;;
    all)
        run_osm
        run_rail
        run_stations
        run_inca
        run_sta
        run_trains1x
        run_trains10x
        run_obs
        ;;
    *)
        echo "$usage" >&2
        exit 2
        ;;
esac
