---
description: Establish the CUDA 13.3, Python 3.13, wheel, and Docker GPU runtime contract.
---

# Tasks: ComfyUI CUDA 13.3 Docker Phase 1

## Input

- `.codex/scopes/comfyui-cu133-docker/comfyui-cu133-docker-implementation-research-notes.md`
- `/home/build/torch/dist/`, host `nvidia-smi`, Docker runtime configuration, and the selected NVIDIA CUDA 13.3 image.

## Canonical Architecture / Key Constraints

- CUDA 13.3, `uv 0.11.29`, and CPython 3.13.11 are fixed.
- Use the local wheel set; never mount host Python packages into the container.
- Do not alter the driver, CUDA host installation, or Docker daemon without explicit approval.

## Format

- `[ID] [P?] [Component] Description`
- `[P]` means parallelizable.

## Phase 1: Runtime Contract

Goal: Prove that an exact CUDA 13.3 runtime image can execute the local CPython 3.13 Torch build on GPU 0.

Definition of Done: The selected image digest, exact Python source/ABI, wheel manifest, dynamic dependencies, Docker GPU access, and real RTX 5090 base operation are all recorded with passing output. Sage3 is a separate optional result.

Tasks:
- [x] T001 [Infra] Verify NVIDIA Container Toolkit and device-0 access
  - DoD: `docker run --rm --gpus device=0 <selected-image> nvidia-smi -L` succeeds and shows only the RTX 5090; any required privileged configuration change is separately approved and recorded.
- [x] T002 [Config] Select and pin the CUDA 13.3 Ubuntu 24.04 runtime image
  - DoD: Record `nvidia/cuda:13.3.0-runtime-ubuntu24.04@sha256:789e629e49401647e22b7054ae9c6c4f6427dba68010ba428deb4cc6b063676e` in the deployment manifest; no floating image tag is used.
- [x] T003 [QA] Create a wheel manifest and inspect ELF dependencies
  - DoD: SHA-256 values for the four primary wheels and `requirements-runtime.txt` are copied to `wheels/manifest.sha256`; `ldd` results for `libtorch_cuda.so` and `libc10_cuda.so` identify no unresolved libraries in the selected image.
- [x] T004 [QA] Prove Python/Torch/GPU compatibility in the selected image
  - DoD: `/opt/python/bin/python3.13` reports 3.13.11 and `cpython-313`; local Torch reports the expected version and CUDA 13.3; device name/capability/architecture list are recorded; synchronized 2048x2048 CUDA matrix multiplication and a CUDA convolution succeed.
- [x] T005 [QA] Validate the optional local SageAttention3 wheel contract
  - DoD: The `-sage3` target imports `sageattn3_blackwell`, executes compatible FP16/BF16 Q/K/V tensors, confirms ComfyUI registers `sage3`, and proves the actual selected model uses it without fallback before performance claims are made.

Checkpoint: Base image work may proceed after T001-T004 pass. T005 produces a separately tagged optional Sage3 image and does not block base deployment.

## Dependencies & Execution Order

- Phase 1 blocks all later phases.
- T001 and T002 must complete before T003-T004.
- T003 must complete before finalizing dependency installation in Phase 2.
