# ASH REQUIEM

A dark-fantasy 2.5D stylish action game built with Godot 4.

Its combat direction combines:

- **Bastion:** readable spatial combat and restrained isometric presentation.
- **Devil May Cry:** expressive offense, launchers, aerial routes, authored cancels, and style.
- **Onimusha 3:** precision defense, True/Deflect/Chain Issen, and deliberate soul absorption.

## Current state

- `P0-F01 — Governance and goal lock`: **PASS**
- `P0-F02 — Clean Godot bootstrap`: **READY**
- Active feature: `P0-F02`
- Godot/gameplay implementation: **not started**

The repository is ready for the first narrow implementation feature. The next legal work is only a clean Godot 4.7.2 bootstrap: project settings, one primitive diagnostic scene, startup smoke, and Windows development export proof. Player, input conventions, combat, camera systems, enemies, animation systems, UI, audio, style, and souls remain prohibited.

## Immutable v1 goal

Build a replayable 5–10 minute Windows Combat Lab vertical slice where one character, one weapon, two normal enemy archetypes, and one elite demonstrate:

1. readable 2.5D battlefield control;
2. satisfying ground and aerial offense;
3. distinct guard, Perfect Guard, True Issen, Deflect Issen, and Chain Issen decisions;
4. manual soul absorption with combat risk;
5. style mastery that rewards variety and precision;
6. deterministic, debuggable combat behavior;
7. stable Windows play at the accepted performance gate.

The prototype is not an open world, campaign, loot ARPG, roguelite, multiplayer game, mobile/web project, multi-character roster, multi-weapon production, generic combat framework, or final-content production.

## Required session read order

1. `AGENTS.md` or `CLAUDE.md`
2. `docs/INDEX.md`
3. `docs/PROJECT_CHARTER.md`
4. `docs/GAMEPLAY_CONTRACT.md`
5. `docs/PLAN_REVIEW.md`
6. `docs/PROJECT_STATUS.json`
7. `docs/FEATURE_WORKFLOW.md`
8. `docs/ROADMAP.md` and `docs/FEATURE_CATALOG.md`
9. the active feature spec
10. referenced accepted ADRs
11. `docs/EXECUTION_PROTOCOL.md`

## Feature gates

Every feature has three contracts:

- **Definition of Ready:** proves the feature is dependency-safe, testable, scoped, and reviewed before implementation.
- **Scope Contract:** defines outcome, deliverables, allowed/conditional/forbidden paths, non-goals, architecture touch points, and change budget.
- **Definition of Done:** defines all required behavior, tests, playtest, review, provenance, evidence, and CI before PASS.

Canonical loop:

> Read plan → verify readiness → lock scope → implement narrowly → freeze candidate → test → review → fix → retest → rereview → audit DoD → deliver once → verify CI → PASS.

Logical workflow states are not reasons to push. Work locally and normally deliver one completed feature or approved documentation package in one batched push.

## Repository policy

- This is a clean project, not a fork of the GDQuest demo.
- GDQuest code may be consulted under MIT and selectively reimplemented or imported with attribution; GDQuest art is excluded.
- Axis is black-box inspiration only. No code, scene, animation, asset, or unidentified data may be copied.
- Unknown or ambiguous license means reject.
- No third-party file enters without manifest, provenance, and license proof.
- The repository currently grants no project-wide reuse license.

## Install versioned hooks

Git Bash, Linux, or macOS:

```bash
bash scripts/install-hooks.sh
```

PowerShell:

```powershell
./scripts/install-hooks.ps1
```

## High-level roadmap

- **P0:** governance, clean Godot bootstrap, conventions, test harness, provenance, CI/export smoke.
- **P1:** disposable camera/targeting, one-hit/animation/motion, and Issen spikes.
- **P2:** production combat core based on accepted spike decisions.
- **P3:** ground combat.
- **P4:** bounded aerial combat.
- **P5:** Issen, posture, and souls.
- **P6:** style, feedback, second enemy, and performance.
- **P7:** complete Combat Lab vertical slice.

See `docs/ROADMAP.md`, `docs/FEATURE_CATALOG.md`, `docs/FEATURE_WORKFLOW.md`, and `docs/features/P0-F02-clean-godot-bootstrap.md`.
