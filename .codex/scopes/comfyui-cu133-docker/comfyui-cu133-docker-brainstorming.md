---
description: Deployment decisions for the local CUDA 13.3 ComfyUI container.
---

# ComfyUI CUDA 13.3 Docker Brainstorming

## Problem

Deploy the current ComfyUI checkout on the local RTX 5090 using a reproducible Docker image while keeping models, inputs, outputs, user data, and custom-node source on the NVMe data disk.

## Material Ambiguity

The local Torch wheels are CPython 3.13 and CUDA 13.3 builds, but their CUDA shared-library dependencies must be proven inside the selected NVIDIA CUDA 13.3 runtime image. Docker GPU access is now proven; local-Torch image loading remains to be validated.

## User Constraints and Local Assumptions

- The deployment root is `/data/linux-fast/comfyui-docker` on `/dev/nvme1n1p5` (ext4 NVMe).
- CUDA 13.3, `uv 0.11.29`, and CPython 3.13.11 are fixed requirements.
- The wheel snapshot comes from `/home/build/torch/dist`; originals remain untouched.
- `src/` is built into the image from the official ComfyUI submodule at a selected commit and is never mounted over the running application.
- Build-time downloads for CPython and non-local ComfyUI dependencies are authorized; their resolved versions and hashes must be recorded in the release manifest.
- ComfyUI's built-in Manager is enabled with `--enable-manager`; no Manager checkout belongs in `custom_nodes/`.
- Manager uses convenience mode: custom-node source and a constrained node venv persist, but image-owned Python packages remain immutable.

## Options

| Option | Advantages | Disadvantages | Decision |
|---|---|---|---|
| Bind-mount host Python packages into the container | Closely resembles the host filesystem | Couples ABI, absolute paths, libc, and package state to the host; not reproducible | Rejected |
| Reinstall generic PyPI Torch in the image | Simple Dockerfile | Can replace the verified local CUDA 13.3 build | Rejected |
| Copy a hash-verified local wheel snapshot into a pinned CUDA 13.3/Python 3.13 image | Reproducible, portable within this host, and preserves the verified Torch artifact | Requires explicit dependency and GPU validation | Selected |
| Persist a constrained Manager node venv | Convenient third-party node installs without manual package commands | Requires base-manifest checks and constraints to prevent drift | Selected |

## Decision

Use an immutable application image based on an exact NVIDIA CUDA 13.3 Ubuntu 24.04 runtime digest. Install `uv 0.11.29`, CPython 3.13.11, and the hash-recorded local wheel snapshot before ComfyUI and Manager requirements, under core-wheel constraints that prevent resolver replacement. Run Manager through a persistent constrained node venv. Use a maintenance profile for writes to shared models; inference mounts models read-only.

## Decision Summary

| Decision | Selected Approach | Rationale |
|---|---|---|
| Deployment filesystem | `/data/linux-fast/comfyui-docker` | Dedicated ext4 NVMe storage avoids system-disk contention. |
| Runtime identity | CUDA 13.3, uv 0.11.29, CPython 3.13.11, device 0 | Matches the local wheel ABI and RTX 5090 driver runtime. |
| Package provenance | Copied local wheel snapshot plus manifest | Preserves built artifacts without coupling to host `site-packages`. |
| Source provenance | Official ComfyUI `src/` submodule | The deployment repository records an official-source gitlink; its own `origin` is the deployment repository remote. |
| Manager policy | Built-in Manager, constrained persistent node venv | Supports convenient node installs while protecting image-owned core wheels. |
| Model policy | Read-only inference and explicit maintenance profile | Prevents concurrent shared-model writes. |

## Risks and Validation Assumptions

- A CUDA 13.3 image tag must exist and provide every runtime library required by `libtorch_cuda.so`.
- Docker GPU passthrough is proven using the pinned CUDA 13.3 runtime image; local Torch image loading remains a separate release gate.
- Third-party custom nodes are executable code and must be reviewed before installation.
- The CPython 3.9 `xformers` wheel is excluded. FlashAttention and SageAttention are separate, opt-in performance work.

## Handoff

Phase 1 establishes the runtime and wheel contract. Phases 2-4 implement the deployment, validate Manager governance, and run a real model workflow.
