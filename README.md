# ASH REQUIEM

A dark-fantasy 2.5D stylish action game built with Godot 4.

Its combat direction combines three pillars:

- **Bastion:** readable spatial combat and an isometric presentation.
- **Devil May Cry:** expressive offense, launchers, juggling, cancels, and style.
- **Onimusha 3:** precision defense, Issen counters, chain executions, and soul absorption.

## Current state

The project is in **P0 — Foundation**. There is no Godot or production gameplay code yet. The active work is documentation/governance: finish a feature workflow that prevents long-running Claude/Codex sessions from starting ambiguous work, exceeding scope, or claiming completion without evidence.

## Immutable prototype goal

Build a replayable 5–10 minute Combat Lab vertical slice where one character, one weapon, two normal enemy archetypes, and one elite demonstrate:

1. readable 2.5D battlefield control;
2. satisfying ground and aerial combos;
3. deliberate guard, Perfect Guard, True Issen, Deflect Issen, and Chain Issen decisions;
4. manual soul absorption with combat risk;
5. stable Windows play at the locked performance target;
6. deterministic, debuggable combat behavior.

The prototype is **not** an open world, loot ARPG, RPG campaign, multiplayer game, mobile game, generic combat framework, or content-heavy production. Those scopes remain locked until the vertical-slice gate passes.

## Required reading order

Every contributor and AI agent starts with:

1. `AGENTS.md` or `CLAUDE.md`
2. `docs/INDEX.md`
3. `docs/PROJECT_CHARTER.md`
4. `docs/GAMEPLAY_CONTRACT.md`
5. `docs/PLAN_REVIEW.md`
6. `docs/PROJECT_STATUS.json`
7. `docs/FEATURE_WORKFLOW.md`
8. `docs/ROADMAP.md` and `docs/FEATURE_CATALOG.md`
9. the active feature specification under `docs/features/`
10. referenced accepted ADRs
11. `docs/EXECUTION_PROTOCOL.md`

## Feature gates

Every feature has three mandatory contracts:

- **Definition of Ready:** proves the feature is clear, dependency-safe, testable, and reviewed before code.
- **Scope Contract:** defines outcome, deliverables, allowed/conditional/forbidden paths, non-goals, architecture touch points, and change budget.
- **Definition of Done:** defines all behavior, tests, playtest, review, provenance, evidence, and CI required for PASS.

No implementation starts before READY. No feature passes with an incomplete scope audit, unchecked mandatory DoD item, stale evidence, or open BLOCKER/MAJOR finding.

## Canonical execution loop

> Read plan → verify readiness → lock scope → implement narrowly → freeze candidate → test → review → fix → retest → rereview → audit DoD → record evidence → deliver once → verify CI → PASS.

Logical workflow states are not reasons to push. Work locally and normally push one completed feature or approved documentation package once.

## Repository policy

- This is a clean project, **not a fork** of the GDQuest demo.
- GDQuest code may be consulted under MIT and selectively reimplemented/imported with attribution. GDQuest art is excluded.
- Axis is black-box inspiration only. No code, scenes, animations, assets, or unidentified data may be copied.
- Unknown or ambiguous license means reject.
- No third-party asset enters the repository without manifest/provenance/license proof.
- The repository currently grants no project-wide reuse license. Third-party materials remain governed by their own licenses.

## Install versioned hooks

macOS, Linux, or Git Bash:

```bash
bash scripts/install-hooks.sh
```

PowerShell:

```powershell
./scripts/install-hooks.ps1
```

The hooks and CI enforce phase order, dependency/status rules, evidence requirements, protected-plan changes through ADRs, commit conventions, and asset provenance. Semantic scope and subjective DoD checks remain mandatory manual review gates until machine support exists.

## High-level roadmap

- **P0:** governance, clean Godot bootstrap, conventions, test harness, provenance, CI/export smoke.
- **P1:** disposable camera/targeting, one-hit-feel, animation/motion, and Issen spikes.
- **P2:** production combat core based on accepted spike decisions.
- **P3:** complete and validate ground combat.
- **P4:** complete and validate aerial combat.
- **P5:** add Issen, posture, and soul systems.
- **P6:** add style scoring, feedback, second enemy, and performance polish.
- **P7:** assemble and accept the Combat Lab vertical slice.

See `docs/ROADMAP.md`, `docs/FEATURE_CATALOG.md`, and `docs/FEATURE_WORKFLOW.md` for authoritative detail.
