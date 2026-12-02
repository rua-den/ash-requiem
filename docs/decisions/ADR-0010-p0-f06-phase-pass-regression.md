# ADR-0010 — Authorize P0-F06 phase-pass governance regression repair

- **Status:** ACCEPTED
- **Date:** 2026-12-02
- **Owner/authority:** repository owner
- **Feature/phase:** P0-F06 / P0
- **Authorized feature:** P0-F06
- **Authorized paths:** `scripts/test_governance.py`
- **Supersedes:** none
- **Superseded by:** none

## Context

After permanent P0-F06 CI was delivered and passed on main `605893028ec4233e82ab6db82b6a2736ed25fc0c`, the documentation-only P0 closure attempted to set P0-F06 PASS and P0 phase REVIEW/PASS.

Required Governance correctly executed the full regression suite and exposed that `CoreGovernanceTests.test_phase_pass_requires_features` depended on the **current project status** still containing at least one non-PASS P0 feature. Once P0-F06 legitimately becomes PASS, the test's copied baseline has all P0 features PASS. Setting only the P0 phase to PASS then becomes a valid state, so the test no longer creates the invalid condition it claims to test and fails its own assertion.

This is a test-fixture defect, not a production validator defect. The validator's phase rule still correctly rejects a phase PASS when any feature is neither PASS nor DEFERRED.

The file is protected and ADR-0009 did not authorize it, so the repair requires a prior accepted authorization before editing.

## Decision

Authorize one narrow change to `scripts/test_governance.py` under active P0-F06:

- update only `test_phase_pass_requires_features`;
- explicitly mutate a copied P0 feature to a non-PASS status before setting the copied P0 phase to PASS;
- assert the phase validator reports the expected `P0 PASS requires ... PASS or DEFERRED` error;
- do not alter production validator behavior, feature/phase transition rules, protected paths, or any unrelated test.

The test must become independent of whether the real project has zero, some, or all P0 features already PASS.

## Validation

After the repair:

1. the full governance regression suite passes while P0-F06/P0 are closed;
2. the repaired test still proves the negative phase invariant;
3. P0-F06 permanent Linux/Windows CI and controlled-failure QA rerun on the refreshed exact candidate;
4. no other `scripts/test_governance.py` behavior changes.

## Scope

This ADR grants no authority to modify:

- `scripts/governance_status.py`, `scripts/validate_project.py` or other governance code;
- permanent/QA workflow design beyond ADR-0009;
- gameplay, spikes, project settings, fixtures or assets.

## Rollback

If the changed test does not reproduce the intended negative invariant or causes unrelated regression, revert the single test change and keep P0-F06 non-PASS until a replacement test design is reviewed.

## Owner acceptance

- Decision: ACCEPTED
- Accepted by: repository owner
- Date: 2026-12-02 ICT
- Reference: standing owner instruction in this session to take over review work and continue autonomously through the next legal work, including fixes exposed by required review/CI.
- Scope note: acceptance is limited to the exact one-test repair above; it is not a general governance-change authorization.
