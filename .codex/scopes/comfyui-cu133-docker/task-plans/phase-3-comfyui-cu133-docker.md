---
description: Validate built-in Manager governance and controlled shared-model maintenance.
---

# Tasks: ComfyUI CUDA 13.3 Docker Phase 3

## Input

- Passing Phase 2 image and Compose service.
- `manager_requirements.txt`, `main.py`, and the runtime contracts document.

## Canonical Architecture / Key Constraints

- Use built-in Manager only; do not clone it into `custom_nodes`.
- Convenience mode persists Manager/node dependencies only in a constrained node venv; the image-owned base Python environment remains immutable.
- Third-party node source is executable code and model writes use an explicit maintenance profile.

## Format

- `[ID] [P?] [Component] Description`
- `[P]` means parallelizable.

## Phase 3: Manager and Model Governance

Goal: Make Manager convenient for node installation without allowing it to replace core wheels or weaken the shared model policy.

Definition of Done: Manager loads from its packaged dependency, node-source and node-venv persistence are deliberate and constrained, and a separate model-write workflow cannot silently change inference policy.

Tasks:
- [x] T041 [QA] Verify built-in Manager constrained convenience mode
  - DoD: Startup with `--enable-manager` loads `comfyui_manager==4.2.2`; no Manager clone exists under `custom_nodes`; Manager's installer uses `/run/node-venv/bin/python`; `/config/core-constraints.txt` is inherited by pip and uv; base paths remain image-owned; conflicting Torch/Triton requests fail without modification.
- [x] T042 [Security] Define and test third-party custom-node admission records
  - DoD: Add `config/custom-nodes.lock.yaml` with full commit hashes and requirement hashes plus a report/rebuild helper that captures Manager-selected source and node-venv package changes; verify unreviewed nodes are not treated as base-image dependencies or allowed to execute unreviewed install scripts.
- [x] T043 [Config] Add a maintenance-only model-write Compose profile
  - DoD: The maintenance profile has a distinct service, requires an explicit profile, publishes no port by default, refuses start while inference runs, changes only the model mount to read-write, and leaves default inference at `/models:ro`.

Checkpoint: Record Manager and profile evidence in the phase checklist before installing any production node or model through the service.

## Dependencies & Execution Order

- Phase 3 depends on Phase 2.
- T041 blocks a Manager-mediated T042 validation.
- T043 is independent of T041 but must preserve Phase 2's Compose contracts.
