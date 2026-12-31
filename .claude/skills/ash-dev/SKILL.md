---
name: ash-dev
description: The one way to write, test and hand off code in ASH REQUIEM. Use for every feature, fix or tuning task, including when spawning sub-agents, so all agents produce the same style of change.
---

# ash-dev — one house style for every agent

Where things live: `game/README.md`. Scope and non-goals: `AGENTS.md`. Read both before the first edit.

## Workflow (5 steps, no ceremony)

1. **Scope.** State in two lines what the change does and which files it touches. Check `docs/FEATURE_CATALOG.md` for the feature's intent. If it touches a non-goal from `AGENTS.md` and the owner asked for it, proceed; mention it in the handoff. Don't stop to ask.
2. **Implement.** Smallest change that works end to end. Follow the code rules below.
3. **Test.** Add or extend a smoke in `tests/playtest/<topic>_smoke.gd` (or `tests/unit`). Run `python scripts/validate_project.py` and `python scripts/run_smokes.py <topic>`. Run the full `python scripts/run_smokes.py` only for a large feature or a change to `player.gd`, `action_runner.gd`, input, `project.godot` or the save format.
4. **Self-check.** Read your own `git diff` once: stray files, debug prints, drift outside the stated scope.
5. **Deliver.** One commit, `type(scope): imperative summary` (`feat`, `fix`, `tune`, `refactor`, `docs`, `chore`). Update `docs/PROJECT_STATUS.json` only when a feature changes state.

## Code rules (GDScript)

- Tabs for indent. Static types on every var, param and return. `class_name` only for types used across files.
- One owner per file per task. Never edit hub files (`player.gd`, `action_runner.gd`, input, `project.godot`, `tests/test_runner.gd`) unless the task needs it; keep those edits minimal.
- New content goes in its feature folder (`game/weapons/<name>/`, `game/enemy/`, `game/vfx/`...), never at a folder root.
- Tuning numbers live in data/Resources, not inline literals. Combat logic runs on simulation ticks (60/s), uses attack-instance IDs and per-instance hit registries. No global time-scale hitstop.
- Animation, VFX and audio are presentation: they read combat state and never write it.
- Reuse what exists first (`WeaponRegistry`, `ActionRunner`, `ash_ui_theme.gd`, `AudioDirector`). Add an abstraction only when two current callers need it.
- Commit generated `.uid` files. Do not commit `.import` caches, captures or logs.
- Third-party assets or code: allowed only with a known permissive license (see `docs/THIRD_PARTY_POLICY.md`). Unknown license means reject. Add attribution to `THIRD_PARTY_NOTICES.md`.

## Sub-agents

- Give each sub-agent one lane: a feature folder plus its own smoke. Lanes must not share files.
- Brief = goal, file list it may touch, the test to run, this skill by name. Nothing else.
- The parent merges, runs the smokes the merged change calls for (step 3 decides when that is the full suite), and does the single review.

## Review

Default: self-check (step 4) plus green `run_smokes.py`. For combat timing, determinism, input or replay changes, or when the owner asks, run the `ash-review` skill (one pass, BLOCKER-only fixes).

## Handoff (end of every session, 5 lines max)

Done / not done · commit SHA · test result · open problems · next action.
