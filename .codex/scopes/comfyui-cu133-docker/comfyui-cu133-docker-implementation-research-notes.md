---
description: Evidence and implementation decisions for the local CUDA 13.3 ComfyUI container.
---

# ComfyUI CUDA 13.3 Docker Implementation Research Notes

## Problem Statement and Current Baseline

- `README.md:226-304` supports Python 3.13, local dependency installation, and current Torch releases.
- `requirements.txt:4-7` requests unpinned `torch`, `torchvision`, and `torchaudio`; the image must constrain those names to preserve local artifacts.
- `manager_requirements.txt:1` pins `comfyui_manager==4.2.2`; `main.py:97-117` loads it only with `--enable-manager`.
- `extra_model_paths.yaml.example:6-40` supports the model categories needed under a single `/models` mount.
- `/home/build/torch/dist` contains CPython 3.13 local wheels: Torch `2.14.0a0.post20260719`, TorchVision `0.29.0a0.post20260719`, TorchAudio `2.11.0a0.post20260719`, and PyTorch Triton `3.8.0+git694c0c3b.post20260719`.
- Torch reports CUDA `13.3`; the host driver is `610.43.02`, reports CUDA UMD `13.3`, and the host GPU is an RTX 5090.
- `/data/linux-fast` is `/dev/nvme1n1p5`, ext4, and owned by `build:build`; the deployment directory does not yet exist.
- NVIDIA Container Toolkit `1.19.1-1` is installed and Docker now registers `nvidia-container-runtime` without replacing `runc` as the default runtime.
- `nvidia/cuda:13.3.0-runtime-ubuntu24.04@sha256:789e629e49401647e22b7054ae9c6c4f6427dba68010ba428deb4cc6b063676e` successfully receives device 0 and reports the RTX 5090 with driver `610.43.02`.
- `/home/build/torch/build.sh:625-658` stages the local official `sageattention3_blackwell` source, applies its compatibility patch, and builds `sageattn3-1.0.0-cp313-cp313-linux_x86_64.whl`. `comfy/ldm/modules/attention.py:36-41` imports that exact package and registers the `sage3` backend when present.
- The source snapshot was re-homed on 2026-07-20 as the official ComfyUI `src/` submodule at `c9602625e445e9ee37d3ac6faf5ea9ec1e0de87e`; the deployment repository remote is `https://github.com/ramudaderuta/comfyui-docker.git`.
- Build-time downloads for CPython and non-local dependencies are authorized. The approved test-model source is `/data/toshiba-1tb/comfyui_model`; its three checkpoint files are copied, never moved, into the deployment's `models/checkpoints/` directory.

## Gap Analysis

The repository has no checked-in Docker deployment files. The target deployment must be created outside the repository without copying models into Docker build context. The local Torch wheel does not bundle the usual CUDA runtime libraries, so the chosen CUDA 13.3 base image and the wheel's ELF dependencies must be checked together. A host `site-packages` bind mount is not a valid substitute because it is not an image dependency contract.

## Candidate Designs and Trade-offs

- Runtime image plus host package mounts: lowest initial copy cost but no reproducible dependency boundary.
- CUDA 13.3 devel image: convenient for arbitrary extension compilation but unnecessarily large for the base inference image.
- CUDA 13.3 runtime image with a staged local wheel snapshot: smallest stable base and preserves the locally verified Torch and SageAttention3 artifacts.
- One mutable node bootstrap on each start: convenient but can make the running environment differ from every image label and can replace Torch/Triton.
- A Manager-backed, commit-pinned node manifest rebuilt into an image: one controlled rebuild command after Manager changes, with stable dependency provenance.

## Decision Roundtable

