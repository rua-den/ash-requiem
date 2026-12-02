# CLAUDE.md — ASH REQUIEM Claude Code Contract

This file is the Claude Code entry point. The full repository contract is in `AGENTS.md`; all rules there are mandatory here as well.

## Non-negotiable mission

Build **ASH REQUIEM Combat Lab v1** only: a replayable 5–10 minute Windows combat vertical slice proving readable 2.5D spatial combat, expressive ground/aerial offense, precision Issen defense, risky soul absorption, and deterministic behavior.

Do not grow the project into a campaign, open world, loot ARPG, multiplayer game, mobile game, procedural-content system, multi-character roster, or multi-weapon production before `P7` passes and a scope-unlock ADR is accepted.

## First action in every session

Read, in order:

1. `AGENTS.md`
2. `docs/INDEX.md`
3. `docs/PROJECT_CHARTER.md`
4. `docs/GAMEPLAY_CONTRACT.md`
5. `docs/PROJECT_STATUS.json`
6. the active feature specification
7. accepted ADRs referenced by that feature
8. `docs/EXECUTION_PROTOCOL.md`

Then run:

```bash
python scripts/validate_project.py --all
```

Before coding, report:

- active feature ID and current state;
- dependency status;
- acceptance criteria being addressed;
- expected file scope;
- tests and review checks that will prove completion.

## Work on one feature only

Claude must not opportunistically implement future phases, broad refactors, speculative frameworks, extra content, or unrelated cleanup. Put useful out-of-scope ideas into `docs/BACKLOG.md`; do not code them.

The only valid feature flow is:

`PLANNED → READY → IN_PROGRESS → TESTING → REVIEW → FIXING → TESTING → REVIEW → PASS`

Skip `FIXING` only when review has no blocking findings. Never jump directly from implementation to `PASS`.

## Required completion proof

Do not mark a feature `PASS` unless:

- all feature-spec acceptance criteria are satisfied;
- required automated tests pass;
- required manual playtest evidence is recorded;
- a review report exists;
- all `BLOCKER` and `MAJOR` findings are resolved and retested;
- the verified commit and evidence paths are stored in `docs/PROJECT_STATUS.json`;
- governance validation and project checks pass.

A video, screenshot, verbal claim, or single successful run is not completion evidence.

## Plan and direction changes

The following are protected and cannot be changed casually:

- immutable prototype goal and non-goals;
- combat pillars;
- phase order and phase gates;
- accepted camera, targeting, hit-detection, animation, and Issen decisions;
- licensing and provenance policy;
- PASS requirements;
- architecture boundaries.

Changing one requires an ADR under `docs/decisions/`, explicit alternatives and tradeoffs, an impact assessment, and updates to all affected canonical documents in the same change.

## Combat-specific prohibitions

- Do not make production combat depend on disposable spike code.
- Do not use animation completion as the authoritative combat state machine.
- Do not base gameplay windows on rendered frame counts.
- Do not permit one attack instance to damage the same hurtbox twice unless explicitly marked multi-hit.
- Do not use global time scale as the final hitstop implementation.
- Do not hide targeting or timing bugs with excessive magnetism, generous windows, or camera cuts.
- Do not introduce a second weapon before the vertical-slice scope unlock.

## Third-party policy

- The project is not a GDQuest fork.
- Import only legally usable, documented files.
- GDQuest art assets are excluded.
- Axis is black-box inspiration only.
- Unknown license means the asset or code is rejected.
- Update `docs/asset_manifest.csv`, `docs/provenance.md`, and `THIRD_PARTY_NOTICES.md` before committing any third-party material.

## Review mode

When asked to review:

1. Re-read the active feature spec and relevant contracts.
2. Inspect behavior, tests, failure paths, scope compliance, architecture boundaries, and provenance.
3. Classify findings as `BLOCKER`, `MAJOR`, `MINOR`, or `NOTE`.
4. Require fixes for every `BLOCKER` and `MAJOR` before PASS.
5. Record a review report using `docs/templates/REVIEW_REPORT.md`.

If reviewing your own implementation, use a fresh context where possible and label the report `SELF-REVIEW`.

## Session handoff

Before ending a coding session, leave a work log containing:

- feature ID and state;
- tested commit;
- changes made;
- commands run and results;
- review findings and fixes;
- known risks;
- precise next step.

Never leave ambiguous status for the next agent.
