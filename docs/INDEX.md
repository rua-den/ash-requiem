# Documentation Index

This directory is the source of truth for ASH REQUIEM planning, execution, testing, review, and state.

## Startup read set

Read these at the start of every session (ADR-0032):

1. `PROJECT_CHARTER.md`, the goal lock and non-goals
2. `GAMEPLAY_CONTRACT.md`
3. `PROJECT_STATUS.json`: active phase, `active_features` lanes, blockers
4. `FEATURE_WORKFLOW.md`
5. for each lane you work on, its feature spec, its `gate.json` and the ADRs it references

Read the remaining canonical documents when the task touches their topic:

| Topic | Document |
| --- | --- |
| process or governance | `GOVERNANCE_ENFORCEMENT.md`, `EXECUTION_PROTOCOL.md` |
| phases and dependencies | `ROADMAP.md`, `FEATURE_CATALOG.md` |
| code structure | `ARCHITECTURE.md` |
| tests and evidence | `TEST_STRATEGY.md` |
| reviews | `REVIEW_PROTOCOL.md` |
| third-party material | `THIRD_PARTY_POLICY.md` |

The authority order lives only in [AGENTS.md](../AGENTS.md#authority-order). `CODEX_PROJECT_INSTRUCTION.md` may be copied into Codex project settings, but repository agents still follow `AGENTS.md`.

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
- dependencies, phase order and parallel-lane rules (cap, owned paths, hub claims);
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

See [GOVERNANCE_ENFORCEMENT §5](GOVERNANCE_ENFORCEMENT.md#5-protected-changes-after-p0-f01).

## Repository development Skills (ADR-0015)

See the [Skills index](skills/INDEX.md) and [GOVERNANCE_ENFORCEMENT, ADR-0015 section](GOVERNANCE_ENFORCEMENT.md#adr-0015-skill-and-forward-evidence-enforcement).
