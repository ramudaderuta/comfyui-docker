#!/bin/sh
set -eu

node_venv=/run/node-venv
base_manifest="$node_venv/.base-manifest"
expected_manifest=$(printf '%s\n%s\n%s\n%s\n' "$(/opt/python/bin/python --version)" "$COMFY_CUDA_IMAGE" "$COMFY_SOURCE_COMMIT" "$(sha256sum /opt/wheels/manifest.sha256 | awk '{print $1}')")

if [ ! -d "$node_venv" ]; then
    mkdir -p "$node_venv"
fi

if [ ! -f "$node_venv/bin/python" ]; then
    /opt/python/bin/python -m venv --system-site-packages "$node_venv"
fi

printf '%s\n' /opt/python/lib/python3.13/site-packages > "$node_venv/lib/python3.13/site-packages/comfyui-base.pth"

if [ -f "$base_manifest" ] && [ "$(cat "$base_manifest")" != "$expected_manifest" ]; then
    echo "The persistent node venv does not match this image. Preserve and recreate /run/node-venv before starting." >&2
    exit 1
fi

printf '%s\n' "$expected_manifest" > "$base_manifest"
exec "$node_venv/bin/python" /opt/comfyui/main.py \
    --listen 0.0.0.0 --port 8188 --enable-manager \
    --database-url sqlite:////run/user/comfyui.db \
    --extra-model-paths-config /config/extra_model_paths.yaml \
    --input-directory /run/input --temp-directory /run/temp \
    --user-directory /run/user --output-directory /output "$@"
