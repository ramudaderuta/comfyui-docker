---
description: Scope boundaries and implementation milestones for the local CUDA 13.3 ComfyUI container.
---

# ComfyUI CUDA 13.3 Docker Scope and Milestones

## In Scope

- Dockerfile, Compose files, entrypoint/helper scripts, configuration, and documentation under `/data/linux-fast/comfyui-docker`.
- A hash manifest and selected copy of the local CPython 3.13/CUDA 13.3 Torch wheel set.
- An immutable base ComfyUI image, built from a selected commit of the official ComfyUI `src/` submodule, plus a separately tagged optional Sage3 variant.
- Localhost-only GPU Compose service, persistent runtime directories, built-in Manager convenience mode with a constrained node venv, maintenance model-write profile, verification, and rollback records.
- Git remote assessment and the requested `origin`/`upstream` layout only after confirming the repository is clean and the fork target is correct.

## Out of Scope

- Modifying ComfyUI core source, adding outbound requests to core, changing the NVIDIA driver/CUDA version, or exposing ComfyUI to LAN/public networks.
- Automatic model downloads, automatic output deletion, unguarded Manager virtual environments, or arbitrary third-party CUDA extension compilation.
- Pushing, committing, or changing Git remotes without the user's implementation authorization in a later execution batch.

## Decision Log

| Boundary / Decision | Evidence Source | Evidence Strength | Conflict | Confidence | Confidence Reason | Result |
|---|---|---:|---|---:|---|---|
| Use data NVMe root | `findmnt -T /data/linux-fast` | 5 | None | 5 | Dedicated ext4 NVMe is present and writable by `build` | Accepted |
| Keep source immutable at runtime | User audit; Docker operational practice | 5 | None | 5 | Prevents silent source drift and makes image rollback meaningful | Accepted |
| Do not share host site-packages | Wheel ABI/runtime dependency boundary | 5 | None | 5 | Snapshotting wheels preserves artifacts without filesystem coupling | Accepted |
| Constrained Manager convenience mode | `main.py:97-117`; explicit user choice | 5 | None | 5 | Persistent node dependencies at `/data/linux-fast/comfyui-docker/run/node-venv` improve usability while constraints protect core wheels | Accepted |
| Source submodule and build downloads | User clarification 2026-07-20; deployment migration contract | 5 | Resolved | 5 | The official ComfyUI submodule at a selected commit is the current source; build-time dependency downloads remain authorized with recorded resolution metadata | Accepted; supersedes the previous personal-fork source decision |
| Exclude xformers | Wheel filename is CPython 3.9 | 5 | None | 5 | Incompatible ABI | Accepted |

## Milestones

1. Runtime contract: prove NVIDIA Docker GPU access, identify the immutable CUDA image digest, record wheel hashes, and confirm dynamic dependencies.
2. Reproducible deployment: create the data layout, source snapshot, Dockerfile, Compose profiles, and non-root mount permissions; build and smoke test the image.
3. Runtime governance: enable built-in Manager, validate constrained node-venv installation behavior, and provide a controlled model-maintenance profile.
4. Acceptance and recovery: run a real workflow, preserve release metadata, prove restart persistence, document update/rollback, and review Git remote changes separately.

## Dependencies

- Milestone 1 blocks all image and Compose work.
- Milestone 2 depends on a passing runtime contract.
- Milestone 3 depends on a healthy immutable deployment.
- Milestone 4 depends on the completed base service and Manager policy.

## Exit Criteria

- CUDA 13.3, CPython 3.13.11, local Torch wheels, and RTX 5090 computation pass inside the base container; Sage3 is a separate optional acceptance result.
- Models are absent from image layers and the default inference mount is read-only.
- The service is localhost-only, non-root, restartable, and uses persistent input/output/user/custom-node directories.
- A selected checkpoint produces an image and state persists across a restart.
- The previous image, source commit, wheel manifest, compose/config files, and custom-node manifest are retained for rollback.

## Escalation Triggers

- The exact CUDA 13.3 runtime image cannot satisfy the wheel's dynamic-library dependencies.
- GPU passthrough requires an unapproved driver, Docker daemon, or privileged host configuration change.
- A requested custom node requires replacing Torch/Triton, broad host mounts, or unsupported compiler/toolchain changes.
- The personal fork, intended branch, or remote authority conflicts with the requested Git layout.
