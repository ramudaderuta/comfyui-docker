---
description: Execution and verification checklist for the ComfyUI CUDA 13.3 Docker deployment.
---

# Phases Checklist: ComfyUI CUDA 13.3 Docker Deployment

## Input

- `README.md`, `requirements.txt`, `manager_requirements.txt`, `main.py`, and `extra_model_paths.yaml.example`.
- All documents in `.codex/scopes/comfyui-cu133-docker/`.
- The local wheel source `/home/build/torch/dist` and host GPU/Docker observations recorded in implementation research notes.

## Global Status Board

| Phase | Status | Completion | Health | Blockers |
|---|---|---:|---|---|
| [Phase 1](phase-1-comfyui-cu133-docker.md) | Complete | 100% | Base and Sage3 GPU contracts validated | None |
| [Phase 2](phase-2-comfyui-cu133-docker.md) | Complete | 100% | Localhost service and persistent runtime validated | None |
| [Phase 3](phase-3-comfyui-cu133-docker.md) | Complete | 100% | Manager overlay and maintenance guard validated | None |
| [Phase 4](phase-4-comfyui-cu133-docker.md) | Complete | 100% | Real Krea2 workflow produced output | None |

## Execution Records

### Historical Scope Creation: 2026-07-19 (superseded by Phase 1 record below)

- Completed tasks: Created the phased deployment contract only.
- Evidence: `/data/linux-fast` is ext4 NVMe and writable by `build`; the deployment directory does not yet exist. Local CPython 3.13/CUDA 13.3 wheel hashes were recorded in the research notes.
- Historical issue: `docker info` listed `runc` only; no successful `docker run --gpus` result existed.
- Historical resolution: GPU passthrough was made a release gate and subsequently resolved by the Phase 1 record below.
- Historical checkpoint: Documentation planning completed before deployment artifacts existed.

### Phase 1: 2026-07-19

- Completed tasks: T001 and T002 prerequisites. Installed `nvidia-container-toolkit`, `nvidia-container-toolkit-base`, `libnvidia-container1`, and `libnvidia-container-tools`, all `1.19.1-1`; configured and restarted Docker; pulled and pinned the CUDA 13.3 runtime image.
- Evidence commands: `docker run --rm --gpus device=0 nvidia/cuda:13.3.0-runtime-ubuntu24.04 nvidia-smi -L` passed and reported `GPU 0: NVIDIA GeForce RTX 5090`. Image digest: `sha256:789e629e49401647e22b7054ae9c6c4f6427dba68010ba428deb4cc6b063676e`.
- Issues/blockers: T003-T004 require the ComfyUI base build image and remain incomplete. T005 is an optional Sage3 variant and does not block base release.
- Resolution: Docker now registers the `nvidia` runtime while retaining `runc` as default; no driver or CUDA Toolkit package was changed.
- Checkpoint: In progress.

### Deployment Preparation: 2026-07-19

- Historical tasks: Confirmed `ramudaderuta` as the active GitHub account and used the personal ComfyUI fork for the initial selected source snapshot.
- Current state (2026-07-20): the deployment root has `origin` set to `https://github.com/ramudaderuta/comfyui-docker.git`; `src/` is a pinned gitlink to `https://github.com/Comfy-Org/ComfyUI.git` at `c9602625e445e9ee37d3ac6faf5ea9ec1e0de87e`.
- In progress: Created `/data/linux-fast/comfyui-docker`, copied the selected source snapshot and local wheel inputs, authored the base/Sage3 Docker targets and Compose configuration, and started the base image build. The three approved checkpoints are being copied from `/data/toshiba-1tb/comfyui_model` to `models/checkpoints/` without modifying the source files.
- Pending evidence: Base image ABI, dynamic-library, GPU-operation, and `pip check` gates; Sage3 import/kernel/backend gate; final source-to-destination checkpoint hashes.

### Runtime Dependency Correction: 2026-07-19

- Findings: The local Torch wheel imports `libmkl_intel_lp64.so`, `libmkl_intel_thread.so`, `libmkl_core.so`, `libomp.so.5`, `libcudnn.so.9`, `libcupti.so.13`, and `libcusparseLt.so.0`, but does not declare those runtime libraries in its wheel metadata.
- In progress: Added the required MKL runtime package and loader links under `/opt/python/lib`, plus the exact CUDA 13 runtime packages `cuda-cupti-13-3`, `libcudnn9-cuda-13`, and `libcusparselt0-cuda-13` to the immutable image. The base target is rebuilding; do not treat the earlier image as validated.
- Evidence: `ldd` exposed the unresolved libraries, and a root-only throwaway container progressed from the missing MKL libraries to the missing CUDA libraries after the MKL loader links were added. No service has been started.

### Torch ITT ABI Correction: 2026-07-20

- Findings: After the CUDA and MKL libraries resolved, the local Torch wheel failed while loading `libtorch_cpu.so` because its `iJIT_*` profiler symbols were not supplied by the published runtime dependencies.
- In progress: A minimal no-op ITT profiler ABI shim is compiled during the image build, loaded only through image-local `LD_PRELOAD`, and the build compiler is purged in the same layer. A throwaway GPU container proved that this resolves the import and reports Torch `2.14.0a0.post20260719`, CUDA `13.3`, and RTX 5090 capability `(12, 0)`.
- Pending: Re-run the complete base validation against the rebuilt tagged image before marking any Phase 1 task complete.
- Build correction: The first shim-image build failed before compiling because `LD_PRELOAD` was active during package installation and the CUDA runtime image lacks `libc6-dev`. The runtime preload is now declared only after compilation, and the temporary compile layer installs then purges both `gcc` and `libc6-dev`.

### Final Acceptance: 2026-07-20

- Base image validation passed: all five wheel hashes, CPython 3.13.11/`cpython-313`, Torch `2.14.0a0.post20260719`, CUDA 13.3, RTX 5090 capability `(12, 0)`, CUDA matrix multiplication, CUDA convolution, dynamic-library checks, and `pip check`.
- Sage3 validation passed: `sageattn3_blackwell` processed BF16 Q/K/V tensors of shape `(1, 4, 128, 64)` on GPU 0, returned the same shape, and ComfyUI registered `sage3`.
- Service validation passed: Compose publishes only `127.0.0.1:8188`; `/system_stats` reports the RTX 5090 and expected Torch version; SQLite migrated successfully at `/run/user/comfyui.db`.
- End-to-end acceptance passed: prompt `641f9f1d-2b73-464c-b886-56235b0d485d` loaded the Krea2 diffusion model, Qwen3VL Krea2 text encoder, and Qwen Image VAE and produced `output/acceptance_00001_.png` (413543 bytes) in 5.90 seconds.
- Model handling: `krea2Raw_v10.safetensors` hashes to `b448edd5218a9a7ba23ed975118a2003be71926f96d596fa5041ba57f72ade66`, not the requested value, so it was not renamed. Diffusion-only Krea2 models reside in `models/diffusion_models`; the supplied text encoder, VAE, and LoRA are in their corresponding model directories and were source/destination hash-verified.

## Final Release Gate

- All four phase checklists have passing evidence.
- The selected source commit, image digest/tag, wheel manifest, Compose/config revision, and custom-node manifest are recorded.
- The prior known-good image and deployment manifest remain available for rollback.
- No model is present in an image layer or Docker build context.
