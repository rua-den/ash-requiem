# ADR-0014 — Represent the single ADR-0013 bootstrap grant in the existing checker

- **Status:** ACCEPTED
- **Date:** 2026-12-03 ICT
- **Owner/authority:** repository owner
- **Authorized feature:** P1-F03
- **Authorized paths:** `scripts/governance_history.py`; `scripts/test_governance_hardening.py`; `docs/GOVERNANCE_ENFORCEMENT.md`
- **Maintenance ref:** `codex/skill-auth-bootstrap` into `main` in `rua-den/ash-requiem` (GitHub repository ID 1479629739)
- **Supersedes:** ADR-0013 only for the machine-readable representation of its single grant and the main base from which that delivery must start.

## Owner decision requested

Carry the unspent one-delivery grant from ADR-0013 into a prior main base the unchanged validator can recognize. Approval would apply to one reviewed bootstrap PR with the same scope, tests, independent review, exact-head owner attestation, main verification, expiry and rollback terms as ADR-0013. Both records refer to the same single delivery. P1-F03 remains the legacy lookup key.

## Evidence and alternatives

At main `c2378f9a17002a287855025e280d0f22e966df1a`, the repository owner's decision is present in [PR #17](https://github.com/rua-den/ash-requiem/pull/17#issuecomment-7366817253). The accepted ADR includes a scope note on its decision line. The unchanged checker requires that line to end after `ACCEPTED`. It found zero applicable paths. Both the staged and commit-range checks rejected fixtures touching only the three listed paths. The underlying owner decision stands. Existing accepted ADRs are immutable. Changing the checker to authorize itself would defeat the required prior-base check.

The other available decision is to leave the bootstrap blocked. Approving this representation would permit another readiness review while preserving the scope and proof burden already accepted.

## Delivery and expiry

1. Record an explicit owner decision on the exact proposal. If accepted, publish this ADR alone on a separate authorization delivery. Use the canonical accepted status and a standalone `- Decision: ACCEPTED` line. Record the scope in the following paragraph and record the owner identity, date and durable decision URL separately.
2. Verify the resulting remote main SHA and its required CI. From that main base, run its unmodified parser and staged and commit-range checks against the exact three-path positive fixture. Check an unrelated protected path is still refused. Repeat independent bootstrap readiness review.
3. Start the named bootstrap branch at that verified authorization base. Apply all publication, historical QA, regression, separate-review, current-head approval and receipt requirements of ADR-0013. Reverify any change of base or head. The grant expires on the first authorized integration. Any subsequent protected delivery or rollback requires its own prior decision.
4. This decision keeps gameplay paused. A separate prior-base owner decision for the six Skills follows bootstrap completion and verified main CI.

## Owner record

- Decision: ACCEPTED
- Accepted by: repository owner `rua-den` (GitHub user ID 26972759), by explicit instruction to Codex.
- Date: 2026-12-03 ICT
- Reviewed proposal: Git blob `1586189ef769d823b3dd4cf134b28f5dbb184d89`, SHA-256 `354fac49d791dd0d61d92d3a45e873869e680f1616609b4cc0bbc0f3f4547f0d`.
- Decision source: [owner instruction in Codex](codex://threads/01a23a02-a70f-7443-ae85-82a5cc7374d3). [Repository decision record](https://github.com/rua-den/ash-requiem/blob/main/docs/decisions/ADR-0014-bootstrap-authorization-compatibility.md#owner-record).

One reviewed PR may carry the three-path bootstrap under the terms of ADR-0013 and this compatibility decision. The owner gave the following instruction verbatim.

> As repository owner rua-den, I accept ADR-0014 as proposed for the single three-path bootstrap. Land the ADR alone on main, verify CI, and rerun independent readiness. If READY, resume on codex/skill-auth-bootstrap. Keep gameplay paused.
