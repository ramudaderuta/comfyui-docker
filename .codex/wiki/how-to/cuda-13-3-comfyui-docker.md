---
title: CUDA 13.3 ComfyUI Docker deployment
type: how-to
status: current
scope: comfyui-cu133-docker
related_scopes: []
related_files:
  - README.md
  - AGENTS.md
  - .gitmodules
  - Dockerfile
  - compose.yml
  - compose.maintenance.yml
  - config
  - scripts
  - .codex/scopes/comfyui-cu133-docker
source_docs:
  - .codex/scopes/comfyui-cu133-docker/comfyui-cu133-docker-technical-documentation.md
tags:
  - docker
  - cuda-13.3
  - comfyui
  - operations
last_checked: 2026-07-20
updated: 2026-07-20T01:28:00+08:00
---

# CUDA 13.3 ComfyUI Docker deployment

## Operating model

The active deployment is `/data/linux-fast/comfyui-docker`, an independent Git repository with `origin` set to `https://github.com/ramudaderuta/comfyui-docker.git`. It builds a local CUDA 13.3 Ubuntu 24.04 image with CPython 3.13.11 and the fixed local Torch wheel snapshot, then runs ComfyUI through Compose as an unprivileged localhost-only service on `127.0.0.1:8188`. Its `src/` directory is a gitlink to the official `https://github.com/Comfy-Org/ComfyUI.git`, pinned at `c9602625`; source code and models are not runtime image mounts.

## Persistent data and models

`models/`, `custom_nodes/`, `run/`, and `output/` are host-owned. `models/` is mounted read-write so ComfyUI Manager can download approved models directly into its category directories; diffusion-only Krea2 files belong in `models/diffusion_models`, the Qwen3VL text encoder belongs in `models/text_encoders`, the Qwen Image VAE in `models/vae`, and LoRAs in `models/loras`. This grants any user who can access the ComfyUI Manager the ability to write model data to the host-mounted `models/` directory. Verify the SHA-256 value of downloaded or copied model files before relying on them, and do not rename a file when its requested hash does not match.

The node overlay is `run/node-venv`. It receives a `.pth` reference to the immutable image base site-packages and rejects use with a different Python version, CUDA image identity, source commit, or core wheel manifest.

## Release checks

Before considering an image usable, run `scripts/validate-base.sh` against the base image. It verifies the wheel manifest, CPython ABI, Torch CUDA version, CUDA dynamic libraries, a CUDA matrix multiplication and convolution on GPU 0, and `pip check`. Validate Sage3 in the `-sage3` image with BF16 Q/K/V tensors and confirm that ComfyUI registers `sage3`.

Service acceptance requires a successful `GET /system_stats` on localhost and an actual workflow output. The validated Krea2 workflow used `UNETLoader` with a Krea2 diffusion model, `CLIPLoader` type `krea2` with the Qwen3VL encoder, `VAELoader` with the Qwen Image VAE, `KSampler`, `VAEDecode`, and `SaveImage`; it produced `output/acceptance_00001_.png`.

## Operational lessons

The local Torch wheel required runtime CUDA libraries, MKL loader links, and an image-local ITT ABI shim before import succeeded. Sage3 needs a C compiler at runtime because Triton builds its driver module on first use. The deployment image includes only the necessary runtime packages and keeps compilers limited to the Sage3 target.

Use `scripts/maintenance.sh` for model-writing maintenance; it refuses to run while the inference service is active. After final validation, prune unused Docker build cache only; retain active images, containers, models, output, and runtime data.
