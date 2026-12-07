# P2-F09 exact candidate test report

- **Feature:** P2-F09
- **Tested candidate/commit:** `7a0b7a0f209814b70a972b78f1fc57cda0d1c3d0`
- **Report status:** PASS
- **Base:** `75d484e910b1ece9c5a163f91b423e0ea5801e5b`
- **Tree:** `b58e267fc5929d8bc4c3c3e4844f59e60948de88`

Native Godot 4.7.2 Windows Development on D3D12 Forward+, NVIDIA RTX A1000 Laptop GPU, 1280×720 and 60 Hz physics. The measured FPS were 30.031 / 59.908 / 116.514 with six consecutive seconds per cap in tolerance. All enabled runs and the fixed movie matched a 480-tick action, hit and clock hash. The feedback-off comparison used the same executable and preserved the accepted event dictionary. [Exact artifacts](verified-artifacts.json)

Input during hitstop preserved its original sequence and was evaluated at tick 40 on resume. The authored queue rejected it as ineligible. The receiver had one accepted hit at tick 36 and 90 final health. With feedback off, the corresponding rule applied at tick 37. Recovery and natural end likewise advanced three ticks earlier. [Transition record](verified-artifacts.json)

```text
python scripts/run_checks.py --all --require-godot --base-ref 75d484e910b1ece9c5a163f91b423e0ea5801e5b
Godot --headless --path <exact archive> --editor --quit
Godot --headless --path <exact archive> --script res://tests/test_runner.gd
Godot --headless --path <exact archive> --script res://tests/p0_f03/validate_conventions.gd
Godot --headless --path <exact archive> --export-debug "Windows Development" <exe>
<bootstrap-console> --rendering-driver d3d12 --audio-driver Dummy -- --smoke-test
<lab-console> --resolution 1280x720 --rendering-method forward_plus --rendering-driver d3d12 --disable-vsync --audio-driver Dummy --max-fps <30|60|120> -- --p2-f06-replay --p2-f06-log-name=<tag>
<lab-console> <same native configuration> --max-fps 60 -- --p2-f06-replay --p2-f06-log-name=<tag> --p2-f09-feedback-off
<lab-console> <same native configuration> --fixed-fps 60 --write-movie <hitstop-replay.avi> -- --p2-f06-replay --p2-f06-log-name=<tag>
<lab-console> <same native configuration> --max-fps 60 --quit-after 540
```

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | --- | --- |
| P2-F09-T01 | B | Local clock boundaries and nested requests | Invalid values rejected. Whole 60 Hz ticks, next-tick arming and max-deadline policy match both request orders. | PASS | 6 assertions | `runner.log` |
| P2-F09-T02 | C | Real accepted hit with feedback on/off | One accepted event matches in both modes. Whiff and unrelated receivers remain outside the hold. | PASS | 5 assertions | `runner.log` |
| P2-F09-T03 | C/D | Buffer during hold, resume action and sweep | Real player moves and attacks. Held edge retains timing, then the runner handles it once. Aged edge expires. The resumed query anchors at the current location. | PASS | 5 assertions | `runner.log` |
| P2-F09-T04 | C/D | Reset and restart during local hold | Reset clears participants, query history and health state. A fresh attack can hit and unrelated clocks continue. | PASS | 4 assertions | `runner.log` |
| P2-F09-T05 | D/F | Measured native 30/60/120 replay and off parity | The three exact 480-tick action/hit/hold hashes match. Feedback off preserves accepted payload and 10 damage with no hold. | PASS | 480 ticks per cap plus off | `replay-comparison.json` |
| P2-F09-T06 | E/F | Independent native pose, hold and resume | Decoded native footage and exact trace agree on movement, hit, held participant poses, continuing camera/HUD and resume. | PASS | 480 native frames at fixed 60 FPS | `playtest-report.md` |
| P2-F09-T07 | A/F | Full regression and native Windows build | 114 Python checks, 10 Godot groups, 7 conventions, Windows export, bootstrap and normal hitstop lab launch passed. | PASS | Exact archive and native launch | `run-checks.log` |

## 15. Verdict

- **Mandatory case count:** 7
- **Passed:** 7
- **Failed:** 0
- **Skipped/quarantined:** 0
- **Verdict:** PASS
