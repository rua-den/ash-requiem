# P0-F05 Test Report

- **Feature:** P0-F05 — Provenance enforcement hardening
- **Candidate:** `5b6aea213b9362afe0674ad7d564c74b62b997fe`
- **READY/ADR base:** `27d972ab7cc85d6e0035c39e9db77bd5dd1557f9`
- **Report status:** TESTING
- **Date:** 2026-12-02
- **Builder:** OpenAI GPT-5.6 Sol

## Candidate and regression baseline

Product Governance run [46877534670](https://github.com/rua-den/ash-requiem/actions/runs/46877534670) passed on the exact candidate. Canonical governance passed and the Python suite reported **30** governance/provenance regression tests PASS, including the worktree/index separation regression.

The final candidate contains the reviewed worktree snapshot fix plus two additional fail-closed record checks required by the written contract: an APPROVED source reference must be an http(s) URL or a present canonical repository path, and commercial/modification/attribution treatment must be explicit YES/NO or TRUE/FALSE.

## Final isolated hosted provenance proof

QA workflow revision `f54cdd97b500844f48da915971a49351bc995b7d` pins the exact candidate. Run [46877619597](https://github.com/rua-den/ash-requiem/actions/runs/46877619597) produced:

- `clean-candidate`: **SUCCESS**;
- `isolated-negative-controls`: **FAILURE by design** after all checks passed and `AR_P0_F05_NEGATIVE_VERIFIED` was emitted;
- clean artifact `p0-f05-clean-46877619597` (id `15602215406`);
- negative artifact `p0-f05-negative-46877619597` (id `15600192858`).

Canonical positive controls:
- approved synthetic MIT source + CC0 asset PASS;
- staged manifest+ledger repair PASS;
- clean approved commit range PASS;
- index retains an unstaged-deleted tracked file PASS;
- index retains the original regular type after an unstaged worktree symlink mutation PASS.

Canonical negative controls:
- missing/unknown license and missing proof;
- invalid/missing source reference and non-explicit attribution treatment;
- NC/ND and review-required terms;
- unregistered asset/source;
- header/ledger/notice mismatch;
- duplicate/malformed record;
- path traversal;
- scoped symlink;
- tracked ignored source;
- stale staged snapshot;
- unsafe intermediate range commit after later removal;
- active tracked file missing only from working tree;
- tracked regular file replaced by worktree symlink without staging;
- inactive item still present.

All emitted the expected `PROV_*` diagnostics. Infrastructure/setup mismatch would have exited 2 and omitted the verification marker.

## Required case matrix

| Case | Result | Evidence |
| --- | --- | --- |
| P0-F05-T01 | PASS | Exact candidate canonical clean validation and registered project-owned baseline. |
| P0-F05-T02 | PASS | Canonical approved MIT source + CC0 asset disposable control. |
| P0-F05-T03 | PASS | Missing license, unknown license, missing proof and invalid source-reference treatment rejected. |
| P0-F05-T04 | PASS | NC/ND rejected and review-required license fails closed. |
| P0-F05-T05 | PASS | Unregistered material plus source-header, ledger and notice mismatch controls. |
| P0-F05-T06 | PASS | Duplicate, malformed, traversal, scoped symlink, tracked ignored-path and invalid explicit-treatment controls. |
| P0-F05-T07 | PASS | Staged invalid snapshot cannot be repaired by unstaged metadata; corrected staged state passes. Unsafe historical commit remains rejected after removal; clean range passes. Worktree deletion/type mutation is separated from the unchanged index. |
| P0-F05-T08 | PASS | Inactive-present fails; clean removal passes; historical unsafe snapshot remains detectable. |
| P0-F05-T09 | PASS | Same pinned product candidate observed as clean hosted success and marker-verified expected failure on isolated QA branch. |
| P0-F05-T10 | PENDING | Candidate-specific Godot regressions and final full-diff review. |

**Passed case IDs:** P0-F05-T01 through P0-F05-T09.

## Fix/retest history

1. Initial QA exposed an over-specified duplicate fixture expectation; expectation corrected.
2. Positive staged repair exposed that manifest and ledger must be repaired atomically; fixture corrected, while the scanner correctly rejected the inconsistent state.
3. @milo found a MAJOR worktree/index snapshot issue. It was fixed so worktree presence/type comes from the actual filesystem while the index remains independently readable. Canonical unit and hosted controls prove both views.
4. Advisor semantic review tightened source-reference validity and explicit attribution/right-treatment fields to match the accepted feature contract.
5. Product Governance and the complete isolated QA proof were rerun after every product-candidate change; only the final runs above count for acceptance.

## Remaining acceptance work

P0-F05-T10 must pass on this exact candidate with verified Godot `4.7.2.stable.official.ed1daf0bf`. An earlier cloud run on a superseded candidate passed functional checks but emitted an editor-only ObjectDB snapshot-directory ERROR and therefore is diagnostic only. Final scope/review/DoD remain pending until a clean candidate-specific T10 result and cold final review are recorded.
