---
description: Deployment interfaces and compatibility contracts for the local CUDA 13.3 ComfyUI container.
---

# ComfyUI CUDA 13.3 Docker Contracts

## Runtime Contracts

| Boundary | Contract |
|---|---|
| CUDA | The verified host driver is `610.43.02`. The minimum driver remains an NVIDIA compatibility-matrix question; every release must prove device-0 CUDA operations rather than infer compatibility from a version comparison. |
| Python | `uv 0.11.29` installs CPython `3.13.11` into `/opt/python`; `/opt/python/bin/python3.13` and its `cpython-313` cache tag are required. Every local primary wheel must have a matching `cp313` tag. |
| Torch | Install local Torch, TorchVision, TorchAudio, and PyTorch Triton files with recorded SHA-256 values. Resolver constraints forbid replacing these names. |
| Source | Image builds the deployment-recorded commit of the `src/` submodule from `https://github.com/Comfy-Org/ComfyUI.git`. Runtime never bind-mounts source over `/opt/comfyui`. |
| Models | `extra_model_paths.yaml` maps only `/models/...`. Inference Compose mounts `/models:ro`; maintenance Compose changes that one mount to `rw`. |
| Network | Service listens on container `0.0.0.0:8188`; host publishes `127.0.0.1:8188` only. |
| Identity | A non-root runtime UID/GID owns or has explicit access to `run`, `output`, and `custom_nodes`; config is read-only. |

## Persistent Data Schema

| Host path | Container path | Access | Owner |
|---|---|---|---|
| `models/` | `/models` | `ro` inference, `rw` maintenance | Host model administrator |
| `custom_nodes/` | `/custom_nodes` | `rw` only when Manager/node installation is authorized | Runtime user |
| `run/input/` | `/run/input` | `rw` | Runtime user |
| `run/temp/` | `/run/temp` | `rw` | Runtime user |
| `run/user/` | `/run/user` | `rw` | Runtime user |
| `run/node-venv/` | `/run/node-venv` | `rw` | Runtime user |
| `output/` | `/output` | `rw` | Runtime user |
| `config/` | `/config` | `ro` | Deployment administrator |

## Manager Convenience-Mode Contract

- Install `manager_requirements.txt` and start with `--enable-manager`.
- Do not clone `ComfyUI-Manager` into `custom_nodes/`.
- The immutable image contains the base interpreter and ComfyUI dependencies. The entrypoint creates `/run/node-venv` with that exact interpreter and `--system-site-packages` only on its first start.
- ComfyUI runs through `/run/node-venv/bin/python`. Manager may install node dependencies into that persistent venv, never into `/opt/python` or image-owned site-packages.
- `PIP_CONSTRAINT` and `UV_CONSTRAINT` both point to read-only `/config/core-constraints.txt`, which pins local Torch, TorchVision, TorchAudio, PyTorch Triton, and the selected Sage3 policy. A conflicting node dependency must fail rather than replace a core wheel.
- `run/node-venv/.base-manifest` records Python version, base image digest, source commit, and core-wheel manifest hash. The entrypoint refuses a mismatched venv; replacement is an explicit operator action after preserving the old directory.
- Manager changes node source under `custom_nodes/`; a node manifest captures source commit and dependency provenance for replay and troubleshooting.

## Node Manifest Contract

`config/custom-nodes.lock.yaml` is the replayable record. Every node entry contains `name`, `repository`, full 40-character `commit`, nullable `subdirectory`, `requirements_file`, `requirements_sha256`, `needs_cuda_build`, `torch_policy`, `triton_policy`, and `models`. Branch names are not valid commits. The rebuild/report helper compares this file and the node-venv package manifest after each Manager change.

## Error Model and Acceptance Gates

- Missing GPU runtime, incompatible Python ABI, missing CUDA libraries, a replaced core wheel, or a node venv/base-manifest mismatch stops the base release gate.
- A failed checkpoint workflow or persistence test stops deployment acceptance; retain logs and image metadata for diagnosis.
- Sage3 failure blocks only the `-sage3` variant; a passing base image and workflow may be released without it.
- A required privileged change, third-party package replacing Torch/Triton, or a request to expose the service outside localhost requires a separate approval decision.

## Requirement Boundary Notes

- This scope creates host-local deployment artifacts only. It does not modify ComfyUI core or add network behavior to core code.
- CUDA 13.3 is mandatory. A failed CUDA 13.3 validation is a blocker, not a reason to substitute another CUDA release.
- The local wheel snapshot is a fixed deployment input. The original artifacts under `/home/build/torch/dist` are never moved or deleted.
- Dockerfile `FROM` uses the recorded CUDA image digest, not merely its readable tag. The final release manifest also records source commit, build time, image ID, and wheel-manifest hash.
- Git remote changes are deferred until the implementation batch that explicitly performs them; no commit, push, merge, or rebase is included by default.
- Build-time downloads for CPython and non-local ComfyUI dependencies are authorized. The release manifest records their resolved versions and hashes; the four local core wheels remain fixed deployment inputs.
