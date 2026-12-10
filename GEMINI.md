# Guardian Protocol — Workspace Rules

## Mandatory Documentation Sync
Whenever you add, modify, or remove files, gameplay mechanics, AI models, WebSocket schemas, controls, or build/launch scripts in this repository:
1. Activate and follow the `.agents/skills/keep-docs-updated/SKILL.md` skill.
2. Update `README.md` and `docs/BUILD_FROM_SCRATCH.md` in the **same turn** so a developer can always rebuild the entire project from scratch using the docs alone.
3. Never leave stale file paths, outdated control bindings, or mismatched WebSocket JSON fields in the documentation.

## Git Repository Maintenance
1. Follow `.agents/skills/git-workflow/SKILL.md` for all Git operations (`origin`: `https://github.com/kotresh75/Intel-GFG.git`).
2. Never commit `.venv/`, `tools/`, `ai_server/ov_cache/`, or `game/.godot/`.
3. Always sync documentation before committing changes.

## Roadmap & Target Planning
1. Follow `.agents/skills/roadmap-planning/SKILL.md` and maintain `docs/PLANS.md`.
2. Whenever a planned target is completed or a new future target is agreed upon, update `docs/PLANS.md` in the same turn.
