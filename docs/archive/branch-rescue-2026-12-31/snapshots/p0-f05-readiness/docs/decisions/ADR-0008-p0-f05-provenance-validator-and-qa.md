# ADR-0008 — Authorize P0-F05 provenance validator and isolated CI proof

- **Status:** ACCEPTED
- **Date:** 2026-12-02
- **Owner/authority:** repository owner
- **Feature/phase:** P0-F05 / P0
- **Authorized feature:** P0-F05
- **Authorized paths:** `scripts/validate_project.py`, `scripts/governance_status.py`, `scripts/governance_history.py`, `scripts/governance_provenance.py`, `scripts/test_governance.py`, `scripts/test_governance_provenance.py`, `.github/workflows/p0-f05-provenance-qa.yml`
- **Supersedes:** none
- **Superseded by:** none

## Context

P0-F05 owns production provenance hardening under ADR-0004 and the catalog. At `5c8b76af9a6240fae192bafdbe5ec44b525e0e31`, the disk-only manifest scan accepted a synthetic unknown license with affirmative rights flags, missed an unregistered Godot script, and ignored missing ledger and notice records. Git index and individual commits also lack their own provenance scan. The existing governance entry points and unit suites are protected. ADR-0007 authorizes one different workflow for P0-F04. Full background and local controls are in the [readiness review](../evidence/P0-F05/readiness-review.md).

## Options considered

- **Extend the canonical provenance entry points and use dedicated branch-only CI proof.** Enforces the same policy through the existing hooks and product CI, captures real positive and negative hosted outcomes, and requires a narrow prior authorization.
- **Run a new advisory scan separately.** Leaves canonical hooks and Governance able to pass unsafe intake. Does not meet the catalog.
- **Modify the permanent CI workflow to inject a deliberate failure.** Mixes P0-F05 evidence with normal product checks and advances P0-F06 scope. The existing positive path can exercise the hardened validator without this change.

## Decision

Authorize only the listed Python paths for the snapshot-aware provenance check, replacement of the old disk-only scan, and its tests. The status-module and history-module changes are limited to wiring this checker. Keep existing CLI, baseline and feature-policy behavior outside provenance. Product-owned bootstrap and scoped code records ship atomically with the scanner. Keep the current manifest schema, policy and notice obligations. This authorization grants no import, licensing or policy exception.

Authorize the single workflow path only on branch `qa/p0-f05-provenance`. It must stay out of the product branch and main. Trigger on pushes to that exact branch. Use official GitHub Actions, the repository-standard Python on Ubuntu and a read-only job token. The designated publisher must have workflow-write access and be able to trigger Actions by push. Both jobs pin the same full product candidate SHA and fetch enough Git history to resolve the accepted READY base and the required range. The first validates the unmodified candidate. The second operates on separately disposable copied Git checkouts of that same starting commit and tracks the deliberate fixture-only deltas.

| Job | Required observed behavior |
| --- | --- |
| Clean candidate | Verify the checked-out SHA. Run `python scripts/run_checks.py --governance-only --base-ref <accepted READY base>`. Exit 0. Confirm the real project-owned bootstrap and suite results. |
| Isolated negative controls | Verify the checked-out SHA, then run `python scripts/test_governance_provenance.py --qa-negative` for the planned negative cases. The driver runs the real `validate_project.py --all`, `--staged` or `--base-ref` JSON commands in disposable snapshots. Verify exit 1 and exact expected diagnostics per fault. Only after all match, emit `AR_P0_F05_NEGATIVE_VERIFIED` and exit 1 to GitHub. A successful unsafe case, wrong diagnostic, setup failure or timeout exits 2 without that marker and cannot satisfy the proof. |

Keep the jobs independent and preserve raw results and exact job URLs. Evidence includes the freeze point, QA revision, fixture delta, invocation, expected and actual diagnostics and status. A red negative job without the verified marker is a failed proof. Required product Governance stays separate. No new permanent workflow belongs to P0-F05. Existing `rua-den` push and branch-only job operation is demonstrated by the prior [P0-F04 QA run](https://github.com/rua-den/ash-requiem/actions/runs/46869434050). Owner confirmation still applies to this new work.

## Publication order

1. Record owner acceptance in documentation ahead of any protected edit. Complete review and publish a docs-only READY base carrying the accepted ADR.
2. Seed the remote QA ref at that READY base. Implement and freeze the product candidate separately, then verify the full product SHA is reachable on `codex/p0-f05-candidate`.
3. Validate the exact QA before→after range using the actual remote tip. The QA update must be a fast-forward with only the authorized workflow path changed and accepted ADR already in its base. Then publish through the designated owner and verify the actor and `push` event.
4. Rerun both jobs if product SHA changes. Deliver the protected candidate commit with active P0-F05 and a subsequent documentation-only completion commit that selects P0-F06. The accepted ADR must be in the push base for both. The product history excludes the QA workflow.

## Validation and rollback

Run the local matrix, observe real hosted success and verified failure, and audit the full product and QA ranges. If the hosted evidence or product Governance fails, stop closure and retest an amended candidate. Revert a pre-delivery scanner and record change together if needed. Protected cleanup still requires the accepted base and scope. Preserve any actual contamination evidence and follow the existing removal policy. Retain the accepted ADR unchanged, with later policy or CI changes handled by separate review.

## Owner acceptance

- Decision: ACCEPTED
- Accepted by: repository owner (GitHub `rua-den`)
- Date: 2026-12-02 ICT
- Reference: Explicit owner instruction in the P0-F05 readiness session to have Advisor independently check whether ADR-0008 should be approved and, if sound, approve it and continue. Advisor review found zero BLOCKER/MAJOR against ADR-0004, the protected-path rule, and the accepted ADR-0007 branch-only QA precedent. The owner-designated workflow publisher is `rua-den`.
