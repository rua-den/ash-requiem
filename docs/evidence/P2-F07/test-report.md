# P2-F07 exact candidate test report

- **Feature:** P2-F07
- **Tested candidate/commit:** `2f56b5631de6b2106c04bdd63e770928c3abbccb`
- **Report status:** PASS
- **Base:** `b5729f87c6826b9903ac2c3d5ba001fd0b2cc32e`
- **Tree:** `3356d97f93a683a103d4095f419d8e4b3f937d26`

The archive uses the checksum-verified Godot 4.7.2 Windows toolchain. Windows Development export used native D3D12 Forward+ on the NVIDIA RTX A1000 Laptop GPU. Raw artifacts and executable SHA-256 are bound in the [manifest](verified-artifacts.json).

```text
python scripts/run_checks.py --all --require-godot --base-ref b5729f87c6826b9903ac2c3d5ba001fd0b2cc32e
Godot --headless --path <exact archive> --editor --quit
Godot --headless --path <exact archive> --script res://tests/test_runner.gd
Godot --headless --path <exact archive> --script res://tests/p0_f03/validate_conventions.gd
Godot --headless --path <exact archive> --export-debug "Windows Development" <exe>
<console> --rendering-driver d3d12 --audio-driver Dummy -- --smoke-test
<lab-console> --resolution 1280x720 --rendering-method forward_plus --rendering-driver d3d12 --fixed-fps 60 --write-movie <action-replay.avi> -- --p2-f06-replay --p2-f06-log-name=<tag>
```

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | --- | --- |
| P2-F07-T01 | B | Half-open authored window boundaries and normalized progress | Boundary and invalid input checks matched | PASS | 6 assertions | `runner.log` |
| P2-F07-T02 | B/C | Visual speed changes preserve runner state and windows | 0.5×, 1×, 2× preserve timeline and window indices. Actual method sentinel was never invoked | PASS | 9 assertions | `runner.log` |
| P2-F07-T03 | B/C | Missing clip diagnoses and replacement preserves state | Missing and rebound samples confirmed. Invalid rate retains prior rate | PASS | 3 assertions | `runner.log` |
| P2-F07-T04 | B/C | Clip selection and pose across movement and action | X/Z speed excludes vertical motion. Marker follows authored track and fresh instances restart presentation | PASS | 8 assertions | `runner.log` |
| P2-F07-T05 | A/F | Prior regression, exact native Windows export and bootstrap | 114 governance tests, 8 canonical groups, 7 conventions, native bootstrap markers, wrapper exit 0 | PASS | Exact archive and native launch | `run-checks.log`, `conventions.log`, `windows-smoke.log` |
| P2-F07-T06 | E/F | Visible native authored poses match action state | Independent inspection confirmed movement, opener, follow-up and cancel in actual footage. Full action state hash identical to F06 | PASS | 480 frames at fixed 60 FPS | [Native proof](playtest-report.md) |

## 15. Verdict

- **Mandatory case count:** 6
- **Passed:** 6
- **Failed:** 0
- **Skipped/quarantined:** 0
- **Verdict:** PASS
