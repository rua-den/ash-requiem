# Feature Specifications

`FEATURE_CATALOG.md` defines stable feature IDs, dependencies, deliverables, mandatory proof, and high-level PASS conditions. This directory contains the implementation-ready contract for each feature.

The canonical lifecycle is defined in `docs/FEATURE_WORKFLOW.md`.

## Feature packet

A complete feature packet contains:

```text
docs/features/<feature-id>-<slug>.md
docs/evidence/<feature-id>/test-report.md
docs/evidence/<feature-id>/review-report.md
# plus playtest-report.md / benchmark.json / artifacts when required
docs/PROJECT_STATUS.json entry
referenced accepted ADRs
```

Chat history is not part of the packet.

## Lifecycle

### 1. Select

Choose only the next dependency-safe feature from `PROJECT_STATUS.json` and the catalog.

### 2. Draft

Copy `docs/templates/FEATURE_SPEC.md` and resolve every section:

- intended outcome and acceptance summary;
- Definition of Ready;
- catalog contract;
- Scope Contract;
- allowed/conditional/forbidden paths;
- non-goals and change budget;
- architecture/state ownership;
- tests/playtest/performance/provenance;
- rollback;
- universal and feature-specific DoD.

### 3. Readiness review

Cross-check charter, gameplay contract, plan review, roadmap, catalog, accepted ADRs, architecture, tests, and provenance.

The feature remains `PLANNED` until:

- dependencies are PASS;
- no placeholder or contradiction remains;
- readiness review has zero open BLOCKER/MAJOR;
- spec and status both move to `READY`.

No implementation begins before READY.

### 4. Implement and freeze

Implement only accepted scope. When behavior is complete, freeze the candidate and record the full changed-file list.

### 5. Scope audit

Compare the complete diff with allowed, conditional, and forbidden paths. Verify non-goals and future-phase behavior remain absent. Conditional-path edits need written justification.

Until the validator enforces semantic/path scope fully, this manual audit is mandatory.

### 6. Test and review

Run required automated tests, manual playtest/operational smoke, performance checks, and provenance checks. Review the complete packet and diff.

Any BLOCKER/MAJOR requires FIXING, retest, and rereview.

### 7. DoD audit and delivery

Every universal and feature-specific DoD item must be supported by evidence. Unchecked mandatory items prevent PASS.

Work locally and normally deliver one atomic feature/package commit. When evidence must reference an exact candidate SHA, candidate plus evidence/status commits may be pushed together once.

## Rules

- The catalog is the scope ceiling. A spec may add detail or stricter proof; it may not add product scope or weaken acceptance silently.
- One active feature is the default.
- A feature spec cannot cite future/unaccepted ADRs as authority.
- Material scope changes require an owner-accepted ADR before implementation continues.
- Do not rewrite scope after implementation merely to legitimize accidental work.
- Do not duplicate complete canonical contracts; link them and define feature-specific application.
- Evidence lives under `docs/evidence/<feature-id>/`, not only in the work log.
- A screenshot, video, or verbal explanation is not sufficient PASS evidence.
- The stricter applicable requirement among catalog, spec, ADR, and universal DoD wins.

## Status meanings

- `PLANNED`: selected or catalogued, but Definition of Ready incomplete.
- `READY`: dependency-safe feature packet and readiness review complete.
- `IN_PROGRESS`: implementation within locked scope.
- `TESTING`: candidate frozen; mandatory proof underway.
- `REVIEW`: testing passed; full diff and DoD under review.
- `FIXING`: blocking findings being addressed.
- `PASS`: complete DoD, evidence, review, and required checks.
- `BLOCKED`: cannot proceed safely.
- `DEFERRED`: removed only through owner-accepted ADR.

## Current feature

Read `docs/PROJECT_STATUS.json`. Conversational context is never authoritative.
