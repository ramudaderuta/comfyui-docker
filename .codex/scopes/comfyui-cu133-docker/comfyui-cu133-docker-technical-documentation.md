---
description: Canonical architecture for the local CUDA 13.3 ComfyUI container deployment.
---

# ComfyUI CUDA 13.3 Docker Technical Documentation

## Canonical Architecture

```text
/data/linux-fast/comfyui-docker
  src/                 official ComfyUI submodule pinned at a selected commit; Docker build input only
  wheels/              hash-verified copies from /home/build/torch/dist
  Dockerfile           CUDA 13.3 runtime + Python 3.13 + immutable base and Sage3 targets
  compose.yml          localhost inference service
  compose.maintenance.yml  explicit writable-model profile
  config/extra_model_paths.yaml  read-only model discovery configuration
  models/              host-owned shared models; read-only for inference
  custom_nodes/        host-owned third-party node source
  run/input/           persistent uploads
  run/temp/            persistent temporary data
  run/user/            persistent ComfyUI user and Manager state
  run/node-venv/       persistent constrained Manager/node dependency environment
  output/              persistent generated media
```

The image contains application source from the official ComfyUI `src/` submodule at its deployment-recorded commit, `uv 0.11.29`, and an immutable CPython `3.13.11` base venv at `/opt/python`. The entrypoint creates or validates an overlay node venv at `/run/node-venv`, which is persisted on the host at `/data/linux-fast/comfyui-docker/run/node-venv`; it starts `main.py` through that overlay so Manager and custom-node installation inherit the same interpreter and constraints. The service uses `--extra-model-paths-config /config/extra_model_paths.yaml`, `/run/input`, `/run/temp`, `/run/user`, and `/output`; Compose publishes only `127.0.0.1:8188`.

## Key Constraints and Non-Goals

- Base image must be an exact NVIDIA CUDA 13.3 Ubuntu 24.04 runtime digest; use a devel stage only for a separately approved compiled extension.
- Python installation is reproducible: use pinned `uv 0.11.29` to install CPython `3.13.11`, then verify `/opt/python/bin/python3.13`, `sys.executable`, and `sys.implementation.cache_tag == "cpython-313"`.
- Install local Torch/TorchVision/TorchAudio/PyTorch Triton before other requirements, then constrain those projects so later resolution cannot replace them.
- Build-time downloads for CPython and non-local dependencies are allowed. Record their resolved versions and hashes in the release manifest.
- Do not use the CPython 3.9 xformers wheel. Do not enable FlashAttention or SageAttention v1/v2 in the base image.
- The optional `-sage3` image target installs the local CPython 3.13 `sageattn3` wheel produced from the local official Blackwell source; no devel image is needed when that artifact passes its runtime test.
- Do not mount application source, host Python installations, Docker socket, home directory, secrets, or cloud mounts into the service.

## Major Decisions and Trade-offs

The container deliberately does not reuse host `site-packages`. It reuses the host's verified build artifacts through copied wheels and a recorded manifest. Manager convenience mode persists node dependencies in `/run/node-venv`, not in the image. Constraints protect core wheels, while a base-manifest mismatch requires an explicit venv refresh after a base-image update.

SageAttention3 is a separate image target rather than a foundation dependency. ComfyUI registers it as `sage3`; its CLI `--use-sage-attention` selects a different `sageattention` package. The Sage3 target therefore validates the registered backend and model output rather than assuming a command-line flag activated it.

## Module Boundaries and Data Flow

- `src/` -> Docker build -> `/opt/comfyui` in an image layer.
- `wheels/` -> Docker build -> installed Python packages in an image layer.
- `/models` -> `extra_model_paths.yaml` -> ComfyUI model discovery. No model may enter the image context.
- `/custom_nodes` -> ComfyUI node loader. Source persists, but dependency changes are recorded and baked during rebuild.
- `/run`, `/output` -> ComfyUI runtime. These are the only mutable standard application paths.
- `/run/node-venv` -> Manager-owned dependency overlay, initialized from `/opt/python` and guarded by `/config/core-constraints.txt` plus `.base-manifest`.
- Maintenance profile changes only `/models` from read-only to read-write; it must not run concurrently with shared-model inference writers.

The initial model source is `/data/toshiba-1tb/comfyui_model`. Its three checkpoint files are copied, never moved, to `models/checkpoints/` before the end-to-end workflow gate.

## Interfaces and Contracts

- Image labels: source full/short commit, CUDA image digest, Python version, and SHA-256 of a wheel manifest.
- Model config: only container paths under `/models`; all standard categories, including `clip`, `clip_vision`, `controlnet`, `upscale_models`, `embeddings`, and VAE variants, are declared explicitly.
- GPU contract: compose targets device `0`, exposes `compute,utility`, and must pass a CUDA matrix multiplication before ComfyUI starts.
- Manager convenience contract: it persists node source in `/custom_nodes` and dependencies in the constrained node venv; a generated commit-pinned node manifest and core constraints prevent ad-hoc runtime Torch/Triton replacement.
- Sage3 contract: the `-sage3` image includes `sageattn3`; it is accepted only after a direct kernel invocation and a ComfyUI backend/output check.
- Missing CUDA-library decision tree: run `ldd` on Torch CUDA libraries in the runtime image; continue if complete, install only exact CUDA 13.3 runtime packages if missing, and use a separate builder stage only for an explicitly approved source-built extension.

## Security and Reliability

- Create a fixed non-root runtime UID/GID that matches the prepared data directories; do not use `chmod 777`.
- Drop unnecessary capabilities, set `no-new-privileges`, omit privileged mode/host networking/Docker socket, and make `/config` read-only.
- Do not enable read-only root filesystem until Manager and required nodes are tested; then evaluate it separately.
- Bind only localhost. A LAN/public service requires a new scope for reverse proxy, authentication, TLS, and firewall decisions.
- Keep a prior image tag and manifest. Do not auto-delete output or models.
- The maintenance profile has a distinct service name and explicit profile, publishes no port by default, and exits before start if the inference service is running. It changes only the model mount from read-only to read-write.

## Test Strategy

- Runtime: image digest, `ldd` checks, Python executable/cache tag, `pip check`, Torch location/version/CUDA, `torch.cuda.get_device_capability(0)`, `torch.cuda.get_arch_list()`, synchronized matrix multiplication, and a CUDA convolution.
- Service: Compose health/startup logs, HTTP response, Manager load, bind-mount write tests, model discovery, and restart persistence.
- End-to-end: one real checkpoint through text encoder, sampler, VAE, and output write.
