---
name: keep-docs-updated
description: >-
  Use this skill whenever code, AI models, Godot scenes/scripts, controls,
  or setup/launch scripts are created or modified in Guardian Protocol so that
  README.md and docs/BUILD_FROM_SCRATCH.md stay 100% accurate and complete.
---

# Keep Documentation Updated

This skill ensures `README.md` and `docs/BUILD_FROM_SCRATCH.md` always reflect the exact current implementation and allow anyone to rebuild the project from scratch.

## Steps

1. **Inspect what changed** in `ai_server/`, `game/`, and root launcher scripts (`run_linux.sh`, `setup_windows.bat`, `launch_windows.bat`).
2. **Update `README.md`** if any of the following changed:
   - Project structure / file tree
   - Controls or gameplay mechanics
   - OpenVINO devices, models, or WebSocket `/infer` JSON schema
   - Linux or Windows setup/launch commands
3. **Update `docs/BUILD_FROM_SCRATCH.md`** if any of the following changed:
   - Step-by-step Python `.venv`, ONNX, or OpenVINO IR model build instructions
   - FastAPI + WebSocket server code or payload format
   - Godot 4 project settings (`project.godot` input map), scene hierarchy, or GDScript module responsibilities
   - Verification commands (headless Godot check, `/health`, and `/infer` WebSocket test)
4. **Verify accuracy**: Confirm every file path, symbol name, command, and keybinding written in the docs matches the actual files in the repository.
