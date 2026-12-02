# Documentation Index

This directory is the source of truth for ASH REQUIEM planning, execution, testing, review, and project state.

## Read order for every work session

1. [`PROJECT_CHARTER.md`](PROJECT_CHARTER.md) — immutable goal, non-goals, scope lock, success definition.
2. [`GAMEPLAY_CONTRACT.md`](GAMEPLAY_CONTRACT.md) — what the combat must feel like and how the three inspirations combine.
3. [`PROJECT_STATUS.json`](PROJECT_STATUS.json) — current phase, active feature, dependency and evidence state.
4. [`ROADMAP.md`](ROADMAP.md) — phase order and phase gates.
5. [`FEATURE_CATALOG.md`](FEATURE_CATALOG.md) — fixed feature IDs, dependencies, outputs, tests, and acceptance criteria.
6. Active feature spec under [`features/`](features/README.md).
7. Accepted decisions under [`decisions/`](decisions/README.md).
8. [`EXECUTION_PROTOCOL.md`](EXECUTION_PROTOCOL.md) — exact read/code/test/review/fix/PASS workflow.
9. [`TEST_STRATEGY.md`](TEST_STRATEGY.md) and [`REVIEW_PROTOCOL.md`](REVIEW_PROTOCOL.md).
10. [`ARCHITECTURE.md`](ARCHITECTURE.md), when changing implementation structure.

## Canonical documents

| File | Purpose | Change protection |
|---|---|---|
| `PROJECT_CHARTER.md` | Goal, scope, non-goals, success definition | ADR required |
| `GAMEPLAY_CONTRACT.md` | Combat pillars and design conflicts | ADR required |
| `ROADMAP.md` | Ordered phases and gate criteria | ADR required |
| `FEATURE_CATALOG.md` | Feature IDs, dependencies, acceptance contracts | ADR required for scope changes |
| `ARCHITECTURE.md` | Production boundaries and forbidden patterns | ADR required for boundary changes |
| `THIRD_PARTY_POLICY.md` | License and provenance policy | ADR required |
| `EXECUTION_PROTOCOL.md` | State machine and PASS workflow | ADR required |
| `PROJECT_STATUS.json` | Current machine-readable execution state | Validator-controlled |

## Working documents

| Location | Purpose |
|---|---|
| `features/` | Detailed feature specifications and work logs |
| `evidence/` | Test, playtest, review, benchmark, and gate evidence |
| `decisions/` | Architecture Decision Records |
| `templates/` | Required formats for specs and evidence |
| `BACKLOG.md` | Ideas intentionally excluded from active scope |
| `provenance.md` | Third-party source history and imported-code notes |
| `asset_manifest.csv` | Machine-checkable third-party asset ledger |

## Status vocabulary

- `PLANNED` — catalogued but not ready to start.
- `READY` — dependencies passed and specification is complete.
- `IN_PROGRESS` — implementation is underway.
- `TESTING` — implementation is frozen except for test-driven fixes.
- `REVIEW` — under formal review.
- `FIXING` — blocking review findings are being addressed.
- `PASS` — acceptance, tests, review, and evidence all complete.
- `BLOCKED` — cannot proceed without an explicit dependency or decision.
- `DEFERRED` — removed from the current phase only through an accepted ADR.

## Evidence naming

Use stable paths so agents can find proof:

```text
docs/evidence/<feature-id>/test-report.md
docs/evidence/<feature-id>/review-report.md
docs/evidence/<feature-id>/playtest-report.md
docs/evidence/<feature-id>/benchmark.json
docs/evidence/<phase-id>/gate-report.md
```

Evidence must identify the exact commit tested.

## Goal-change rule

A new idea does not modify the plan by itself. Add it to `BACKLOG.md`. To alter a protected document:

1. write an ADR;
2. explain the problem, alternatives, tradeoffs, scope impact, migration, and rollback;
3. obtain explicit owner acceptance;
4. update every affected canonical file and the status manifest in the same change;
5. rerun all governance checks.
