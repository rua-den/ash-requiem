# P2-F06 candidate test report

- **Feature:** P2-F06
- **Tested candidate/commit:** `989b387c3240d15cf5c59d129f723b0169758ca6`
- **Report status:** PASS
- **Tree:** `0a7a3f87d94085e85840c8cc05380fc192cc5cc9`
- **Base:** `9d8950b9c49fa795215328f55224a753ef8f9404`

Tested with the checksum-verified Godot `4.7.2.stable.official.ed1daf0bf` editor and Windows Development x64 export template. Native runs used the NVIDIA RTX A1000 Laptop GPU at 1280×720, D3D12 Forward+, 60 Hz physics, and software-injected input through Godot's callback path. Raw data and digests are in the [artifact manifest](verified-artifacts.json).

## Commands

```text
python scripts/validate_project.py --all
python scripts/run_checks.py --all --require-godot --base-ref 9d8950b9c49fa795215328f55224a753ef8f9404
Godot --headless --path <exact source archive> --editor --quit
Godot --headless --path <exact source archive> --script res://tests/test_runner.gd
Godot --headless --path <exact source archive> --script res://tests/p0_f03/validate_conventions.gd
Godot --headless --path <exact source archive> --export-debug "Windows Development" <exe>
ASH-Requiem-P2-F06.console.exe --rendering-driver d3d12 --audio-driver Dummy -- --smoke-test
<lab-console> --resolution 1280x720 --rendering-method forward_plus --rendering-driver d3d12 --disable-vsync --audio-driver Dummy --max-fps <30/60/120> -- --p2-f06-replay --p2-f06-log-name=<unique-tag>
<lab-console> --resolution 1280x720 --rendering-method forward_plus --rendering-driver d3d12 --disable-vsync --audio-driver Dummy --fixed-fps 60 --write-movie <action-replay.avi> -- --p2-f06-replay --p2-f06-log-name=<unique-tag>
```

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | --- | --- |
| P2-F06-T01 | B/C | Fixed phase boundaries and terminal cleanup without signals | Accepted start at zero and sampled startup, active, recovery and neutral as authored | PASS | 5 assertions | `runner.log` |
| P2-F06-T02 | B/C | One legal reservation and one fresh follow-up | Queue and collector consumption behavior matched, including keyboard/controller event cases and fresh instance | PASS | 5 assertions | `runner.log` |
| P2-F06-T03 | B/C | Authored cancel and eligibility only | Window, input ordering, source and required target decisions matched | PASS | 7 assertions | `runner.log` |
| P2-F06-T04 | B/C | Interrupt and reset without stale action, queue or owned presses | Interruption and direct reset preserved unrelated intent, dropped owned stale presses and allowed a fresh instance | PASS | 9 assertions | `runner.log` |
| P2-F06-T05 | B/C | No held, repeated, stale or invalid execution | Ownership, invalid configuration, expired intent and reservation invalidation assertions passed | PASS | 23 assertions | `runner.log` |
| P2-F06-T06 | D/F | Matched tick state and 30/60/120 render cadence within 10% for at least five steady seconds | All action-state hashes matched for 480 ticks and expected queue/cancel outcomes. Retest achieved 30.002/60.005/120.020 FPS with 6 contiguous in-tolerance seconds each | PASS | Three native 480-tick retests | `t06-retest-2026-12-06T16-21-35-557Z/replay-comparison.json`, three matching trace files |
| P2-F06-T07 | A/F | Clean baseline regression, exact export and standalone bootstrap | Exact wrapper and editor/harness passed, 114 governance tests, 7 harness groups and 7 conventions. Standalone emitted both required bootstrap markers | PASS | Canonical checks and exact native smoke | `run-checks.log`, `conventions.log`, `windows-export.log`, `windows-smoke.log` |
| P2-F06-T08 | E/F | Independent native video and telemetry agree | Player displacement, queued follow-up ticks 45→54 and cancel ticks 105→106 matched the readable diagnostic state and instance changes | PASS | 480 frames, fixed 60 FPS | [Independent visual proof](playtest-report.md) |

## Cadence diagnosis

The achieved-rate proof compares native render timestamps after tick 60 and the full normalized action-state sequence. It requires the overall wall-time rate and at least five contiguous one-second bins within the agreed tolerance. The first measurements remain archived alongside the successful retest. The separate fixed-rate movie does not establish measured display cadence.

The known P2-F04 control on this machine also measured 83.091 FPS at cap 120. Preflight logs show repeated long frame gaps under both Vulkan and D3D12. Removing stale ASH lab processes, trying a separate render thread, and a temporary wake/high-priority trial did not restore a stable cadence. The unchanged executable, console launcher and lab override matched the archived SHA-256 values before the retest. The original D3D12 command and measurement window passed on the same Windows host after resumption without a system configuration or product change. The earlier slowdown was transient in these observations. Its root cause was not isolated. Retest raw logs and hashes are in `t06-retest-2026-12-06T16-21-35-557Z/` in the artifact manifest.

## 15. Verdict

- **Mandatory case count:** 8
- **Passed:** 8
- **Failed:** 0
- **Skipped/quarantined:** 0
- **Verdict:** PASS
- **Next state recommendation:** REVIEW
