#!/usr/bin/env bash
set -euo pipefail

usage="usage: scripts/stack.sh up | down | status"

if [ $# -ne 1 ]; then
    echo "$usage" >&2
    exit 2
fi

cd "$(dirname "${BASH_SOURCE[0]}")/.."

public_port() {
    local port
    port=$(sed -n 's/^PUBLIC_PORT=//p' .env 2>/dev/null)
    echo "${port:-8090}"
}

case $1 in
    up)
        if [ ! -f .env ]; then
            cp .env.example .env
            echo "Created .env from .env.example (change the passwords if you like)."
        fi

        mkdir -p data/processed

        exit_code=0
        docker compose up -d --build --wait --wait-timeout 300 || exit_code=$?
        echo
        docker compose ps
        if [ $exit_code -ne 0 ]; then
            echo
            echo "Some services are not healthy. Check logs with: docker compose logs <service>" >&2
            exit $exit_code
        fi

        port=$(public_port)
        echo
        echo "Stack is up:"
        echo "  Viewer           http://localhost:$port/"
        echo "  SensorThings     http://localhost:$port/sta/FROST-Server/v1.1"
        echo "  pygeoapi         http://localhost:$port/ogc/"
        echo "  Moving Features  http://localhost:$port/mf/"
        ;;
    down)
        docker compose down
        ;;
    status)
        docker compose ps -a
        ;;
    *)
        echo "$usage" >&2
        exit 2
        ;;
esac
