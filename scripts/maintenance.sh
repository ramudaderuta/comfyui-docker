#!/bin/sh
set -eu

if docker compose -f compose.yml ps --status running --services | grep -qx comfyui; then
    echo "Stop the inference service before starting model maintenance." >&2
    exit 1
fi

exec docker compose -f compose.yml -f compose.maintenance.yml --profile maintenance run --rm model-maintenance "$@"
