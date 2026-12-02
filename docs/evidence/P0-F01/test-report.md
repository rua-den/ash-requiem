# P0-F01 Test Report — Governance Hardening Candidate

- **Feature:** P0-F01 — Governance and goal lock
- **Report status:** PASS
- **Tested candidate:** `4f282633ea59f0a621b46f6273b640ab1f0dd6f1`
- **Date:** 2026-12-02
- **Tester:** OpenAI GPT-5.6 Pro, clean local candidate tree
- **Scope:** governance/docs only; Godot checks intentionally not applicable

## Commands

```text
python3 scripts/validate_project.py --all
python3 -m unittest discover -s scripts -p 'test_*.py' -v
```

## Results

- Complete-tree governance validation: **PASS**
- Governance regression suite: **PASS — 25/25**
- Godot/gameplay checks: **NOT REQUIRED** because `project.godot` is intentionally absent in P0-F01

## Required case-ID results

| Case ID | Result | Proof |
|---|---|---|
| P0-F01-T01 | PASS | goal, exact phase/feature IDs, dependency, active-feature and status/spec tests |
| P0-F01-T02 | PASS | READY gate is mandatory; readiness identity/verdict/report and spec test IDs validated |
| P0-F01-T03 | PASS | completion gate rejects missing passed cases and failed review/DoD; candidate/report markers checked |
| P0-F01-T04 | PASS | gate-backed batched PASS accepted; incomplete gate rejected |
| P0-F01-T05 | PASS | expanded required/protected contracts, templates, CI, hooks and governance modules checked |
| P0-F01-T06 | PASS | owner record required; same-push ADR cannot authorize; pre-existing authorization works; accepted ADR immutable |
| P0-F01-T07 | PASS | remote range policy checks each commit, including commit-subject validation |
| P0-F01-T08 | PASS | malformed JSON, deletion, provenance and production-to-spike bypasses rejected |

## Findings fixed and regression-covered

1. Batched delivery/state-machine contradiction: fixed by completion-gate-backed direct PASS transitions.
2. Stale/weak evidence identity: fixed by candidate SHA, test-ID, report-marker, review and DoD gate validation.
3. Incomplete canonical protection: fixed by expanded required/protected patterns.
4. File-existence-only READY/PASS: fixed by `gate.json` verdict and identity checks.
5. ADR self-approval: fixed by base-pre-existing authorization and accepted-ADR immutability.
6. P0-F01/P0-F05 overlap: fixed in ADR-0004, enforcement contract and a dedicated P0-F05 spec.
7. Remote commit-message gap: fixed by per-commit range validation.
8. Goal wording ambiguity: fixed by exposing the exact machine-locked statement in the charter.

## Known external limitation

GitHub branch/ruleset enforcement remains a repository-administration trust boundary. The workflow detects invalid pushed commits, but repository settings determine whether a failed check blocks direct updates.

## Verdict

- **Report status:** PASS
- **Candidate:** `4f282633ea59f0a621b46f6273b640ab1f0dd6f1`
- **Next recommendation:** clean-context scope/DoD review, one batched push with evidence, then remote range-based CI verification.
