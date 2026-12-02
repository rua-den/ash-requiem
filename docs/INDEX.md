# Documentation Index

This directory is the source of truth for ASH REQUIEM planning, execution, testing, review, and project state.

## Required session read order

1. [`PROJECT_CHARTER.md`](PROJECT_CHARTER.md) — immutable goal, non-goals, scope lock, success definition.
2. [`GAMEPLAY_CONTRACT.md`](GAMEPLAY_CONTRACT.md) — how Bastion, Devil May Cry, and Onimusha 3 combine.
3. [`PLAN_REVIEW.md`](PLAN_REVIEW.md) — latest binding plan review and technical/delivery clarifications.
4. [`PROJECT_STATUS.json`](PROJECT_STATUS.json) — current phase, active feature, evidence state.
5. [`FEATURE_WORKFLOW.md`](FEATURE_WORKFLOW.md) — Definition of Ready, Scope Contract, end-to-end flow, and Definition of Done.
6. [`ROADMAP.md`](ROADMAP.md) — phase order and phase gates.
7. [`FEATURE_CATALOG.md`](FEATURE_CATALOG.md) — stable feature IDs, dependencies, deliverables, proof, high-level PASS conditions.
8. Active feature spec under [`features/`](features/README.md).
9. Accepted decisions under [`decisions/`](decisions/README.md).
10. [`ARCHITECTURE.md`](ARCHITECTURE.md), [`EXECUTION_PROTOCOL.md`](EXECUTION_PROTOCOL.md), [`TEST_STRATEGY.md`](TEST_STRATEGY.md), [`REVIEW_PROTOCOL.md`](REVIEW_PROTOCOL.md), and [`THIRD_PARTY_POLICY.md`](THIRD_PARTY_POLICY.md) as relevant.

Codex project setup can use [`CODEX_PROJECT_INSTRUCTION.md`](CODEX_PROJECT_INSTRUCTION.md). Repository agents must still follow `AGENTS.md`.

## Canonical documents

| File | Purpose | Change protection |
|---|---|---|
| `PROJECT_CHARTER.md` | Goal, scope, non-goals, success definition | ADR required |
| `GAMEPLAY_CONTRACT.md` | Combat pillars and design conflicts | ADR required |
| `PLAN_REVIEW.md` | Latest reviewed plan clarifications | ADR required for binding changes |
| `FEATURE_WORKFLOW.md` | DoR, Scope Contract, DoD, feature lifecycle | ADR required for binding changes |
| `ROADMAP.md` | Ordered phases and gate criteria | ADR required |
| `FEATURE_CATALOG.md` | Feature IDs, dependencies, deliverables, proof | ADR required for scope changes |
| `ARCHITECTURE.md` | Production boundaries and forbidden patterns | ADR required |
| `THIRD_PARTY_POLICY.md` | License and provenance policy | ADR required |
| `EXECUTION_PROTOCOL.md` | State machine, delivery, exceptions, handoff | ADR required |
| `TEST_STRATEGY.md` | Required testing layers and invariants | ADR required for weakening |
| `REVIEW_PROTOCOL.md` | Readiness, implementation, scope, and DoD review | ADR required for weakening |
| `PROJECT_STATUS.json` | Current machine-readable state | Validator-controlled |

## Working documents

| Location | Purpose |
|---|---|
| `features/` | Implementation-ready feature contracts and work logs |
| `evidence/` | Test, playtest, review, benchmark, and phase-gate evidence |
| `decisions/` | Architecture Decision Records |
| `templates/` | Required formats for feature packets and evidence |
| `BACKLOG.md` | Ideas intentionally excluded from active scope |
| `provenance.md` | Third-party source history and imported-code notes |
| `asset_manifest.csv` | Machine-checkable third-party/project-owned asset ledger |

## Feature packet summary

Each feature must have:

- catalog entry;
- complete feature spec;
- project-status entry;
- referenced accepted ADRs;
- test evidence;
- playtest/operational evidence when required;
- review evidence;
- exact handoff.

### Definition of Ready

No code before dependencies PASS, complete scope/test/DoD contract, and readiness review with zero open BLOCKER/MAJOR.

### Scope Contract

Every spec defines outcome, in-scope behavior, deliverables, allowed/conditional/forbidden paths, non-goals, change budget, architecture touch points, and scope-change rules.

### Definition of Done

PASS requires universal DoD plus every catalog/spec/ADR-specific criterion, complete evidence, scope audit, zero open BLOCKER/MAJOR, and required checks.

See `FEATURE_WORKFLOW.md` for the authoritative rules.

## Status vocabulary

- `PLANNED` — catalogued or spec in progress; Definition of Ready incomplete.
- `READY` — dependencies and readiness review complete; implementation may start.
- `IN_PROGRESS` — implementation within locked scope.
- `TESTING` — candidate frozen and mandatory proof running.
- `REVIEW` — mandatory testing passed; full diff and DoD under review.
- `FIXING` — blocking findings being addressed.
- `PASS` — complete DoD, evidence, review, and required checks.
- `BLOCKED` — cannot proceed safely.
- `DEFERRED` — removed only through owner-accepted ADR.

State changes are logical workflow markers. Do not push each state change. Follow `EXECUTION_PROTOCOL.md`.

## Evidence naming

```text
docs/evidence/<feature-id>/test-report.md
docs/evidence/<feature-id>/review-report.md
docs/evidence/<feature-id>/playtest-report.md
docs/evidence/<feature-id>/benchmark.json
docs/evidence/<phase-id>/gate-report.md
```

Evidence must identify the tested/reviewed candidate and remain current after fixes.

## Current automation boundary

The validator currently enforces goal lock, feature/phase dependencies, transitions, evidence-path existence for PASS, provenance, required files, protected changes, and production-to-spike isolation.

These remain mandatory manual review gates until machine support is added:

- semantic full-diff scope audit;
- confirmation every DoD item has valid evidence;
- detection of future-phase behavior hidden inside allowed directories;
- subjective judgment of feel/readability/fairness.

Never describe a manual gate as automated.

## Goal-change rule

A new idea does not modify the plan by itself. Add it to `BACKLOG.md`. To alter a protected document:

1. write an ADR;
2. explain alternatives, tradeoffs, scope/test impact, migration, and rollback;
3. obtain explicit owner acceptance;
4. update every affected canonical file and status coherently;
5. rerun governance and review.