| Decision | Requirement Clarity | Evidence Strength | Evidence Source | Conflict | User-Intent Confidence | Implementation Confidence | Risk/Reversibility | Confidence Reason | Outcome |
|---|---:|---:|---|---|---:|---:|---:|---|---|
| Deployment root | 5 | 5 | `findmnt -T /data/linux-fast`; user instruction | None | 5 | 5 | 5 | Separate NVMe ext4 volume is confirmed | Use `/data/linux-fast/comfyui-docker` |
| CUDA and Python ABI | 5 | 5 | User instruction; Torch wheel metadata; host CPython/uv inspection | None | 5 | 5 | 4 | Wheel tag matches CPython 3.13.11 and the host toolchain is known | Pin CUDA 13.3, uv 0.11.29, and CPython 3.13.11 |
| Dependency source | 5 | 5 | Wheel hashes; `requirements.txt` | None | 5 | 5 | 4 | A wheel snapshot is repeatable without host-path coupling | Copy selected local wheels into `wheels/` |
| Manager runtime mode | 5 | 4 | `main.py`; explicit user choice | None | 5 | 4 | 4 | Convenience is required without core-wheel drift | Persistent constrained node venv |
| Model write policy | 5 | 4 | User architecture; extra path config | None | 5 | 5 | 5 | Shared model directory needs one writer policy | Read-only inference; maintenance profile writes |
| GPU container readiness | 5 | 5 | Toolkit 1.19.1; CUDA 13.3 container `nvidia-smi -L` | None | 5 | 5 | 4 | Device 0 and RTX 5090 are proven inside the pinned CUDA image | Passed Phase 1 T001/T002 prerequisite |
| SageAttention3 integration | 5 | 5 | Local build script; ComfyUI `attention.py` | Backend dispatch is model-dependent | 5 | 5 | 4 | Local wheel matches ComfyUI's `sageattn3` import contract | Optional `-sage3` image variant with runtime/output gate |
| Custom-node maintenance | 4 | 4 | Manager contract; user preference | Node dependency quality varies | 5 | 4 | 4 | Managed source updates need reproducible dependency capture | Pinned node manifest plus controlled rebuild helper |
| Source submodule and build downloads | 5 | 5 | User clarification; `git ls-remote`; deployment migration contract | Resolved | 5 | 5 | 5 | Official ComfyUI contains the fixed commit and the deployment repository records its gitlink; builds retain resolved dependency metadata | Use the official `src/` submodule; record downloaded dependency resolution |

## Selected Design and Rationale

The image contains exactly one selected ComfyUI source commit, CUDA 13.3 runtime libraries, `uv 0.11.29`, CPython `3.13.11` at `/opt/python`, and an installed wheel snapshot. The container starts as a non-root user and receives GPU device 0 explicitly. Compose bind-mounts `/models`, `/custom_nodes`, `/run`, and `/output`; it does not mount `/home/build`, `/home/build/ComfyUI`, Docker socket, host credentials, or application source. Image labels record source commit and wheel-manifest hash. The base target installs Torch/TorchVision/TorchAudio/Triton only. A second, explicitly tagged `-sage3` target adds the local `sageattn3` wheel after base validation; it never requires an in-image compiler and never blocks base release.

## Test and Validation Strategy

1. Use the pinned CUDA runtime digest and extract/run `ldd` on Torch CUDA libraries inside the target image; resolve only missing CUDA 13.3 packages.
2. Verify Python ABI, `/opt/python/bin/python3.13`, `sys.executable`, `cpython-313`, wheel hashes, final Torch path/version/CUDA version, and `pip check` after all base requirements install.
3. Prove the local Torch build with a real 2048x2048 CUDA matrix multiply, CUDA convolution, device capability, and architecture list on the RTX 5090.
4. For the `-sage3` target, import `sageattn3_blackwell`, run a compatible Q/K/V invocation, confirm the ComfyUI `sage3` backend is registered, and compare output/workflow behavior against PyTorch attention. Do not pass `--use-sage-attention`, which selects the separate `sageattention` v1/v2 backend.
5. Start Compose, verify HTTP and Manager, directory writes, model discovery, constrained persistent node-venv behavior, and a real checkpoint/text encoder/sampler/VAE workflow.

## Risks, Assumptions, and Unresolved Questions

- The pinned CUDA runtime image proves GPU visibility, but its ability to satisfy every local Torch library remains an image-build gate.
- SageAttention3 does not guarantee lossless acceleration for every model; retain PyTorch attention as the baseline and accept `sage3` only with model-specific output checks.
- Third-party node dependencies requiring CUDA compilation remain deferred until the base and Sage3 images pass.
- The user selected Manager convenience mode. It remains safe only if Manager installs through the guarded node venv; the actual Manager installation command must be validated to inherit the pip/uv constraints before production use.
- Automatic model download remains out of scope. The initial checkpoints are copied from `/data/toshiba-1tb/comfyui_model`; additional user-provided models use the same copy-only intake path.
