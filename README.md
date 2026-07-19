# ComfyUI Docker deployment

This repository owns the local CUDA 13.3 ComfyUI deployment at
`/data/linux-fast/comfyui-docker`. The application source is the `src` Git
submodule, pinned by this repository to a reviewed ComfyUI commit. Docker builds
copy that submodule into the image; the running service does not bind-mount
application source.

## Repository layout

- `src/`: pinned `https://github.com/Comfy-Org/ComfyUI.git` submodule.
- `Dockerfile`, `compose.yml`, and `compose.maintenance.yml`: image and service
  definitions.
- `config/` and `scripts/`: tracked deployment configuration and operational
  helpers.
- `wheels/`: locally provisioned wheel artifacts; only manifests and requirement
  records are tracked.
- `models/`, `custom_nodes/`, `run/`, and `output/`: host-owned mutable data and
  intentionally untracked.
- `AGENTS.md` and `.codex/`: operating rules and durable deployment records.

Read [the project wiki](.codex/wiki/index.md) before deployment maintenance; it
is the durable operational-knowledge entry point.

## Source updates

Initialize the source after cloning with `git submodule update --init --recursive`.
Choose and verify an upstream ComfyUI commit in `src/`, then stage the resulting
submodule pointer in this deployment repository before rebuilding an image. Do
not track a moving branch or bind-mount host source into the inference service.
