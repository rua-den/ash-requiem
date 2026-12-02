# P0-F05 Test Report

- **Feature:** P0-F05 — Provenance enforcement hardening
- **Candidate:** `569d7d03775bd5066a3dbf8004b153eb735f0e5b`
- **READY/ADR base:** `27d972ab7cc85d6e0035c39e9db77bd5dd1557f9`
- **Report status:** TESTING
- **Date:** 2026-12-02
- **Builder:** OpenAI GPT-5.6 Sol

## Candidate and regression baseline

Product Governance run [46876711325](https://github.com/rua-den/ash-requiem/actions/runs/46876711325) passed on the exact candidate. It reported canonical governance PASS and **30** governance/provenance regression tests PASS, including `test_worktree_presence_and_type_are_independent_from_index`.

The candidate differs from the earlier QA candidate by the reviewed worktree-snapshot fix and its regression controls. Tracked worktree deletion and unstaged type mutation now derive existence/type from the actual working tree rather than the index.

## Final isolated hosted provenance proof

QA workflow revision `fefb5dae072f58426cb80afc89c45a5a8da970c2` pins the exact candidate. Run [46876808968](https://github.com/rua-den/ash-requiem/actions/runs/46876808968) produced:

- `clean-candidate`: **SUCCESS**;
- `isolated-negative-controls`: **FAILURE by design** after `AR_P0_F05_NEGATIVE_VERIFIED`;
- clean artifact `p0-f05-clean-46876808968` (id `15602195005`);
- negative artifact `p0-f05-negative-46876808968` (id `15600506957`).

Canonical positive controls:
- approved third-party-like synthetic intake PASS;
- staged manifest+ledger repair PASS;
- clean approved commit range PASS;
- index retains an unstaged-deleted tracked file PASS;
- index retains the original regular type after an unstaged worktree symlink mutation PASS.

Canonical negative controls:
- missing/unknown license and missing proof;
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

All emitted their expected `PROV_*` diagnostics. Infrastructure/setup mismatch would have exited 2 and omitted the verification marker.

## Required case matrix

| Case | Result | Evidence |
| --- | --- | --- |
| P0-F05-T01 | PASS | Exact candidate canonical clean validation and registered project-owned baseline. |
| P0-F05-T02 | PASS | Canonical approved MIT source + CC0 asset disposable control. |
| P0-F05-T03 | PASS | Missing license, unknown license and missing proof rejected independently. |
| P0-F05-T04 | PASS | NC/ND rejected and review-required license fails closed. |
| P0-F05-T05 | PASS | Unregistered material plus source-header, ledger and notice mismatch controls. |
| P0-F05-T06 | PASS | Duplicate, malformed, traversal, scoped symlink and tracked ignored-path controls. |
| P0-F05-T07 | PASS | Staged invalid snapshot cannot be repaired by unstaged metadata; corrected staged state passes. Unsafe historical commit remains rejected after removal; clean range passes. Worktree deletion/type mutation is separated from the unchanged index. |
| P0-F05-T08 | PASS | Inactive-present fails; clean removal passes; historical unsafe snapshot remains detectable. |
| P0-F05-T09 | PASS | Same pinned product candidate observed as clean hosted success and marker-verified expected failure on isolated QA branch. |
| P0-F05-T10 | PENDING | Candidate-specific Godot regressions and final full-diff review. |

**Passed case IDs:** P0-F05-T01 through P0-F05-T09.

## Fix/retest history

1. Initial QA found an over-specified duplicate expectation; test expectation corrected.
2. Positive staged repair exposed that manifest and ledger must be repaired atomically; fixture corrected, scanner correctly rejected the mismatch.
3. @milo source review identified worktree inventory using index presence/type for tracked entries. This was accepted as MAJOR, fixed in the scanner, and covered by both unit and canonical hosted worktree-vs-index controls.
4. Product Governance and the entire hosted provenance QA matrix were rerun on the current candidate after the fix.

## Remaining acceptance work

P0-F05-T10 must pass on the exact candidate using verified Godot `4.7.2.stable.official.ed1daf0bf`. The earlier cloud run on a prior head passed functional regressions but emitted an editor-only ObjectDB snapshot directory ERROR, so it is not accepted as strict T10 proof. Final review, scope audit and DoD remain pending until a clean candidate-specific T10 result is recorded.
