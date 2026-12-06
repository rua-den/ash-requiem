# P2-F05 test report

- **Feature:** P2-F05
- **Tested candidate/commit:** `688d8255abfc0af9d18d5081d2b0c516c269fae2`
- **Report status:** PASS
- **Tree:** `ce262b84795b0bc99f519c906e48eb5233b3a5e0`
- **Base:** `1185f41380c935dc5c98182d684cec096ae0a41b`

## Environment and commands

Windows, pinned Godot `4.7.2.stable.official.ed1daf0bf`, NVIDIA RTX A1000 Laptop GPU, Windows Development export, D3D12 Forward+. Use the exact frozen product SHA. The Godot probe uses deterministic data fixtures and the canonical runner seed 20261202. Artifacts are in `D:/stu/repo/ash/ash-requiem-artifacts/P2-F05/688d825`.

```text
python scripts/run_checks.py --all --require-godot --base-ref 1185f41380c935dc5c98182d684cec096ae0a41b
Godot --headless --path <exact archive> --editor --quit
Godot --headless --path <exact archive> --script res://tests/test_runner.gd
Godot --headless --path <exact archive> --script res://tests/p0_f03/validate_conventions.gd
Godot --headless --path <exact archive> --export-debug "Windows Development" <exe>
ASH-Requiem-P2-F05.console.exe --rendering-driver d3d12 --audio-driver Dummy -- --smoke-test
```

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | --- | --- |
| P2-F05-T01 | B/C | Authored resource deserializes and validates | Fixture ID/binding, windows, transitions, curve, target, payload, tags and policy matched. Validator accepted the action set | PASS | 11 assertions | `runner-exact.log` |
| P2-F05-T02 | B | Invalid identity/bindings fail with ordered diagnostics | Null, blank, unresolved and duplicate entries were rejected. Ambiguous destinations failed in both transition lists | PASS | 8 assertions | `runner-exact.log` |
| P2-F05-T03 | B | Reject invalid phase or interval and accept exact containment | Negative, non-finite, zero and overflowing durations, reversed/empty/non-finite windows, immediately outside bounds and overlap were rejected. Nominal decimal bounds passed | PASS | 10 assertions | `runner-exact.log` |
| P2-F05-T04 | B | Authored transitions resolve only where declared | Blank, duplicate, self, unknown and missing-queue routes failed. Declared follow-up and cancel to the same legal destination passed | PASS | 7 assertions | `runner-exact.log` |
| P2-F05-T05 | B | Enforce authored multi-hit/reset consistency | Rejected reset-only, undeclared reset, single-window or touching multi-hit. Accepted legal single-hit and explicit separated multi-hit | PASS | 6 assertions | `runner-exact.log` |
| P2-F05-T06 | B | Reject malformed schema and preserve ordered, nonmutating validation | Curve, target, payload, tag, constraint and context diagnostics matched. Repeated invalid result and subsequent valid result matched expectations | PASS | 11 assertions | `runner-exact.log` |
| P2-F05-T07 | A/F | Candidate and prior regression checks pass, Windows export opens cleanly | 114 governance regressions, 6 harness groups, 7 convention cases, clean export and both native bootstrap markers | PASS | Exact candidate wrapper plus exact archived standalone launch | `run-checks.log`, `conventions.log`, `windows-export.log`, `windows-smoke.log` |

## Evidence integrity and bounds

Windows executable SHA256 is `b2ef088501c8d6af94634936f49c0b8ea0fb7fa77b3039ee0fca5a5b191543ef`. The exact archive import, export and native launch logs contain no unexpected error or warning. The machine-verifiable feature does not run a render cadence or physical input scenario. Earlier native selector replay is recorded separately in [handoff](handoff.md).

Candidate `65ea8fa4833aae97d168fa4ae2484a5d407b24a6` passed the harness and standalone checks, but R02 and R03 exposed schema-order and test coverage gaps. The new runner was executed from the replacement exact archive, and the full wrapper, conventions and Windows native export were rerun. A PowerShell attempt on the earlier candidate stopped on normal Python unittest stderr. The retry captured stdout and stderr directly and exited 0. That earlier result is diagnostic only.

## 15. Verdict

- **Mandatory case count:** 7
- **Passed:** 7
- **Failed:** 0
- **Skipped/quarantined:** 0
- **Verdict:** PASS
