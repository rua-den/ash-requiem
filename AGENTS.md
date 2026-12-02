# AGENTS.md — ASH REQUIEM Agent Contract

This is the canonical repository instruction for Codex and other coding agents. It applies to the whole repository unless a deeper `AGENTS.md` narrows behavior without weakening these rules.

## 1. Mission lock

Build **ASH REQUIEM Combat Lab v1** only: a replayable 5–10 minute Windows 2.5D stylish-action vertical slice proving readable spatial combat, expressive ground/aerial offense, precision Issen defense, risky manual soul absorption, and deterministic behavior.

Do not expand into a campaign, open world, loot ARPG, roguelite, multiplayer game, mobile/web project, multi-character roster, multi-weapon production, generic combat SDK, or final-art production before `P7` passes and a scope-unlock ADR is accepted.

## 2. Authority order

When instructions conflict, follow:

1. `docs/PROJECT_CHARTER.md`
2. `docs/GAMEPLAY_CONTRACT.md`
3. accepted ADRs under `docs/decisions/`
4. `docs/PLAN_REVIEW.md`
5. `docs/ROADMAP.md` and `docs/FEATURE_CATALOG.md`
6. active feature specification under `docs/features/`
7. `docs/ARCHITECTURE.md`
8. `docs/EXECUTION_PROTOCOL.md`, `docs/TEST_STRATEGY.md`, `docs/REVIEW_PROTOCOL.md`
9. this file and `CLAUDE.md`
10. local implementation preference

Never silently reinterpret a higher-authority document. Propose an ADR.

## 3. Session startup

Before changing files:

1. Determine whether the user requested planning/review or implementation.
2. Read `docs/INDEX.md`.
3. Read the charter, gameplay contract, plan review, current status, roadmap, active feature spec, and referenced ADRs.
4. Run `python scripts/validate_project.py --all`.
5. Confirm dependencies and allowed file scope.
6. State the active feature, acceptance criteria, expected files, test plan, and material risks.

When the user says “plan”, “review”, or “do not code”, do not write gameplay code.

## 4. One active feature

Only one feature may be execution-active by default. Work only on that feature. Do not implement future-phase systems “while already here”, perform unrelated refactors, or introduce generic abstractions without a current acceptance criterion.

Useful but out-of-scope ideas go to `docs/BACKLOG.md`, not code.

## 5. Mandatory loop

`PLANNED → READY → IN_PROGRESS → TESTING → REVIEW → FIXING → TESTING → REVIEW → PASS`

Required flow:

> Read plan → lock the feature spec → implement narrowly → test → review → fix BLOCKER/MAJOR findings → retest → rereview → record evidence → PASS.

Logical state changes are working-state metadata. They are not reasons to push.

## 6. Delivery and Git policy

The owner permits direct pushes to `main`.

- Do not push intermediate `IN_PROGRESS`, `TESTING`, `REVIEW`, or `FIXING` states merely to record progress.
- Work locally; amend or squash noisy commits before delivery.
- Normally push once per completed feature or approved documentation package.
- Prefer one atomic commit. Two local commits in one push are allowed only when evidence must reference the exact tested candidate SHA.
- Run all available checks before push.
- Never create one commit per file or per state transition.
- Commit format: `type(Px-Fyy): imperative summary`.
- If CI fails, inspect it, fix locally, rerun checks, then make the smallest follow-up push.

A session handoff may be written without pushing when work is unfinished.

## 7. PASS rules

A feature may become `PASS` only when:

- every acceptance criterion is satisfied;
- mandatory automated tests pass;
- required manual playtest evidence exists for camera, targeting, timing, readability, or game feel;
- a review report exists;
- no unresolved `BLOCKER` or `MAJOR` finding remains;
- all fixes are retested;
- evidence/status are synchronized;
- governance and project checks pass.

A screenshot, video, verbal claim, or single successful run is not sufficient evidence.

A phase may pass only after all non-deferred features pass and the phase gate report passes.

## 8. Architecture discipline

Follow `docs/ARCHITECTURE.md` and the accepted P1 ADRs.

- Keep input collection, motor, action execution, targeting, animation driving, hit detection, enemy coordination, and presentation separate.
- P1 spike code stays under `spikes/`; production code cannot depend on it.
- P2 grows as a working playable vertical thread, not as a framework-first rewrite.
- Combat timing is time-based, not render-frame-count based.
- Animation presents action state; animation completion does not own combat state.
- Use attack-instance IDs and a per-instance hit registry.
- Do not use global time scale as the final hitstop implementation.
- Do not hide target/timing defects with excessive magnetism, huge windows, or camera cuts.
- Prefer composition and the smallest design required by the active feature.

## 9. Third-party policy

- This repository is not a GDQuest fork.
- GDQuest code may be used only under documented MIT terms; GDQuest art is excluded.
- Axis is black-box inspiration only. Never copy its code, scenes, animations, assets, or unidentified values.
- Unknown or ambiguous license means reject.
- Before adding an external file, update `docs/asset_manifest.csv`, `docs/provenance.md`, and `THIRD_PARTY_NOTICES.md`.

## 10. Testing and review

- Add tests with implementation, not afterward.
- Add a regression test for a bug when technically feasible.
- Automated tests prove invariants; they do not replace human judgment about feel.
- Game-feel claims require repeatable playtest scenarios and recorded observations.
- Review against the feature spec, charter, gameplay contract, ADRs, architecture, scope, and provenance.
- Classify findings as `BLOCKER`, `MAJOR`, `MINOR`, or `NOTE`.
- Builder and reviewer should be separate sessions when possible. Self-review must use a clean-context pass and be labeled `SELF-REVIEW`.

## 11. Stop conditions

Stop and mark `BLOCKED` when:

- a dependency is not `PASS`;
- the request contradicts a protected goal or accepted ADR;
- required material has unclear licensing;
- the acceptance criterion cannot be observed or tested;
- the change requires hidden future-phase work;
- two materially different implementations both satisfy an ambiguous spec.

Do not bypass these conditions with guesses.

## 12. Handoff

At the end of a session report:

- feature ID and state;
- tested commit or current candidate;
- files changed;
- commands/tests and results;
- review findings and fixes;
- known risks/blockers;
- exact next action.

Never claim completion without evidence and never leave the next agent dependent on chat history.
