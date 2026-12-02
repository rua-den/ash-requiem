# Execution Protocol — Plan → Code → Test → Review → Fix → PASS

**Status:** protected workflow

This protocol operationalizes the owner's preferred flow and is mandatory for human and AI contributors.

## 1. One active feature

Only one feature may be in `IN_PROGRESS`, `TESTING`, `REVIEW`, or `FIXING` at a time unless the owner explicitly authorizes independent parallel work and the status file records non-overlapping file scopes.

Default behavior is single-feature flow. Parallelism must never cross a shared combat subsystem without an integration plan.

## 2. Feature state machine

```text
PLANNED
  ↓ specification complete + dependencies PASS
READY
  ↓ work begins
IN_PROGRESS
  ↓ implementation scope complete
TESTING
  ↓ required tests pass
REVIEW
  ├─ no blocking findings → PASS
  └─ findings → FIXING → TESTING → REVIEW
```

Exceptional states:

- `BLOCKED`: work cannot proceed because a dependency, decision, tool, legal proof, or testability requirement is missing.
- `DEFERRED`: feature is intentionally removed from the current phase through an accepted ADR. Deferral cannot be used merely to make a phase pass.

Forbidden transitions include:

- `PLANNED → IN_PROGRESS`;
- `READY → PASS`;
- `IN_PROGRESS → PASS`;
- `TESTING → PASS` without review;
- `REVIEW → PASS` with unresolved `BLOCKER` or `MAJOR` findings;
- any later-phase feature starting while a required earlier phase is not `PASS`.

## 3. Step A — Read and select

Before work:

1. Read `AGENTS.md` or `CLAUDE.md`.
2. Read the charter, gameplay contract, roadmap, current status, active feature spec, relevant ADRs, and architecture boundaries.
3. Run governance validation.
4. Confirm every dependency is `PASS`.
5. Confirm the feature is the active feature or formally activate it.
6. Inspect current code and tests before proposing implementation.
7. Restate the feature's purpose, non-goals, acceptance criteria, expected file scope, test plan, and review focus.

Do not begin implementation when the feature spec contains unresolved placeholders or contradictory requirements.

## 4. Step B — Lock the feature specification

Copy `docs/templates/FEATURE_SPEC.md` into `docs/features/<feature-id>-<slug>.md` if it does not already exist.

The spec must define:

- purpose and user-visible outcome;
- dependencies and referenced ADRs;
- in-scope behavior;
- explicit non-goals;
- architecture touch points;
- data and state ownership;
- failure and edge cases;
- debug/observability needs;
- automated test matrix;
- manual playtest script when applicable;
- acceptance checklist;
- allowed file/directory scope;
- rollback strategy;
- work log.

A spec becomes locked for implementation when its status is `READY`. Material scope changes after that point require returning the feature to `READY`, documenting the reason, and reviewing the revised spec before continuing.

## 5. Step C — Implement narrowly

Move the feature to `IN_PROGRESS` and implement only what its acceptance contract requires.

Rules:

- Keep commits coherent and tagged with the feature ID.
- Add tests alongside implementation.
- Preserve debug visibility for stateful combat behavior.
- Record surprising constraints and decisions in the work log.
- Add out-of-scope ideas to `docs/BACKLOG.md`.
- Do not silently modify canonical design documents to match an implementation shortcut.
- Do not import new external material without provenance first.

When implementation reveals a genuine architectural decision not covered by accepted docs, stop and write an ADR instead of burying the decision in code.

## 6. Step D — Test

Move the feature to `TESTING` only when implementation scope is complete enough to test against every criterion.

Run, as applicable:

1. governance validation;
2. unit tests;
3. integration tests;
4. deterministic scenario tests;
5. regression tests;
6. headless import/startup smoke;
7. render-rate or timing matrix;
8. performance checks;
9. manual playtest script;
10. Windows export smoke.

Create `docs/evidence/<feature-id>/test-report.md` from the template and record:

- tested commit;
- environment and engine version;
- exact commands;
- test counts and outcomes;
- manual steps and observations;
- logs/artifacts;
- known limitations;
- failed checks and resulting fixes.

A failing test returns the feature to `IN_PROGRESS` or `FIXING`, depending on whether formal review has begun.

## 7. Step E — Review

Move the feature to `REVIEW` after all mandatory tests pass.

The reviewer must compare the implementation against:

- feature spec;
- charter and gameplay contract;
- accepted ADRs;
- architecture boundaries;
- test strategy;
- third-party policy;
- file-scope and non-goal constraints.

Review must classify findings:

- `BLOCKER`: unsafe, illegal, corrupting, fundamentally wrong, untestable, or contradicts a protected contract.
- `MAJOR`: acceptance failure, likely regression, serious architecture violation, or missing mandatory test/evidence.
- `MINOR`: bounded quality issue that does not invalidate acceptance.
- `NOTE`: observation or future suggestion.

