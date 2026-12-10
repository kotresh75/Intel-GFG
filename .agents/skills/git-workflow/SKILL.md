---
name: git-workflow
description: >-
  Use this skill whenever committing, branching, or pushing changes in
  Guardian Protocol to GitHub (origin: https://github.com/kotresh75/Intel-GFG.git).
  Ensures .venv, tools/godot4, ov_cache, and Godot .godot cache are never committed,
  documentation is synced first, and commit messages are clear.
---

# Git Maintenance Workflow

1. **Sync Docs First:** Ensure `README.md` and `docs/BUILD_FROM_SCRATCH.md` are up to date (per `GEMINI.md` and `keep-docs-updated`).
2. **Verify Clean Staging:** Run `git status` and confirm `.venv/`, `tools/`, `ai_server/ov_cache/`, and `game/.godot/` are ignored by `.gitignore`.
3. **Verify Before Commit:** Run `.venv/bin/python ai_server/build_models.py` or Godot headless check if code changed.
4. **Commit & Push:**
   - Stage changes: `git add .`
   - Commit with a concise conventional message (e.g. `feat: ...`, `docs: ...`, `fix: ...`).
   - Push to remote `origin` (`https://github.com/kotresh75/Intel-GFG.git`) on `main` when requested.
