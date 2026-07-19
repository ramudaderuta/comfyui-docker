---
title: Maintenance Log
type: maintenance-log
status: current
updated: 2026-07-19T17:05:43Z
---

# Maintenance Log

Append-only history for wiki updates caused by scope work, implementation closeout, or knowledge refresh.

## 2026-07-19T17:06:11Z [comfyui-cu133-docker]

- Summary: Recorded the validated CUDA 13.3 Docker deployment, model layout, acceptance workflow, and maintenance constraints.
- Pages: how-to/cuda-13-3-comfyui-docker.md
- Verification: docker compose ps; scripts/validate-base.sh; workflow prompt 641f9f1d-2b73-464c-b886-56235b0d485d
- Residual risk: The current local wheel integration relies on documented image-local ABI compatibility workarounds.

## 2026-07-19T17:20:08Z [deployment-repository-migration]

- Summary: Established the deployment-owned Git repository, migrated the operational records, and converted src to the official ComfyUI submodule pinned at c9602625.
- Pages: none
- Verification: git submodule status --recursive; docker compose -f compose.yml config --no-interpolate
- Residual risk: Initial deployment repository contents are staged only; no commit or push was authorized.

## 2026-07-19T17:21:27Z [deployment-repository-migration]

- Summary: Committed and pushed the initialized deployment repository to origin/main; confirmed the official src submodule is locally initialized and pinned at c9602625.
- Pages: none
- Verification: git status --short --branch; git submodule status --recursive; docker compose -f compose.yml ps
- Residual risk: No runtime configuration or persistent deployment data was changed.

## 2026-07-19T17:30:44Z [comfyui-cu133-docker]

- Summary: Changed the ComfyUI models bind mount to read-write so Manager can download approved models directly to host-owned model category directories.
- Pages: how-to/cuda-13-3-comfyui-docker.md
- Verification: docker compose config --quiet; docker compose up -d --force-recreate comfyui; GET /system_stats
- Residual risk: ComfyUI Manager users can now write data under the host-mounted models directory; verify downloaded model hashes before use.