Create `docs/evidence/<feature-id>/review-report.md`.

Builder and reviewer should be separate agents/sessions. If not, use a clean-context pass and label it `SELF-REVIEW`.

## 8. Step F — Fix and retest

Any `BLOCKER` or `MAJOR` finding moves the feature to `FIXING`.

For every blocking finding:

1. record the root cause;
2. add or update a regression test where technically feasible;
3. implement the smallest correct fix;
4. rerun the direct test;
5. rerun all affected suites;
6. rerun governance validation;
7. update the test report;
8. return to `REVIEW`.

Do not close findings by reclassifying them without evidence. Do not weaken acceptance criteria solely to make a fix unnecessary.

## 9. Step G — Mark feature PASS

A feature may become `PASS` only after:

- all acceptance checkboxes are complete;
- mandatory automated tests pass;
- mandatory manual evidence exists;
- review exists;
- no unresolved `BLOCKER` or `MAJOR` remains;
- evidence identifies the same verified commit;
- status records evidence paths and verified commit;
- full validator passes.

The PASS transition should be a dedicated status/evidence change after the verified implementation commit. This avoids a status file claiming to have tested its own not-yet-existing commit.

## 10. Phase gate flow

When every phase feature is `PASS`:

1. create `docs/evidence/<phase-id>/gate-report.md`;
2. rerun required phase scenarios from the roadmap;
3. rerun all earlier regressions required by the test strategy;
4. perform a phase-level review for cohesion, scope drift, architecture, provenance, and unresolved risks;
5. fix and repeat if necessary;
6. record the gate's verified commit;
7. mark the phase `PASS`;
8. set the first dependency-safe feature of the next phase to `READY`.

A phase gate is not a summary of feature reports. It verifies integration and continued compliance with the product goal.

## 11. BLOCKED behavior

Mark a feature `BLOCKED` when progress requires something not safely inferable. The blocker record must include:

- what is missing;
- why guessing is unsafe;
- evidence already gathered;
- smallest decision or dependency needed;
- impact on downstream features;
- safe work, if any, that remains inside the active feature.

Do not switch to unrelated future work unless the owner updates the active feature/status.

## 12. DEFERRED behavior

Deferral requires an accepted ADR stating:

- why the feature is no longer required for the current goal;
- how its acceptance value is replaced or intentionally removed;
- downstream dependency updates;
- roadmap and status updates;
- owner approval.

A phase cannot pass with an unexplained deferred feature.

## 13. Worktree and branch discipline

Recommended branch per feature:

```text
feature/<feature-id>-<slug>
spike/<feature-id>-<slug>
fix/<feature-id>-<slug>
docs/<feature-id>-<slug>
```

Keep one working tree or isolated worktree per concurrent feature. Do not let multiple agents edit the same status entry or canonical plan simultaneously.

## 14. Commit discipline

Format:

```text
type(Px-Fyy): imperative summary
```

Allowed common types: `feat`, `fix`, `test`, `refactor`, `docs`, `chore`, `perf`, `build`, `ci`, `revert`.

A feature normally has separable commits for implementation, tests/fixes, and PASS evidence. Avoid giant mixed commits containing future-phase work.

## 15. Protected-file change rule

Changes to protected canonical files require:

- at least one new or updated accepted ADR in the same staged change;
- owner-approved status in that ADR;
- updates to affected validator constants and feature/status data;
- clean governance validation.

P0-F01 bootstrap is the one initial exception. After P0-F01 PASS, hooks enforce this rule.

Protected files include:

- `docs/PROJECT_CHARTER.md`;
- `docs/GAMEPLAY_CONTRACT.md`;
- `docs/ROADMAP.md`;
- `docs/FEATURE_CATALOG.md`;
- `docs/ARCHITECTURE.md`;
- `docs/EXECUTION_PROTOCOL.md`;
- `docs/TEST_STRATEGY.md`;
- `docs/REVIEW_PROTOCOL.md`;
- `docs/THIRD_PARTY_POLICY.md`;
- governance portions of `AGENTS.md`, `CLAUDE.md`, hooks, validator, and status schema.

## 16. Session handoff

At the end of every session, append to the active feature work log:

```text
Date/time:
Agent/session:
Feature/state:
Verified or last-tested commit:
Files changed:
Commands/tests and outcomes:
Review findings/fixes:
Current risks/blockers:
Exact next action:
```

A future agent must be able to continue without reconstructing intent from chat history.

## 17. Recovery from drift

If drift is detected:

1. stop new implementation;
2. identify the last honestly passed feature/phase;
3. compare changed files against active scope;
4. move unapproved ideas to backlog or revert them;
5. restore truthful status;
6. add missing tests/evidence;
7. review whether an ADR is required;
8. continue only after governance validation passes.
