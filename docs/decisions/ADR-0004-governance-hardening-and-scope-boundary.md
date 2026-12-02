# ADR-0004 — Governance hardening and P0 provenance boundary

- **Status:** ACCEPTED
- **Date:** 2026-12-02
- **Owner/authority:** repository owner
- **Feature/phase:** P0-F01 / P0
- **Authorized feature:** P0-F01
- **Authorized paths:** `AGENTS.md`; `CLAUDE.md`; `README.md`; `.github/**`; `docs/**`; `scripts/**`; `.githooks/**`
- **Supersedes:** none; strengthens ADR-0001 through ADR-0003
- **Superseded by:** none

## Context

Whole-repository review found six material inconsistencies before code could safely begin:

- batched one-push delivery conflicted with committed state transitions;
- evidence could exist while its verdict remained failing/stale;
- several canonical/enforcement files were not protected/required;
- accepted ADR text could be added and used to self-authorize in the same push;
- remote CI did not enforce commit-message policy;
- P0-F01 had absorbed hardening work assigned to P0-F05.

## Decision

1. Add a machine-readable feature gate for READY and PASS.
2. Permit gate-backed batched PASS transitions while preserving the complete local workflow in reports/work logs.
3. Expand protected and required governance material.
4. Validate every pushed commit’s status, transition, protected diff, and commit message.
5. After P0-F01 PASS, require protected-change authorization from an accepted ADR present in the push base; accepted ADRs become immutable.
6. Keep semantic scope, evidence quality, and game-feel judgment as mandatory manual review gates.
7. Define provenance ownership:
   - P0-F01: conservative policy, ledgers, research records, bootstrap rejection safety.
   - P0-F05: production hardening against the real Godot tree, fixtures, notice/source consistency, and local/CI proof.

## Consequences

- A feature may be delivered in one batched push without fake state commits.
- Machine checks reject passing reports that declare failure, missing test IDs, mismatched candidate SHAs, or open blocking findings.
- Owner approval has a visible prior-push checkpoint after bootstrap.
- P0-F05 remains a real feature rather than an already-completed duplicate.
- Branch rulesets remain an external administrative trust boundary.

## Validation

- governance regression suite covers machine gate, batched transitions, ADR authorization/immutability, required/protected files, and remote commit messages;
- candidate passes clean range-based CI;
- fresh review finds zero open BLOCKER/MAJOR;
- no Godot/gameplay files are introduced.

## Owner acceptance

- Decision: ACCEPTED
- Accepted by: repository owner
- Date: 2026-12-02
- Evidence: explicit instruction to fix all findings from the joint whole-repository review, push them, then conduct another two-pass review
