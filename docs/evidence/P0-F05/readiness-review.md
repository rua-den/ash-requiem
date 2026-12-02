# P0-F05 readiness review

- **Feature state:** READY
- **Readiness verdict:** READY
- **Method:** Advisor self-review against the current canonical repository contracts, protected-path rules, prior P0-F04 isolated-QA precedent and the full P0-F05 readiness packet. This is not labeled as an independent external review.
- **Baseline:** `b95a304d9ade45bf1b170d7853f07003fe2d6c16`
- **Implementation candidate:** none
- **Owner authorization:** ADR-0008 ACCEPTED; workflow publisher `rua-den`

## Readiness question

Is P0-F05 sufficiently bounded and authorized to harden provenance enforcement without weakening policy, broadening CI scope, importing third-party material, or modifying protected paths outside a prior owner-approved checkpoint?

## Advisor decision

**APPROVE.** ADR-0008 is narrow enough to accept and P0-F05 is READY for implementation after this docs-only acceptance base lands on main.

## Findings

| Finding | Severity | Disposition |
| --- | --- | --- |
| P0-F05-R01 | MAJOR | **CLOSED.** ADR-0008 is owner-accepted before protected implementation. Exact authorized paths are listed. `rua-den` is designated publisher, and prior P0-F04 QA demonstrated a push-triggered workflow-write path. |
| P0-F05-R02 | NOTE | **REPRODUCED / TEST INPUT.** Baseline accepts unsafe synthetic cases (unknown license with affirmative rights, unregistered Godot source, absent ledger/notice consistency). These remain mandatory negative controls; they are not product imports. |
| P0-F05-R03 | NOTE | **VERIFIED.** P0-F06 closure handoff can be documentation-only and BLOCKED; protected P0-F05 code must be delivered before the active-feature switch. |

## Authorization audit

- ADR-0004 explicitly assigns production provenance hardening to P0-F05 and requires accepted-base authorization for protected files.
- ADR-0008 authorizes only the provenance routing/checker/test paths plus one QA-only workflow path. It grants no license exception, policy change, gameplay change, external payload, permanent CI, or main-branch workflow change.
- The QA workflow is restricted to `qa/p0-f05-provenance`; it must not enter the product branch or main.
- The negative job is valid only when the driver verifies exact expected rejection diagnostics, emits `AR_P0_F05_NEGATIVE_VERIFIED`, and then exits 1. Infrastructure/setup mismatch exits 2 and cannot satisfy evidence.
- Product Governance remains separately required to pass. An expected red QA job is evidence, not a product-delivery check.
- The accepted ADR must already exist in the base of each protected product/QA update. This readiness delivery therefore contains documentation only.

## Scope and test audit

The proposed product implementation is limited to:

- `scripts/validate_project.py`
- `scripts/governance_status.py`
- `scripts/governance_history.py`
- `scripts/governance_provenance.py`
- `scripts/test_governance.py`
- `scripts/test_governance_provenance.py`
- provenance metadata records required to register the existing first-party baseline
- feature-local evidence/status

The separate QA-only branch may change only `.github/workflows/p0-f05-provenance-qa.yml`.

The ten stable cases P0-F05-T01..T10 cover clean baseline, permitted synthetic intake, missing/unknown license/proof, restricted/review-required terms, unregistered material, header/ledger/notice mismatch, malformed/path/symlink/ignored-path controls, index/range snapshot correctness, inactive-file removal, hosted positive/negative proof and prior-feature regressions.

## Residual risks

- Provenance automation cannot prove authorship or legal sufficiency; human review remains authoritative for declarations and custom/disputed terms.
- Range checking must not be bypassed by later removal of an unsafe intermediate commit.
- Working-tree, staged-index and commit-history snapshots must never mix metadata from one snapshot with files from another.
- A branch-only QA workflow must never be merged into the product history.

These risks are explicitly covered by the spec and test matrix and do not block implementation.

## Finding counts

- Open BLOCKER: 0
- Open MAJOR: 0
- Open MINOR: 0

**Readiness verdict: READY**

## Exact next action

Land this documentation-only acceptance/readiness package and require its Governance CI to pass. Only after that commit is present in the base may P0-F05 modify the protected Python paths or publish the isolated QA workflow. Implement the product candidate first while P0-F05 remains active, freeze it, then perform the QA proof and completion review.
