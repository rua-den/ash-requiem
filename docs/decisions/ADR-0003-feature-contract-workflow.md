# ADR-0003 — Feature readiness, scope contract, and Definition of Done workflow

- **Status:** ACCEPTED
- **Date:** 2026-12-02
- **Owner/authority:** repository owner
- **Feature/phase:** P0-F01 / P0
- **Supersedes:** none; clarifies and strengthens ADR-0001 and ADR-0002
- **Superseded by:** none

## Context and problem

The repository already defined feature deliverables, mandatory proof, in-scope/non-goal sections, tests, review, and PASS evidence. However, these rules were distributed across the catalog, feature template, execution protocol, test strategy, and review protocol.

The owner asked to focus on documentation before code and specifically verify that each feature has a clear scope and Definition of Done. Review found that the intent existed, but three distinct gates were not explicit enough:

1. whether a feature is sufficiently specified to begin;
2. what exact behavior and repository paths are allowed during implementation;
3. what complete proof is required before PASS.

The current validator also does not semantically enforce every scope statement or checklist item, so documentation must distinguish automated checks from mandatory manual review gates.

## Decision drivers

1. prevent long-running AI sessions from drifting;
2. prohibit code before requirements are implementation-ready;
3. make scope expansion visible before it enters code;
4. define a universal DoD without weakening feature-specific criteria;
5. support Claude and Codex handoff without chat history;
6. preserve the eight-phase roadmap and stable feature IDs;
7. remain truthful about current automation limits;
8. keep the owner’s batched one-push delivery preference.

## Options considered

### A — Keep the existing distributed rules unchanged

Lower documentation cost but leaves room for agents to conflate planning, scope, and completion. Rejected.

### B — Add only a short checklist to AGENTS.md

Improves startup behavior but does not create a complete feature packet, review method, or reusable template. Rejected.

### C — Establish canonical DoR, Scope Contract, and DoD

Create `docs/FEATURE_WORKFLOW.md`, expand the feature/review/test templates, and synchronize agent instructions, execution, review, index, and plan review. Preferred.

## Decision

Choose Option C.

Every feature now has three mandatory contracts:

### Definition of Ready

Implementation may begin only when dependencies pass, the feature packet is complete, scope/tests/DoD are unambiguous, readiness review has zero open BLOCKER/MAJOR, and spec/status both say READY.

### Scope Contract

The feature spec must define:

- intended outcome;
- in-scope behavior;
- concrete deliverables;
- allowed, conditional, and forbidden paths;
- explicit non-goals;
- change budget;
- architecture touch points;
- tests/evidence;
- scope-change classification.

A complete full-diff scope audit is mandatory before PASS. Until machine support exists, this is a manual builder/reviewer gate.

### Definition of Done

PASS requires the universal DoD plus catalog, spec, and ADR-specific criteria. Mandatory proof includes scope fidelity, behavior, tests, playtest when required, regressions, architecture, observability, performance when required, provenance, synchronized docs/status, evidence integrity, zero open BLOCKER/MAJOR findings, verified fixes, and required checks.

Unchecked mandatory items or stale evidence prevent PASS.

### Delivery

The batched delivery policy remains:

- no state-only pushes;
- normally one push per completed feature or documentation package;
- one atomic commit preferred;
- candidate plus evidence/status commits may be pushed together once only when exact SHA evidence requires it;
- remote CI failure invalidates claimed PASS and returns work to FIXING.

## Consequences

### Positive

- Agents know exactly when code may start.
- Scope is reviewable before and after implementation.
- DoD is explicit and evidence-based.
- Feature handoff no longer depends on conversational context.
- Manual versus automated enforcement is honestly documented.
- Existing roadmap/feature IDs remain stable.

### Tradeoffs

- Feature specs and reviews are longer.
- Readiness review adds work before implementation.
- Scope/semantic DoD audits remain partly manual until validator support is added.
- Documentation must be maintained with implementation to avoid stale contracts.

## Validation

This decision is valid when:

- `FEATURE_WORKFLOW.md` exists and is indexed;
- AGENTS, Claude, and Codex instructions require readiness/scope/DoD checks;
- feature, review, and test templates support the complete packet;
- execution and review protocols use the same terminology;
- plan review states the documentation-first sequence;
- current status remains truthful and no gameplay code is introduced;
- governance CI passes the single documentation commit.

## Rollback

Revert this documentation package and ADR together before P0-F01 PASS. After P0-F01 PASS, weakening/removing these gates requires a new owner-accepted ADR.

## Owner acceptance

- Decision: ACCEPTED
- Accepted by: repository owner
- Date: 2026-12-02
- Evidence: explicit instruction to focus on docs, update the flow, and ensure per-feature scope and Definition of Done before coding
- Notes: this strengthens process documentation and does not authorize gameplay implementation.
