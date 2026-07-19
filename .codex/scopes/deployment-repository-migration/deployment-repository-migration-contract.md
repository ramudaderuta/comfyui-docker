---
description: Establish a deployment-owned Git repository and pin ComfyUI source as an official upstream submodule.
---

# Deployment Repository Migration Contract

## Context

- Current repo/worktree: `/data/linux-fast/comfyui-docker`.
- Relevant source paths: `src/`, `Dockerfile`, `compose.yml`, `AGENTS.md`, and `.codex/`.
- Relevant existing scope: `.codex/scopes/comfyui-cu133-docker/`.

## Findings

- The active Compose build context is the deployment root and Dockerfile copies `src/` into `/opt/comfyui`; it does not consume `/home/build/ComfyUI` at build or runtime.
- The existing `src/` tree exactly matches official ComfyUI commit `c9602625e445e9ee37d3ac6faf5ea9ec1e0de87e`.
- The deployment root was not a Git repository before this migration. Its models, runtime state, outputs, custom nodes, and wheel binaries are host-owned data, not repository content.

## Outcome

- Done when the deployment root is a Git repository with `origin` set to `https://github.com/ramudaderuta/comfyui-docker.git`, `src/` is an official ComfyUI gitlink pinned at `c9602625`, and operational records live in the deployment repository.
- User-visible/runtime state: the localhost-only service, image tag, persistent data, and source contents remain unchanged.
- Durable knowledge to preserve: CUDA 13.3 deployment scope, wiki, operating rules, build inputs, and the distinction between tracked configuration and untracked host data.

## Goals / Non-goals

Goals:

- Create a deployment-owned Git worktree without rebuilding or restarting the service.
- Migrate `AGENTS.md`, `.codex/wiki/`, and `.codex/scopes/` from `/home/build/ComfyUI`.
- Convert the existing source snapshot into a pinned `https://github.com/Comfy-Org/ComfyUI.git` submodule.
- Add repository documentation and ignore rules suitable for the deployment layout.

Non-goals:

- Delete `/home/build/ComfyUI`, change image contents, or alter Compose runtime configuration.

## Target files / modules

- `.gitignore`, `.gitmodules`, `README.md`, and `AGENTS.md`.
- `.codex/wiki/`, `.codex/scopes/comfyui-cu133-docker/`, and this contract.
- `src/` gitlink at `c9602625e445e9ee37d3ac6faf5ea9ec1e0de87e`.

## Constraints

- The inference service must stay localhost-only, non-root, and uninterrupted.
- Models, output, custom nodes, runtime state, secrets, and wheel binaries must remain untracked and untouched.
- The source submodule must be a fixed commit, not a runtime-moving branch.

## Boundaries

Allowed changes:

- Git metadata, tracked deployment definitions, documentation, ignore rules, and the source directory's Git metadata after equality verification.

Forbidden changes:

- Deleting host-owned data, changing Docker image/service settings, or modifying ComfyUI core files.

## Decision Summary

| Decision | Evidence Source | Evidence Strength | Conflict | Result | Confidence Reason |
| --- | --- | --- | --- | --- | --- |
| Parent repository owns deployment assets; `src/` is a submodule | User direction; `compose.yml:3-10`; `Dockerfile:53` | 5 | resolved | Use `src/` as a gitlink in a new deployment repository | Isolates deployment history from upstream source while retaining a reproducible source pin |
| Source remote | User direction; official remote exposes `c9602625` | 5 | resolved | `https://github.com/Comfy-Org/ComfyUI.git` | The official source is user-selected and contains the validated commit |
| Persistent-data policy | `compose.yml:27-35`; existing deployment scope | 5 | none | Ignore host-owned mutable paths and wheel binaries | Avoids accidental publication of models, generated output, runtime state, and large proprietary artifacts |

## Verification surface

- `git -C src status --short --branch` reports detached `c9602625` with no changes.
- `git ls-files --stage` records `src` with mode `160000` and `.gitmodules` names the official remote.
- `git check-ignore` confirms host-owned paths and `wheels/*.whl` are ignored.
- `docker compose -f compose.yml config --no-interpolate` succeeds; `docker compose -f compose.yml ps` retains the running localhost-only service.
- Scope/wiki hygiene checks and `git diff --check` succeed.

## Escalation triggers

- Stop if the existing source snapshot differs from the requested commit, a submodule initialization would overwrite data, Compose validation fails, or migration would include sensitive/host-owned paths.

## Rollback

- Remove the uncommitted deployment repository metadata only with explicit user approval; no data migration changes delete `/home/build/ComfyUI` or persistent deployment data.

## Open questions

- None.

## Execution log / evidence updates

- 2026-07-20: initialized the deployment Git repository on `main`; copied the operational records from the maintained fork at `167017c8`.
- 2026-07-20: initialized `src/` against official ComfyUI, fetched the requested history, verified a clean equality baseline, and detached at `c9602625`.
- 2026-07-20: configured deployment `origin` as `https://github.com/ramudaderuta/comfyui-docker.git`; the user subsequently authorized the initial commit and push.
- 2026-07-20: passed `git diff --cached --check`, submodule/gitlink validation, ignore probes, wiki lint/doctor/surface checks, and the deployment Compose configuration check. The existing localhost-only `comfyui` service remained up throughout.
- 2026-07-20: committed and pushed the initial deployment repository as `e91371e` on `origin/main`; initialized the local `src` submodule registration and reconfirmed the clean `c9602625` pin.
