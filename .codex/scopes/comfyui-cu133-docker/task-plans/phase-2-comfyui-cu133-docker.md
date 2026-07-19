---
description: Build the immutable local ComfyUI image and localhost-only Compose service.
---

# Tasks: ComfyUI CUDA 13.3 Docker Phase 2

## Input

- Phase 1 evidence and all canonical scope documents.
- `/data/linux-fast/comfyui-docker` deployment root.

## Canonical Architecture / Key Constraints

- Source and dependencies are immutable image inputs; models and runtime data are bind mounts.
- Default model mount is read-only; application source is never a runtime mount.
- Run as a non-root UID/GID without broad permission modes.

## Format

- `[ID] [P?] [Component] Description`
- `[P]` means parallelizable.

## Phase 2: Immutable Deployment

Goal: Build and start the baseline ComfyUI service with the selected source commit and local wheel snapshot.

Definition of Done: The service runs locally with the intended data layout, immutable dependency contract, and non-root bind-mount permissions.

Tasks:
- [x] T021 [Infra] Create the deployment layout and snapshot build inputs
  - DoD: Create `/data/linux-fast/comfyui-docker/{src,wheels,config,models,custom_nodes,run/input,run/temp,run/user,run/node-venv,output}`; copy, do not move, selected wheels from `/home/build/torch/dist`; source is pinned to a recorded official ComfyUI submodule commit; record hashes for build-downloaded non-local dependencies.
- [x] T022 [Config] Author Dockerfile, constraints, Docker ignore rules, and entrypoint
  - DoD: Dockerfile uses the Phase 1 CUDA digest in `FROM`, installs pinned `uv 0.11.29` and CPython 3.13.11 at `/opt/python`, has a base target plus an optional `-sage3` target that installs the local SageAttention3 wheel, installs primary wheels before ComfyUI/Manager requirements, constrains Torch-family resolution, emits image labels, and `.dockerignore` excludes models, output, runtime data, node source, Git metadata, and secrets.
- [x] T023 [Config] Author default Compose service and model-path configuration
  - DoD: `compose.yml` uses device 0, `compute,utility`, `127.0.0.1:8188:8188`, non-root user mapping, no privileged/host-network/Docker-socket mounts, read-only config/models, persistent `run/node-venv`, and container-only model paths in `config/extra_model_paths.yaml`.
- [x] T024 [QA] Build and validate the base image and service
  - DoD: Final image reports expected Python/Torch/CUDA values, passes `pip check`, starts without restart loops, responds locally, and can write only to intended persistent directories.

Checkpoint: Phase 2 must record the image tag, source commit, wheel manifest hash, and successful localhost service check before Phase 3.

## Dependencies & Execution Order

- Phase 2 depends on Phase 1.
- T021 blocks T022-T024.
- T022 and T023 may proceed in parallel after T021 if their build-context assumptions remain aligned.
