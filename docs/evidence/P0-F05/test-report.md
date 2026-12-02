# P0-F05 Test Report

- **Feature:** P0-F05 — Provenance enforcement hardening
- **Candidate:** `88b11f1c6e084a1ce011a6512f5970ded9dd2d24`
- **READY/ADR base:** `27d972ab7cc85d6e0035c39e9db77bd5dd1557f9`
- **Report status:** TESTING
- **Date:** 2026-12-02
- **Builder:** OpenAI GPT-5.6 Sol

## Frozen product scope

The product candidate changes only the ADR-0008-authorized provenance Python paths, project-owned provenance metadata, feature-local documentation/status, and no gameplay/Godot configuration. The isolated QA workflow lives only on `qa/p0-f05-provenance` and is excluded from the product candidate/main history.

## Automated regression baseline

Product PR Governance run [46876204704](https://github.com/rua-den/ash-requiem/actions/runs/46876204704) passed on the exact candidate. The run reported:

- canonical governance validation PASS;
- 29 Python governance regression tests PASS;
- focused provenance unit tests PASS.

## Isolated hosted provenance proof

QA workflow revision `2c00acd556694b394ec614ef78392adbac187c74` pins the same product candidate. Run [46876225673](https://github.com/rua-den/ash-requiem/actions/runs/46876225673) produced the required split outcome:

- `clean-candidate`: **SUCCESS**;
- `isolated-negative-controls`: **FAILURE by design**, after all assertions passed and the driver emitted `AR_P0_F05_NEGATIVE_VERIFIED`;
- clean artifact: `p0-f05-clean-46876225673`, artifact id `15600832950`;
- negative artifact: `p0-f05-negative-46876225673`, artifact id `15600332672`.

The verified driver also emitted:

- `AR_P0_F05_POSITIVE_CASE approved-intake PASS`;
- `AR_P0_F05_POSITIVE_CASE staged-repair PASS`;
- `AR_P0_F05_POSITIVE_CASE clean-range PASS`;
- exact negative diagnostics for missing/unknown license, proof, NC/ND, review-required terms, unregistered asset/source, header/ledger/notice mismatch, duplicates, malformed records, traversal, symlink, tracked ignored source, stale staged snapshot, unsafe intermediate range commit, and inactive-present removal behavior.

The aggregate QA run is red intentionally and is not product delivery CI.

## Required case matrix

| Case | Result | Evidence |
| --- | --- | --- |
| P0-F05-T01 | PASS | Product candidate canonical Governance and clean QA job; project-owned baseline rows/ledger accepted. |
| P0-F05-T02 | PASS | Canonical disposable approved MIT source + CC0 asset control: `approved-intake PASS`. |
| P0-F05-T03 | PASS | Missing license, unknown license and missing proof each rejected with exact diagnostic. |
| P0-F05-T04 | PASS | NC and ND rejected; GPL/review-required terms fail closed. |
| P0-F05-T05 | PASS | Unregistered asset/source and header/ledger/notice mismatches rejected. |
| P0-F05-T06 | PASS | Duplicate, malformed, traversal, scoped symlink and tracked ignored-source controls rejected. |
| P0-F05-T07 | PASS | Staged invalid snapshot rejected despite working-copy repair; repaired index passes. Unsafe intermediate range commit remains rejected after later removal; clean approved range passes. |
| P0-F05-T08 | PASS | REMOVED item still present rejects; actual clean removal passes; unsafe historical range remains detectable. |
| P0-F05-T09 | PASS | Same pinned product SHA observed as hosted clean success and marker-verified expected failure on isolated QA branch. |
| P0-F05-T10 | PENDING | Candidate-specific Godot regressions and full scope/provenance review are handed to @milo. |

**Passed case IDs so far:** P0-F05-T01 through P0-F05-T09.

## Remaining acceptance work

T10 must run on the exact candidate with verified Godot `4.7.2.stable.official.ed1daf0bf`: canonical full checks with Godot, bounded P0-F02 bootstrap, P0-F03 convention validator and P0-F04 default harness. Then perform the full candidate scope/semantic review, complete DoD, synchronize PASS evidence, and verify required product delivery Governance on the final PR head and main.

No T10 or final PASS is claimed by this report.
