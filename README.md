# ASH REQUIEM

A dark-fantasy 2.5D stylish action game built with Godot 4.

Its combat direction combines three pillars:

- **Bastion:** readable spatial combat and an isometric presentation.
- **Devil May Cry:** expressive offense, launchers, juggling, cancels, and style.
- **Onimusha 3:** precision defense, Issen counters, chain executions, and soul absorption.

## Current state

The project is in **P0 — Foundation**. There is no production gameplay code yet. The current priority is to lock the goal, prove risky combat decisions through small spikes, and establish a workflow that prevents long-running AI work from drifting away from the product vision.

## Immutable prototype goal

Build a replayable 5–10 minute Combat Lab vertical slice where one character, one weapon, two normal enemy archetypes, and one elite demonstrate:

1. readable 2.5D battlefield control;
2. satisfying ground and aerial combos;
3. deliberate guard, Perfect Guard, True Issen, Deflect Issen, and Chain Issen decisions;
4. manual soul absorption with combat risk;
5. stable Windows play at the locked performance target;
6. deterministic, debuggable combat behavior.

The prototype is **not** an open world, loot ARPG, RPG campaign, multiplayer game, mobile game, or content-heavy production. Those scopes are locked out until the vertical-slice gate passes.

## Required reading order

Every human contributor and AI agent must start here:

1. `AGENTS.md` or `CLAUDE.md`
2. `docs/INDEX.md`
3. `docs/PROJECT_CHARTER.md`
4. `docs/GAMEPLAY_CONTRACT.md`
5. `docs/ROADMAP.md`
6. `docs/EXECUTION_PROTOCOL.md`
7. `docs/PROJECT_STATUS.json`
8. the active feature specification under `docs/features/`

## Canonical execution loop

> Read plan → select one feature → lock its specification → code → test → review → fix findings → retest → record evidence → mark PASS.

A feature or phase may not be marked `PASS` from intuition, memory, a demo video, or an AI summary. It requires machine-readable status, satisfied acceptance criteria, test evidence, review evidence, and zero unresolved blocking findings.

## Repository policy

- This is a clean project, **not a fork** of the GDQuest demo.
- GDQuest code may be consulted under MIT and selectively reimplemented or imported with attribution. GDQuest art assets are excluded.
- Axis is black-box inspiration only. No code, scenes, animations, assets, or unidentified data may be copied.
- No third-party asset may enter the repository without a manifest row and commercial-use proof.
- The repository currently grants no project-wide reuse license. Third-party materials remain governed by their own licenses.

## Install the versioned hooks

macOS, Linux, or Git Bash:

```bash
bash scripts/install-hooks.sh
```

PowerShell:

```powershell
./scripts/install-hooks.ps1
```

The hooks and CI enforce phase order, evidence requirements, branch and commit conventions, protected-plan changes through ADRs, and asset provenance.

## High-level roadmap

- **P0:** governance, clean Godot bootstrap, provenance, CI, test harness.
- **P1:** disposable camera/targeting, one-hit-feel, and Issen spikes.
- **P2:** production combat core based on accepted spike decisions.
- **P3:** complete and validate ground combat.
- **P4:** complete and validate aerial combat.
- **P5:** add Issen, posture, and soul systems.
- **P6:** add style scoring, feedback, second enemy, and performance polish.
- **P7:** assemble and accept the Combat Lab vertical slice.

See `docs/ROADMAP.md` and `docs/FEATURE_CATALOG.md` for authoritative detail.
