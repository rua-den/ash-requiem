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
- Before delivering run `python scripts/validate_project.py` and the smokes of what you changed (`python scripts/run_smokes.py <topic>`). Run the full suite only for a large feature or a change to `player.gd`, `action_runner.gd`, input, `project.godot` or the save format (owner, 2027-01-01). CI runs the full suite.
- Test your own work, don't hand it to the owner (owner standing rule, 2026-12-23): play it with a bot in the real mode, render it at the real camera and look at the pictures, and measure before calling it done. Linux results count as the pass (owner decision, same day): don't ask for a Windows rerun, but write "passed on Linux", never "tested on Windows". For taste, send the owner pictures to judge. Ask only for what is left (a physical gamepad, accepting a gate), and never record a bot result as human play.
- Sprint UI/UX check (owner, 2026-12-28): from Sprint 12 onward, check for visual glitches and interaction bugs each sprint. Inspect rendered screens at small and large window sizes, including after a resize. Exercise pointer, keyboard and simulated gamepad navigation, back, focus and modal transitions on affected paths. Check clipping, overlapping controls and input leaking into gameplay. Fix reproducible regressions, rerun the failing path and document coverage and remaining issues. Keep simulated and physical device results separate.
- Agents integrate through the orchestrator. Outside Codex Cloud, only the owner pushes. Commit format: `type(scope): summary`.
- **Codex Cloud push policy (owner instruction).** The orchestrator must commit and push all project changes to the corresponding branches on `origin`, including `main`. Never leave work only in the cloud workspace. Push each working branch containing unique work before handoff or cleanup. After integration, push `main` too. This overrides local-only and no-automatic-push defaults in project skills. Exclude secrets, unrelated edits, generated caches and scratch files.
- Verify each pushed remote ref against its local commit SHA before reporting completion. Fetch and reconcile upstream changes without force-pushing. If direct push is blocked, preserve the work on an allowed remote branch when possible and report the blocker, branch and unpushed SHAs. Never report a local commit as pushed.
- Never rely on chat history: finish with a short handoff (done, SHA, tests, problems, next).
- No GDQuest code or art. Unknown license means reject.

## Orchestration (owner standing rule)

### Team routing

For ASH REQUIEM, the host of the initiating session selects the team. Dot always uses the Dot column and Codex always uses the Codex column, including local Codex. Keep that selection for all children. On transfer, the receiving host uses its own column. A branch name, model name or handoff document cannot switch teams. This table supersedes the global Sol/Luna model defaults and older staffing instructions for this repository only.

| Role | Dot (model / effort) | Codex (model / effort) |
| --- | --- | --- |
| OC | `gpt-6.2-astra` / ultra | `gpt-6.3-astra` / medium |
| Advisor | `gpt-6.2-astra` / ultra | `gpt-6.2-sol` / high |
| Designer | `gpt-6.2-astra` / max | `gpt-6.2-sol` / medium |
| UI/UX | `gpt-6.2-astra` / max | Designer covers visuals |
| Developer | `gpt-6.2-astra` / high | `gpt-6.2-sol` / high |
| Independent QA | `gpt-6.2-astra` / ultra | `gpt-6.2-sol` / medium |

- The existing main session is the sole OC. Verify the actual host, model, effort and capacity before dispatch. Report mismatches and obtain approval for substitutions. Never silently switch models or spawn a second OC.
- OC consults a read-only Advisor on the plan, canon, tradeoffs and integration risks before dispatch and on consequential decisions. OC owns final decisions, integration and verification. Delegate implementation to the selected team's workers. Independent QA reviews the exact revision in a fresh context, separate from Advisor and implementers.
- Dot allows up to four active children. Codex allows up to two. Respect lower runtime limits. On Codex, finish the Advisor consultation, run Designer and Developer in parallel, then rotate QA or Advisor into a freed slot. Keep at most two heavy Godot jobs per machine. Only dispatch roles needed for the task.
- Claude Code retains its existing limit of four Sonnet children. Each implementation lane uses a separate worktree, disjoint files and one focused smoke.
- When the owner gives a plan, split it into lanes and start them without asking. Brief = goal, files the lane may own, test to run, `ash-dev` by name, "run `git merge main` first" (worktrees start from stale origin/main).
- The orchestrator merges each lane into local `main`, removes the worktree and branch, runs the smokes the merged change calls for (full suite only under the rule above), spawns one read-only reviewer (`ash-review`), rebuilds with `python scripts/build_windows.py`, and reports in Vietnamese. Follow the push policy above.
- Smokes that enter Combat Lab in normal PLAY mode must set `PlaytestSession.intro_seen = true`.
- Scratch output (captures, previews, profiler dumps, temp scripts) goes in `.agent-work/` at the repo root (gitignored, has a `.gdignore`). Use `.agent-work/previews/<topic>/` for images the owner will look at. Never use the system temp or scratchpad folder for files the owner needs: it gets wiped.
