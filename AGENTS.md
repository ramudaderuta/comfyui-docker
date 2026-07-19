# ComfyUI Docker Deployment Maintenance Guide

This repository owns the operational deployment rooted at
`/data/linux-fast/comfyui-docker`. It contains deployment configuration,
operational records, and a pinned `src/` Git submodule for ComfyUI core. Prefer
configuration, documentation, validation, and deliberate source updates; do not
develop ComfyUI features here unless explicitly requested.

## Working Rules

- Inspect `git status --short --branch` before and after changes. Preserve
  unrelated local work.
- Do not modify ComfyUI core, frontend, node implementations, model code, or
  dependency pins for speculative fixes. Keep deployment changes outside `src/`
  where possible.
- Do not add outbound network behavior, telemetry, tracking, update checks, or
  remote configuration to ComfyUI.
- Do not commit, push, merge, rebase, create pull requests, or change remotes
  unless the user explicitly asks.

## Deployment Operations

- The active local deployment root is `/data/linux-fast/comfyui-docker`; verify
  its mount and current Compose state before maintenance.
- Models are host-owned data. Copy approved files into the matching model
  category, verify source and destination hashes, and never bake models into an
  image layer. Do not rename a model unless its hash matches the requested
  value.
- Keep the inference service localhost-only. Do not expose ports, mount Docker
  sockets, use privileged containers, or weaken container security without
  explicit approval.
- Keep GPU, Python ABI, Torch/CUDA, service startup, and a real workflow output
  as release gates. Record operational evidence in the active `.codex` scope.
- Clean only demonstrably unused Docker cache, dangling images, and temporary
  files. Never remove active images, containers, volumes, models, output, or
  persistent runtime data without explicit approval.

## Source, Git, and Scope Records

- Treat this repository's `origin` as the deployment repository. `src/` is the
  pinned `https://github.com/Comfy-Org/ComfyUI.git` submodule; update it only by
  selecting and validating a specific commit, then recording the gitlink change
  in this repository. Do not follow a moving source branch at runtime.
- Verify remotes and the active GitHub account before authorized pushes.
- Keep deployment scope records under `.codex/scopes/`. Archive a completed
  scope only when the user requests archival.
- Read `.codex/wiki/` for durable operational knowledge before changing an
  existing deployment; update it after material maintenance work.
