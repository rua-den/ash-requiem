# ADR-0001 — Clean project and evidence-gated development

- **Status:** ACCEPTED
- **Date:** 2026-12-02
- **Owner/authority:** repository owner
- **Feature/phase:** P0-F01 / P0
- **Supersedes:** none
- **Superseded by:** none

## Context and problem

ASH REQUIEM will be developed across long-running human and AI sessions, potentially with Claude Code and Codex. The owner identified two major risks:

1. the project gradually drifting away from its Bastion + Devil May Cry + Onimusha 3 combat goal;
2. agents coding continuously without proving each feature, reviewing findings, or maintaining truthful phase status.

The project also intends to study the GDQuest demo without forking it or importing its non-commercial/share-alike art, and to treat Axis only as black-box inspiration because its reuse license is unclear.

## Constraints

- The repository must remain an original clean project.
- Development must work with both Claude Code and Codex.
- The owner prefers the flow: read plan → code → test → review → fix → retest → mark PASS.
- The process must be enforceable locally and in CI, not merely conversational.
- Future scope must remain locked until the Combat Lab vertical slice passes.

## Decision drivers

1. long-term direction fidelity;
2. truthful, evidence-backed progress;
3. legal/provenance safety;
4. easy AI handoff;
5. small dependency-safe work units;
6. low ceremony during normal feature implementation once the system is established.

## Evidence

- Owner request in the project-planning conversation on 2026-12-02.
- Sol 5.6 Pro plan review identifying camera, targeting, animation/hit, and Issen as spike-first risks.
- GDQuest repository license reviewed at pinned commit `b3bd6e81084f568be8aa44a69a0c2b1e52e806b3`.

## Options considered

### Option A — Informal README checklist

**Advantages**

- very little setup;
- easy to change.

**Disadvantages/risks**

- agents can ignore it;
- no dependency or PASS validation;
- no reliable evidence trail;
- high drift risk.

### Option B — Fork/use the GDQuest demo as the project base

**Advantages**

- immediate controller and scene content.

**Disadvantages/risks**

- TPS architecture is not the intended combat architecture;
- mixed licensing creates asset risk;
- inherited structure and history obscure ownership;
- encourages adapting a demo rather than proving this game's mechanics.

### Option C — Clean repository with protected contracts, machine status, hooks, CI, spikes, and evidence gates

**Advantages**

- explicit goal and phase boundaries;
- Claude/Codex-compatible entry instructions;
- status and PASS claims can be validated;
- provenance is conservative from the first commit;
- risky mechanics are proven before production architecture.

**Disadvantages/risks**

- larger documentation/bootstrap cost;
- local hooks must be installed;
- governance changes require deliberate ADR work.

## Decision

Choose Option C.

The repository remains a clean, non-fork project. `AGENTS.md` and `CLAUDE.md` point agents to protected canonical documents. Work is split into stable phase/feature IDs. One active feature is the default. Every feature follows the evidence-gated state machine and cannot become PASS without tests, review, evidence paths, and a verified commit.

Versioned hooks and CI validate status, dependencies, protected goal constants, provenance, spike isolation, and commit conventions. Protected plan changes require an accepted ADR. P1 uses disposable spikes to decide camera, targeting, one-hit/hit-query behavior, and Issen input before production combat core begins.

## Consequences

### Positive

- Future agents can continue without chat history.
- Scope drift and false PASS claims become visible and blockable.
- Legal/provenance decisions are captured before files enter the repository.
- Production architecture waits for evidence from high-risk spikes.

### Negative/tradeoffs

- P0 contains substantial documentation and tooling before gameplay code.
- Contributors must install hooks locally.
- Status and evidence require maintenance.
- The validator duplicates some feature graph information intentionally as a hard lock.

### Risks and mitigations

- **Risk:** documents become stale. **Mitigation:** validator, phase reviews, and status/spec synchronization.
- **Risk:** hooks are bypassed. **Mitigation:** CI reruns canonical validation; branch protection should require the workflow when configured.
- **Risk:** governance becomes too rigid. **Mitigation:** ADR process permits evidence-backed changes without erasing history.

## Affected scope

- Canonical documents: all P0-F01 governance documents.
- Feature IDs: entire catalog; direct implementation is P0-F01.
- Code/data paths: `scripts/`, `.githooks/`, `.github/`, `docs/`.
- Tests/evidence: governance negative tests and clean-clone report.
- Third-party/provenance: clean-project, GDQuest reference-only, Axis black-box rules.

## Migration/implementation plan

1. Commit the canonical documents and templates.
2. Add machine-readable project status.
3. Add validator, check runner, hooks, installers, and CI.
4. Test from a clean clone and exercise negative cases.
5. Review and fix findings.
6. Mark P0-F01 PASS and move P0-F02 to READY.

## Validation plan

- Validator passes on the intended repository.
- Deliberately invalid dependency, PASS, phase, goal, provenance, commit-message, and protected-file scenarios fail.
- A clean-context reviewer identifies the goal, active feature, legal next state, required evidence, and change process without prior conversation.

## Rollback or supersession

Before later features start, the governance bootstrap can be reverted as a unit. After P0-F01 PASS, superseding this decision requires a new owner-accepted ADR and synchronized updates to all affected contracts and validator rules.

## Owner acceptance

- Decision: ACCEPTED
- Accepted/rejected by: repository owner, through explicit request to create and lock this workflow
- Date: 2026-12-02
- Commit/reference: ADR committed during P0-F01
- Notes: The owner explicitly requested Claude/Codex instructions, phase/feature detail, hooks, test/review/fix/PASS flow, and hard goal protection.
