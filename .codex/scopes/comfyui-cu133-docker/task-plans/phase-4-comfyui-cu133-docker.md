---
description: Run end-to-end acceptance, persistence, update, and rollback verification.
---

# Tasks: ComfyUI CUDA 13.3 Docker Phase 4

## Input

- Passing Phase 1-3 evidence, selected checkpoint, and deployment manifests.

## Canonical Architecture / Key Constraints

- Acceptance requires real inference, not just GPU enumeration or an open port.
- Updates select an explicit commit, build a uniquely tagged image, validate it, then switch services while retaining a prior image.
- Git remote changes are separate from runtime deployment and require a clean-worktree/authority check.

## Format

- `[ID] [P?] [Component] Description`
- `[P]` means parallelizable.

## Phase 4: Acceptance and Recovery

Goal: Prove useful ComfyUI operation and make updates/rollback auditable.

Definition of Done: A real workflow succeeds, persistent state survives restart, and the exact procedure to update or revert is recorded with retained artifacts.

Tasks:
- [x] T061 [QA] Execute an end-to-end checkpoint workflow
  - DoD: A selected checkpoint copied from `/data/toshiba-1tb/comfyui_model` to `models/checkpoints/`, its text encoder, sampler, and VAE generate an image in host `output/`; logs show model discovery from `/models` and no unresolved node import failures.
- [x] T062 [QA] Verify restart persistence and rollback inputs
  - DoD: Restart preserves user data, input, output, and approved node source; preserve the former image tag, selected source commit, wheel manifest, Compose/config revision, and node manifest before any update.
- [x] T063 [Infra] Document controlled update and rollback commands
  - DoD: Documentation selects a commit, builds `comfyui-local:<short-sha>-cu133-py313`, runs Phase 1/2 smoke checks before switching, and restores the prior tagged image without altering models or output.
- [x] T064 [Config] Verify the authorized Git remote layout
  - DoD: Record deployment `origin -> ramudaderuta/comfyui-docker` and `src` submodule URL -> `Comfy-Org/ComfyUI`; verify configured URLs before an authorized source update. Do not merge, rebase, commit, or push.

Checkpoint: Scope can close only after all acceptance evidence and residual risks are entered in `4phases-checklist.md`.

## Dependencies & Execution Order

- Phase 4 depends on Phases 1-3.
- T061 and T062 block final deployment acceptance.
- T063 must preserve the passing T061/T062 release metadata.
- T064 is independent of image acceptance and must not modify Git state until its own checks pass.
