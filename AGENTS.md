# AGENTS.md — ASH REQUIEM

Entry point for every coding agent (Claude Code, Codex, sub-agents). Working method: `ash-dev` skill. Review: `ash-review` skill (one pass, optional).

## Mission

Build **ASH REQUIEM Combat Lab v1**: a replayable 5–10 minute Windows 2.5D stylish-action vertical slice proving readable spatial combat, ground and aerial offense, precision Issen defense, risky soul absorption, style mastery and deterministic behavior. Goal text: [docs/PROJECT_CHARTER.md](docs/PROJECT_CHARTER.md) (`AR-CLV1`).

Non-goals until the slice is done: campaign/open world, loot/progression, roguelite systems, multiplayer, mobile/web/console, a generic combat framework, final-art production. Ideas outside scope go to [docs/BACKLOG.md](docs/BACKLOG.md). If the owner's prompt asks for one directly, that request is the approval: build it, don't stop to ask. Ask only when the request is ambiguous about scope.

## Docs (read only what the task touches)

| File | Use |
| --- | --- |
| `docs/PROJECT_CHARTER.md`, `docs/GAMEPLAY_CONTRACT.md` | what the game must be |
| `docs/ARCHITECTURE.md` | separation of input / motor / actions / hits / presentation |
| `docs/ROADMAP.md`, `docs/FEATURE_CATALOG.md` | phases and feature intents |
| `docs/PROJECT_STATUS.json` | current phase and feature states |
| `docs/THIRD_PARTY_POLICY.md` | license rules |
| `game/README.md` | where code lives |

If documents disagree, the charter and gameplay contract win, then the architecture doc.

## Rules

- Phase and status in `docs/PROJECT_STATUS.json` are bookkeeping, not gates: never refuse or pause a task because it belongs to another phase. Up to 4 lanes in parallel, each in its own folder and files.
- Default is act, don't ask. The owner's prompt is the approval, with or without "ASAP". Make a sensible choice, note it in the handoff, and keep going.
- Run `python scripts/validate_project.py` and `python scripts/run_smokes.py` before delivering. CI runs the same.
- Test your own work, don't hand it to the owner (owner standing rule, 2026-12-23): play it with a bot in the real mode, render it at the real camera and look at the pictures, and measure before calling it done. Linux results count as the pass (owner decision, same day): don't ask for a Windows rerun, but write "passed on Linux", never "tested on Windows". For taste, send the owner pictures to judge. Ask only for what is left (a physical gamepad, accepting a gate), and never record a bot result as human play.
- Agents commit to local `main` through the orchestrator; only the owner pushes. Commit format: `type(scope): summary`.
- Never rely on chat history: finish with a short handoff (done, SHA, tests, problems, next).
- No GDQuest code or art. Unknown license means reject.

## Orchestration (owner standing rule)

- The main session is always the **orchestrator**; it is helped by up to **4 sub-agents** (Sonnet) at a time, each in its own worktree and its own lane (disjoint files, one smoke each).
- When the owner gives a plan, split it into lanes and start them without asking. Brief = goal, files the lane may own, test to run, `ash-dev` by name, "run `git merge main` first" (worktrees start from stale origin/main).
- The orchestrator merges each lane into local `main`, removes the worktree and branch, runs the full `python scripts/run_smokes.py` once, spawns one read-only reviewer (`ash-review`), rebuilds with `python scripts/build_windows.py`, and reports in Vietnamese. Nobody pushes; the owner pushes.
- Smokes that enter Combat Lab in normal PLAY mode must set `PlaytestSession.intro_seen = true`.
- Scratch output (captures, previews, profiler dumps, temp scripts) goes in `.agent-work/` at the repo root (gitignored, has a `.gdignore`). Use `.agent-work/previews/<topic>/` for images the owner will look at. Never use the system temp or scratchpad folder for files the owner needs: it gets wiped.
