# Documentation Index

This directory is the source of truth for ASH REQUIEM planning, execution, testing, review, and state.

## Required session read order

1. `PROJECT_CHARTER.md`
2. `GAMEPLAY_CONTRACT.md`
3. `PLAN_REVIEW.md`
4. `PROJECT_STATUS.json`
5. `FEATURE_WORKFLOW.md`
6. `GOVERNANCE_ENFORCEMENT.md`
7. `ROADMAP.md` and `FEATURE_CATALOG.md`
8. active feature spec and gate JSON
9. accepted ADRs referenced by the feature
10. `ARCHITECTURE.md`, `EXECUTION_PROTOCOL.md`, `TEST_STRATEGY.md`, `REVIEW_PROTOCOL.md`, and `THIRD_PARTY_POLICY.md`

`CODEX_PROJECT_INSTRUCTION.md` may be copied into Codex project settings, but repository agents still follow `AGENTS.md`.

## Canonical documents

| File | Authority |
|---|---|
| `PROJECT_CHARTER.md` | Product goal, scope, non-goals, success |
| `GAMEPLAY_CONTRACT.md` | Combat identity and protected relationships |
| accepted ADRs | Owner-approved decisions |
| `PLAN_REVIEW.md` | Latest reviewed plan clarifications |
| `ROADMAP.md` / `FEATURE_CATALOG.md` | Phase order, dependencies, feature outcomes |
| active feature spec | Implementation scope contract |
| `ARCHITECTURE.md` | State/responsibility boundaries |
| `FEATURE_WORKFLOW.md` | DoR, Scope Contract, DoD lifecycle |
| `GOVERNANCE_ENFORCEMENT.md` | Machine gate, protected-change, CI-range rules |
| execution/test/review/provenance policies | Operational proof and review rules |
| `PROJECT_STATUS.json` | Current machine-readable state |

## Feature packet

Every feature at READY or later has:

- catalog entry;
- complete feature spec;
- project-status entry;
- `docs/evidence/<feature-id>/gate.json`;
- readiness review;
- referenced accepted ADRs;
- test and required manual-validation evidence;
- scope/implementation review;
- exact handoff.

Chat history is not authoritative.

## Status vocabulary

- `PLANNED`: packet incomplete or dependency unavailable.
- `READY`: dependency-safe packet and readiness gate approved.
- `IN_PROGRESS`: implementation inside locked scope.
- `TESTING`: candidate frozen and proof running.
- `REVIEW`: mandatory testing passed; full diff/DoD under review.
- `FIXING`: blocking finding being addressed.
- `PASS`: machine gate, evidence, DoD, review, and checks complete.
- `BLOCKED`: cannot proceed safely.
- `DEFERRED`: removed only through owner-accepted ADR.

Logical stages do not require one commit each. See the enforcement contract for gate-backed batched PASS transitions.

## Automated versus manual enforcement

Automated:

- hard goal and exact feature/phase IDs;
- dependencies and active-feature rules;
- gate-file readiness/completion verdicts;
- required test IDs versus passed IDs;
- candidate identity and report markers;
- protected-file authorization and accepted-ADR immutability;
- per-commit range validation and commit messages;
- required files, provenance fields, and spike isolation.

Manual and mandatory:

- semantic full-diff scope audit;
- hidden future-phase behavior in allowed paths;
- real evidence quality rather than truthful-looking JSON;
- player feel, camera comfort, readability, fairness, and tuning;
- owner/repository-administration trust outside file contents.

## Protected changes

After P0-F01 PASS, an authorizing ADR must be accepted in the push base, target the active feature, and list the authorized path patterns. Same-push ADR approval is invalid. Accepted ADR files are immutable and are superseded by new ADRs.

## Repository development Skills (ADR-0015)

Use [skills/INDEX.md](skills/INDEX.md) for task routing and explicit exact-ref fallback. The six procedures supplement, never replace, the canonical startup read sequence, authority order, readiness/DoD checks, and full-diff review. Start with `ash-governance`; use development, QA, independent review, release gate and handoff only for their respective authorized roles. Missing native selection is not a waiver: read the canonical Skill from the verified repository ref and execute the permitted steps. Check live CI and all quarantine issues before scheduling or releasing. No gameplay restart while the separate Skill delivery is incomplete.
