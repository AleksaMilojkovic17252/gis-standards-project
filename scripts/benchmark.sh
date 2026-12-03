#!/usr/bin/env bash
set -euo pipefail

usage="usage: scripts/benchmark.sh complexity | warm1x | warm10x | cold10x | sensitivity | charts | all"

if [ $# -ne 1 ]; then
    echo "$usage" >&2
    exit 2
fi

cd "$(dirname "${BASH_SOURCE[0]}")/.."

host_user="$(id -u):$(id -g)"
models="postgis_points mdb postgis_lsm"
queries="q1 q2 q3 q4 q5 q6 q7"

bench() {
    docker compose run --rm -T --user "$host_user" benchmark python run_benchmark.py "$@"
}

wait_for_database() {
    for attempt in $(seq 60); do
        if docker compose exec -T mobilitydb pg_isready -q -U gis; then
            return 0
        fi
        sleep 2
    done
    echo "database did not come back" >&2
    return 1
}

run_cold10x() {
    for model in $models; do
        bench prepare --database trains --model "$model" --config best
        for query in $queries; do
            docker compose restart mobilitydb >/dev/null
            wait_for_database
            bench cold --database trains --label trains_10x --model "$model" --config best --query "$query"
        done
    done
    docker compose restart mf-api pygeoapi >/dev/null
}

case $1 in
    complexity)
        bench complexity
        ;;
    warm1x)
        bench warm --database trains_1x --label trains_1x
        ;;
    warm10x)
        bench warm --database trains --label trains_10x
        ;;
    cold10x)
        run_cold10x
        ;;
    charts)
        docker compose run --rm -T --no-deps --user "$host_user" benchmark python analyze_sensitivity.py >/dev/null
        docker compose run --rm -T --no-deps --user "$host_user" benchmark python make_charts.py
        ;;
    sensitivity)
        for variant in noise0 noise10 sampling5 bunching chained; do
            bench warm --database "trains_1x_$variant" --label "sensitivity_$variant" --config best
        done
        ;;
    all)
        bench complexity
        bench warm --database trains_1x --label trains_1x
        bench warm --database trains --label trains_10x
        run_cold10x
        ;;
    *)
        echo "$usage" >&2
        exit 2
        ;;
esac
