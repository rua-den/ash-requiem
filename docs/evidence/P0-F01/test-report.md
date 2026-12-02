# P0-F01 Test Report — Final Governance Candidate

- **Feature:** P0-F01 — Governance and goal lock
- **Report status:** PASS
- **Tested implementation candidate:** `4f282633ea59f0a621b46f6273b640ab1f0dd6f1`
- **Delivered evidence head:** `567f1dc54cd7f1c5ec374005fb1d9b65dc72bfe4`
- **Date:** 2026-12-02
- **Scope:** governance and documentation only; Godot checks are intentionally not applicable

## Commands

Local/candidate contract:

```text
python3 scripts/validate_project.py --all
python3 -m unittest discover -s scripts -p 'test_*.py' -v
```

Remote delivered-range command:

```text
python scripts/run_checks.py --governance-only --base-ref 8293fd2ec3b8d001fea451ad9eb7fd59f974478e
```

## Results

- Candidate complete-tree governance validation: PASS.
- Remote range-based governance validation: PASS.
- Governance regression suite: PASS — 25/25.
- Workflow run: `46815529996`.
- Godot/gameplay checks: NOT REQUIRED because `project.godot` is intentionally absent in P0-F01.

## Required case-ID results

| Case ID | Result | Proof |
|---|---|---|
| P0-F01-T01 | PASS | goal, exact phase/feature IDs, dependencies, active feature, and status/spec tests |
| P0-F01-T02 | PASS | READY requires readiness identity, verdict/report, and planned spec test IDs |
| P0-F01-T03 | PASS | completion gate rejects missing passed cases, failed review, open findings, stale identity, or incomplete DoD |
| P0-F01-T04 | PASS | gate-backed batched PASS accepted; incomplete gate rejected |
| P0-F01-T05 | PASS | expanded required/protected contracts, templates, CI, hooks, and governance modules checked |
| P0-F01-T06 | PASS | owner record required; same-push ADR cannot authorize; pre-existing authorization works; accepted ADR immutable |
| P0-F01-T07 | PASS | remote range policy checks every commit and commit subject |
| P0-F01-T08 | PASS | malformed JSON, deletion, provenance, and production-to-spike bypasses rejected |

## Fixed findings with regression coverage

1. Batched delivery/state-machine contradiction.
2. Stale or weak evidence identity.
3. Incomplete canonical protection.
4. File-existence-only READY/PASS validation.
5. Same-push ADR self-authorization.
6. P0-F01/P0-F05 ownership overlap.
7. Remote commit-message gap.
8. Goal wording ambiguity.

## Evidence integrity

- [x] Candidate SHA exists in repository history.
- [x] Delivered head contains the evidence linked by project status.
- [x] Remote CI validated the full base-to-head range.
- [x] All mandatory governance cases passed.
- [x] No mandatory test is skipped or quarantined.
- [x] No gameplay or Godot check is falsely claimed.

## Verdict

- **Report status:** PASS
- **Candidate:** `4f282633ea59f0a621b46f6273b640ab1f0dd6f1`
- **Remote CI:** PASS
- **Next recommendation:** mark P0-F01 PASS and assess P0-F02 through its separate readiness gate.
