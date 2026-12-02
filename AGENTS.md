# AGENTS.md — ASH REQUIEM Agent Contract

This is the canonical repository instruction for Codex and other coding agents. It applies to the whole repository unless a deeper `AGENTS.md` narrows behavior without weakening these rules.

## 1. Mission lock

Build **ASH REQUIEM Combat Lab v1** only: a replayable 5–10 minute Windows 2.5D stylish-action vertical slice proving readable spatial combat, expressive ground/aerial offense, precision Issen defense, risky manual soul absorption, style mastery, and deterministic behavior.

Do not expand into a campaign, open world, loot ARPG, roguelite, multiplayer game, mobile/web project, multi-character roster, multi-weapon production, generic combat SDK, or final-art production before `P7` passes and a scope-unlock ADR is accepted.

## 2. Authority order

When instructions conflict, follow:

1. `docs/PROJECT_CHARTER.md`
2. `docs/GAMEPLAY_CONTRACT.md`
3. owner-accepted ADRs under `docs/decisions/`
4. `docs/PLAN_REVIEW.md`
5. `docs/ROADMAP.md` and `docs/FEATURE_CATALOG.md`
6. the active feature specification under `docs/features/`
7. `docs/ARCHITECTURE.md`
8. `docs/FEATURE_WORKFLOW.md`
9. `docs/EXECUTION_PROTOCOL.md`, `docs/TEST_STRATEGY.md`, and `docs/REVIEW_PROTOCOL.md`
10. this file and `CLAUDE.md`
11. local implementation preference

Never silently reinterpret a higher-authority document. Propose an ADR when a protected decision must change.

## 3. Session startup

Before changing files:

1. Determine whether the request is planning/review or implementation.
2. Read `docs/INDEX.md` and all documents required by its session read order.
3. Read the active feature packet: catalog entry, feature spec, status, referenced ADRs, and existing evidence.
4. Run:

```bash
python scripts/validate_project.py --all
```

5. Report the active feature, dependencies, Definition of Ready result, scope contract, expected files, tests, review plan, and material risks.

When the user says “plan”, “review”, “docs first”, or “do not code”, do not write gameplay code.

## 4. No code before READY

Implementation may begin only when the active feature satisfies the Definition of Ready in `docs/FEATURE_WORKFLOW.md`:

- every dependency is `PASS`;
- the feature spec has no unresolved placeholder or contradiction;
- outcome, in-scope behavior, deliverables, explicit non-goals, allowed/conditional/forbidden paths, architecture touch points, tests, playtest, provenance, rollback, and DoD are defined;
- a readiness review has no open `BLOCKER` or `MAJOR`;
- spec and `PROJECT_STATUS.json` both say `READY`.

If any item is missing, remain in planning/review mode.

## 5. One active feature and one scope contract

Only one feature may be execution-active by default. Work only on that feature.

The feature spec is the implementation scope contract. Before editing, restate:

- intended outcome;
- in-scope behavior and deliverables;
- allowed paths;
- conditional paths and their justification rule;
- forbidden paths and explicit non-goals;
- change budget and architecture boundaries;
- required test IDs, playtest scenarios, evidence, and DoD.

Do not implement future-phase systems “while already here”, perform unrelated cleanup, or introduce generic abstractions without a current acceptance criterion. Put useful out-of-scope ideas in `docs/BACKLOG.md`.

Until path-scope validation is machine-enforced, the builder and reviewer must manually compare the complete diff against the feature’s path contract. This is a mandatory gate, not an optional review note.

## 6. Mandatory feature loop

```text
PLANNED
  → spec drafting and readiness review
READY
  → implementation
IN_PROGRESS
  → candidate freeze
TESTING
  → formal implementation review
REVIEW
  → fixes when required
FIXING
  → retest and rereview
REVIEW
  → DoD audit and delivery
PASS
```

Required flow:

> Read plan → verify readiness → lock scope → implement narrowly → freeze candidate → test → review → fix BLOCKER/MAJOR findings → retest → rereview → audit DoD → record evidence → deliver → verify CI → PASS.

Logical state changes are working-state metadata. They are not reasons to push.

## 7. Definition of Done

A feature may become `PASS` only when both the universal DoD and every feature-specific criterion are satisfied.

Universal DoD requires:

- dependencies remain `PASS`;
- intended outcome is demonstrated;
- every in-scope item is complete;
- explicit non-goals and forbidden paths remain absent;
- complete diff passes the scope audit;
- mandatory automated tests pass;
- required manual playtest passes for camera, targeting, timing, readability, enemy behavior, or game feel;
- affected regressions pass;
- architecture and state ownership match the accepted contracts;
- required debug/observability exists;
- required performance evidence exists;
- provenance and notices are complete;
- test and review evidence identify the reviewed candidate;
- zero open `BLOCKER` or `MAJOR` findings remain;
- all fixes are retested and verified;
- spec, evidence, status, and handoff are synchronized;
- governance and all available project checks pass.

Unchecked mandatory checklist items, hidden skipped tests, stale evidence, or an unreviewed diff prevent PASS. A screenshot, video, confident explanation, or one successful run is not sufficient evidence.

## 8. Scope changes during implementation

Classify proposed changes before editing:

- **Clarification:** makes existing accepted behavior more precise without changing output, dependencies, paths, or proof. Update the spec/work log.
- **Minor scope adjustment:** changes implementation detail inside the same outcome and architecture boundary. Update the spec, tests, and review plan before continuing.
- **Material scope change:** changes product behavior, dependency graph, phase boundary, protected architecture, path boundary, proof burden, or non-goal. Stop implementation and obtain an owner-accepted ADR.

Never edit the spec after the fact to make an accidental implementation appear in scope.

## 9. Delivery and Git policy

The owner permits direct pushes to `main`.

- Do not push intermediate `IN_PROGRESS`, `TESTING`, `REVIEW`, or `FIXING` states merely to record progress.
- Work locally; amend or squash noisy commits before delivery.
- Normally push once per completed feature or approved documentation package.
- Prefer one atomic commit. Two local commits in one push are allowed only when evidence must reference the exact tested candidate SHA.
- Run all available checks before push.
- Never create one commit per file or per state transition.
- Commit format: `type(Px-Fyy): imperative summary`.
- If remote CI fails, the claimed PASS is invalid; inspect the logs, move back to `FIXING`, repair locally, rerun checks, and make the smallest follow-up push.

A session handoff may be written without pushing when work is unfinished.

## 10. Architecture discipline

Follow `docs/ARCHITECTURE.md` and accepted P1 ADRs.

- Keep input collection, motor, action execution, targeting, animation driving, hit detection, enemy coordination, and presentation separate.
- P1 spike code stays under `spikes/`; production code cannot depend on it.
- P2 grows as a playable vertical thread, not as a framework-first rewrite.
- Combat timing is time-based, not render-frame-count based.
- Animation presents action state; animation completion does not own combat state.
- Use attack-instance IDs and a per-instance hit registry.
- Do not use global time scale as the final hitstop implementation.
- Do not hide target/timing defects with excessive magnetism, huge windows, or camera cuts.
- Prefer composition and the smallest design required by the active feature.

## 11. Third-party policy

- This repository is not a GDQuest fork.
- GDQuest code may be used only under documented MIT terms; GDQuest art is excluded.
- Axis is black-box inspiration only. Never copy its code, scenes, animations, assets, or unidentified values.
- Unknown or ambiguous license means reject.
- Before adding an external file, update `docs/asset_manifest.csv`, `docs/provenance.md`, and `THIRD_PARTY_NOTICES.md`.

## 12. Testing and review

- Add tests with implementation, not afterward.
- Add a regression test for a bug when technically feasible.
- Automated tests prove invariants; they do not replace human judgment about feel.
- Game-feel claims require repeatable playtest scenarios and recorded observations.
- Review the full diff, not only selected files.
- Review against the feature scope contract and DoD, not against personal preference.
- Classify findings as `BLOCKER`, `MAJOR`, `MINOR`, or `NOTE`.
- Builder and reviewer should be separate sessions when possible. Self-review must use a clean context and be labelled `SELF-REVIEW`.

## 13. Stop conditions

Stop and mark `BLOCKED` when:

- a dependency is not `PASS`;
- Definition of Ready is incomplete;
- the request contradicts a protected goal or accepted ADR;
- required material has unclear licensing;
- an acceptance criterion cannot be observed or tested;
- the change requires hidden future-phase work;
- two materially different implementations both satisfy an ambiguous spec;
- the change would exceed the accepted scope contract without an approved update.

Do not bypass these conditions with guesses.

## 14. Handoff

At session end report:

- feature ID and state;
- Definition of Ready/Done status;
- candidate or tested commit;
- files changed and scope-audit result;
- commands/tests and results;
- review findings and fixes;
- known risks/blockers;
- exact next action.

Never claim completion without evidence and never leave the next agent dependent on chat history.
