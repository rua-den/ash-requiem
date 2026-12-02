# AGENTS.md — ASH REQUIEM Agent Contract

This is the canonical repository instruction file for Codex and other coding agents. It applies to the entire repository unless a deeper `AGENTS.md` explicitly narrows behavior without weakening these rules.

## 1. Mission lock

Build **ASH REQUIEM Combat Lab v1**: a replayable 5–10 minute Windows vertical slice proving readable 2.5D spatial combat, expressive ground/aerial offense, precision Issen defense, risky soul absorption, and stable deterministic behavior.

Do not expand the project into a campaign, open world, loot ARPG, multiplayer game, mobile game, procedural-content project, multi-character roster, or multi-weapon production before `P7` passes and a scope-unlock ADR is accepted.

## 2. Authority order

When instructions conflict, follow this order:

1. `docs/PROJECT_CHARTER.md`
2. `docs/GAMEPLAY_CONTRACT.md`
3. accepted ADRs in `docs/decisions/`
4. `docs/ROADMAP.md` and `docs/FEATURE_CATALOG.md`
5. the active feature specification under `docs/features/`
6. `docs/ARCHITECTURE.md`
7. `docs/EXECUTION_PROTOCOL.md`, `docs/TEST_STRATEGY.md`, and `docs/REVIEW_PROTOCOL.md`
8. this file and `CLAUDE.md`
9. local implementation preference

Never silently reinterpret a higher-authority document. Propose an ADR instead.

## 3. Required startup sequence

Before modifying code or data:

1. Read `docs/INDEX.md`.
2. Read `docs/PROJECT_CHARTER.md` and `docs/GAMEPLAY_CONTRACT.md`.
3. Read `docs/PROJECT_STATUS.json`.
4. Identify the single active feature and its dependencies.
5. Read its feature spec and all accepted ADRs it references.
6. Run `python scripts/validate_project.py --all`.
7. Confirm the feature is `READY`, `IN_PROGRESS`, `TESTING`, `REVIEW`, or `FIXING` and every dependency is `PASS`.
8. State the exact feature ID, acceptance criteria, files expected to change, and tests to run before coding.

If no feature is active, do not choose a later feature opportunistically. Prepare or activate the next dependency-safe feature through the status workflow.

## 4. Mandatory execution loop

Every feature follows this state machine:

`PLANNED → READY → IN_PROGRESS → TESTING → REVIEW → FIXING (if needed) → TESTING → REVIEW → PASS`

`BLOCKED` and `DEFERRED` are exceptional states documented in `docs/EXECUTION_PROTOCOL.md`.

The required work loop is:

> Read plan → lock feature spec → implement only that feature → test → review → fix every blocking finding → retest → rereview → record evidence → mark PASS.

A feature is not done because it looks good, runs once, has a video, or an agent says it is done.

## 5. PASS rules

A feature may become `PASS` only when all of the following are true:

- Every acceptance criterion in its feature spec is checked.
- All mandatory automated tests pass.
- Required manual playtests are recorded when the feature concerns game feel, camera, targeting, readability, or timing.
- A review report exists and has zero unresolved `BLOCKER` or `MAJOR` findings.
- All review fixes have been retested.
- Evidence paths and the verified commit are recorded in `docs/PROJECT_STATUS.json`.
- `python scripts/validate_project.py --all` passes.
- `python scripts/run_checks.py --all` passes when the Godot project exists.

A phase may become `PASS` only after every non-deferred feature in that phase is `PASS` and the phase gate report passes.

## 6. Scope discipline

While working on one feature:

- Do not implement future-phase features “while already here.”
- Do not perform unrelated refactors.
- Do not create generic frameworks without a current acceptance criterion requiring them.
- Do not add content, UI, systems, or dependencies that are not needed by the active feature.
- Do not change protected goals, phase gates, gameplay pillars, camera/targeting/Issen decisions, or licensing policy without an accepted ADR.
- Keep disposable spike code under `spikes/`; production code must not depend on spike code.
- Prefer the smallest change that proves the current requirement and remains testable.

If a useful idea is out of scope, add it to `docs/BACKLOG.md` with rationale. Do not code it.

## 7. Architecture boundaries

Follow `docs/ARCHITECTURE.md`. In particular:

- Input collection, motor, action execution, targeting, animation driving, hit detection, and presentation feedback remain separate responsibilities.
- Combat logic must not depend on a specific model, animation asset, or scene art hierarchy.
- Combat timing is time-based, not render-frame-count based.
- Use attack-instance IDs and a per-attack hit registry.
- Do not use `await animation_finished` as the authoritative combat state machine.
- Do not use global time scale as the production hitstop solution.
- Avoid global singletons for player combat, style, targeting, and enemy coordination unless an accepted ADR proves the need.
- Favor composition over inheritance-heavy or plugin-like abstractions.

## 8. Source and asset policy

- This repository is not a fork of the GDQuest demo.
- GDQuest source code, Godot-generated scenes, and shaders may be used only under the MIT terms recorded in `docs/THIRD_PARTY_POLICY.md`.
- Do not copy GDQuest models, textures, UI art, or other CC-BY-NC-SA assets.
- Axis is black-box reference only. Never copy its code, scenes, animations, assets, or unidentified numeric data.
- No external file enters the repository until `docs/asset_manifest.csv` contains its source, author, license, proof URL, allowed use, and local path.
- Unknown or ambiguous license means **do not use**.
- Preserve required notices in `THIRD_PARTY_NOTICES.md`.

## 9. Testing and review behavior

- Write or update tests with the implementation, not afterward.
- A bug fix requires a regression test when technically feasible.
- Game-feel claims require repeatable playtest scenarios and recorded observations.
- Builder and reviewer should be separate agents or sessions when possible.
- If the same agent reviews its own work, start a clean-context review pass and label the report `SELF-REVIEW`; do not soften findings.
- Review against the feature spec and project contracts, not merely coding style.

## 10. Branches and commits

Preferred branch forms:

- `feature/P3-F01-ground-light-chain`
- `spike/P1-F01-camera-ab`
- `fix/P3-F04-dodge-regression`
- `docs/P0-F01-governance`

Commit format:

`type(Px-Fyy): imperative summary`

Examples:

- `feat(P2-F05): add combat action validation`
- `test(P3-F04): cover dodge invulnerability boundaries`
- `fix(P5-F02): reject Issen during active attack frames`
- `docs(P0-F01): lock execution protocol`

Governance bootstrap commits may use `docs(governance): ...`.

## 11. Stop conditions

Stop implementation and mark the feature `BLOCKED` when:

- a prerequisite is not `PASS`;
- the requested behavior contradicts the charter or an accepted ADR;
- a required asset has unclear licensing;
- test infrastructure cannot observe the acceptance criterion;
- the change would require hidden future-phase work;
- the feature spec is ambiguous enough that two materially different implementations would both appear valid.

Document the blocker and the smallest decision needed. Do not bypass it with assumptions.

## 12. Completion handoff

At the end of every work session, update the feature work log with:

- feature ID and status;
- commit tested;
- files changed;
- tests run and results;
- review findings and fixes;
- remaining risks;
- exact next action.

Never leave a feature marked `IN_PROGRESS` without a clear handoff note.
