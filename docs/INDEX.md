# Documentation Index

This directory is the source of truth for ASH REQUIEM planning, execution, testing, review, and project state.

## Read order for every work session

1. [`PROJECT_CHARTER.md`](PROJECT_CHARTER.md) — immutable goal, non-goals, scope lock, success definition.
2. [`GAMEPLAY_CONTRACT.md`](GAMEPLAY_CONTRACT.md) — how Bastion, Devil May Cry, and Onimusha 3 combine.
3. [`PLAN_REVIEW.md`](PLAN_REVIEW.md) — latest binding review and delivery clarifications.
4. [`PROJECT_STATUS.json`](PROJECT_STATUS.json) — current phase, active feature, evidence state.
5. [`ROADMAP.md`](ROADMAP.md) — phase order and gates.
6. [`FEATURE_CATALOG.md`](FEATURE_CATALOG.md) — stable feature IDs and acceptance boundaries.
7. Active feature spec under [`features/`](features/README.md).
8. Accepted decisions under [`decisions/`](decisions/README.md).
9. [`EXECUTION_PROTOCOL.md`](EXECUTION_PROTOCOL.md) — plan/code/test/review/fix/PASS and batched delivery.
10. [`TEST_STRATEGY.md`](TEST_STRATEGY.md), [`REVIEW_PROTOCOL.md`](REVIEW_PROTOCOL.md), and [`ARCHITECTURE.md`](ARCHITECTURE.md) as relevant.

Codex project setup can use [`CODEX_PROJECT_INSTRUCTION.md`](CODEX_PROJECT_INSTRUCTION.md). Repository agents still must follow `AGENTS.md`.

## Canonical documents

| File | Purpose | Change protection |
|---|---|---|
| `PROJECT_CHARTER.md` | Goal, scope, non-goals, success definition | ADR required |
| `GAMEPLAY_CONTRACT.md` | Combat pillars and design conflicts | ADR required |
| `PLAN_REVIEW.md` | Latest reviewed plan clarifications | ADR required when changing binding policy |
| `ROADMAP.md` | Ordered phases and gate criteria | ADR required |
| `FEATURE_CATALOG.md` | Feature IDs, dependencies, acceptance contracts | ADR required for scope changes |
| `ARCHITECTURE.md` | Production boundaries and forbidden patterns | ADR required |
| `THIRD_PARTY_POLICY.md` | License and provenance policy | ADR required |
| `EXECUTION_PROTOCOL.md` | State machine, PASS workflow, push policy | ADR required |
| `PROJECT_STATUS.json` | Current machine-readable state | Validator-controlled |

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

- `PLANNED` — catalogued but not ready.
- `READY` — dependencies passed and specification complete.
- `IN_PROGRESS` — implementation underway.
- `TESTING` — implementation frozen except for test-driven fixes.
- `REVIEW` — under formal review.
- `FIXING` — blocking findings being addressed.
- `PASS` — acceptance, tests, review, and evidence complete.
- `BLOCKED` — cannot proceed safely.
- `DEFERRED` — removed only through an accepted ADR.

State changes are logical workflow markers. Do not push each state change. Follow the batching policy in `EXECUTION_PROTOCOL.md`.

## Evidence naming

```text
docs/evidence/<feature-id>/test-report.md
docs/evidence/<feature-id>/review-report.md
docs/evidence/<feature-id>/playtest-report.md
docs/evidence/<feature-id>/benchmark.json
docs/evidence/<phase-id>/gate-report.md
```

Evidence must identify the tested candidate or verified commit according to the feature’s delivery method.

## Goal-change rule

A new idea does not modify the plan by itself. Add it to `BACKLOG.md`. To alter a protected document:

1. write an ADR;
2. explain alternatives, tradeoffs, scope/test impact, migration, and rollback;
3. obtain explicit owner acceptance;
4. update affected canonical files and status coherently;
5. rerun governance and review.
