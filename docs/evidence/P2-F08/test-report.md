# P2-F08 exact candidate test report

- **Feature:** P2-F08
- **Tested candidate/commit:** `d8e2bf319a0c61edf1cc2f28d73a3c64bd87c274`
- **Report status:** PASS
- **Base:** `a850ae7f981c36d77b7233af0316638d5b058a0b`
- **Tree:** `7c0811f655bf9c79d1afdb24a1a94b53dd5053fe`

Native Godot 4.7.2 Windows Development, D3D12 Forward+, NVIDIA RTX A1000 Laptop GPU, 1280×720 and 60 Hz physics. The three cap runs measured 29.999 / 59.921 / 116.888 FPS with 6 / 6 / 6 consecutive seconds in tolerance. Each passed the full 480-tick action/hit and F07 inherited transition checks. T07 was captured separately with a fixed frame rate. Two captures with post-action focus-loss events were preserved in rejected subfolders. The accepted capture had no focus reset and matched the full replay state. [Hashed artifacts](verified-artifacts.json)

```text
python scripts/run_checks.py --all --require-godot --base-ref a850ae7f981c36d77b7233af0316638d5b058a0b
Godot --headless --path <exact archive> --editor --quit
Godot --headless --path <exact archive> --script res://tests/test_runner.gd
Godot --headless --path <exact archive> --script res://tests/p0_f03/validate_conventions.gd
Godot --headless --path <exact archive> --export-debug "Windows Development" <exe>
<bootstrap-console> --rendering-driver d3d12 --audio-driver Dummy -- --smoke-test
<lab-console> --resolution 1280x720 --rendering-method forward_plus --rendering-driver d3d12 --disable-vsync --audio-driver Dummy --max-fps <30|60|120> -- --p2-f06-replay --p2-f06-log-name=<tag>
<lab-console> <same native backend and display> --fixed-fps 60 --write-movie <hit-replay.avi> -- --p2-f06-replay --p2-f06-log-name=<tag>
<lab-console> <same native backend and display> --max-fps 60 --quit-after 540
```

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | --- | --- |
| P2-F08-T01 | B/C | Real overlap and once-per-instance damage | Two hurtboxes deduplicate to one immutable event. New instance and reset permit a fresh hit. | PASS | 4 assertions | `runner.log` |
| P2-F08-T02 | C/D | Bounded real physics sweep | Supported forward and reverse crossings hit. Invalid travel, saturation and stale anchors fail closed. | PASS | 7 assertions | `runner.log` |
| P2-F08-T03 | C/D | Receiver identity and stable order | Both insertion orders agree. Self, ally, invalid/disabled/dead targets and ambiguous IDs are covered. | PASS | 8 assertions | `runner.log` |
| P2-F08-T04 | B/C | Half-open windows and multi-hit resets | Exact closing boundary skips query. Late arrivals, ordinary dedup and separated reset windows match the contract. | PASS | 4 assertions | `runner.log` |
| P2-F08-T05 | C/D | Real player movement and collector attack | W and J through the player collector hit for 10. Debug visibility and fresh restart match. | PASS | 5 assertions | `runner.log` |
| P2-F08-T06 | D/F | Measured 30/60/120 native replay | 480 exact action/hit rows match across the achieved caps. The F07 action and movement trace matches. Tick 36 is the sole accepted hit. | PASS | 480 ticks per cap | `replay-comparison.json` |
| P2-F08-T07 | E/F | Independent native visual proof | Movement, stationary dummy, authored swing and health 100 to 90 agree with telemetry. | PASS | 480 native frames | [Visual record](playtest-report.md) |
| P2-F08-T08 | A/F | Full regression and exact native launch | Full wrapper, nine Godot groups, seven conventions, Windows export and both the standalone bootstrap and interactive lab launch passed. | PASS | Exact archive | `run-checks.log`, `windows-smoke.log` |

## 15. Verdict

- **Mandatory case count:** 8
- **Passed:** 8
- **Failed:** 0
- **Skipped/quarantined:** 0
- **Verdict:** PASS
