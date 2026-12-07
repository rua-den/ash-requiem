# P2-F11 exact candidate test report

- **Feature:** P2-F11
- **Tested candidate/commit:** `74c5273fd20b619a23b80e9af218cff06b93eb99`
- **Report status:** PASS
- **Base:** `a1917c82acf00dfe90bbf37701aa7208eceac979`
- **Tree:** `b4c4b1beab4c2fdddfd54bcaffd046147d699909`

Godot 4.7.2 Windows Development, 1280×720, NVIDIA RTX A1000 Laptop GPU, D3D12 Forward+, 60 Hz physics, seed 20261202. Achieved 29.946 / 60.003 / 116.742 FPS with 6 / 6 / 6 consecutive seconds in tolerance. Native replay uses the inherited F10 scene and exact software keyboard schedule. [artifact manifest](verified-artifacts.json)

```text
python scripts/run_checks.py --all --require-godot --base-ref a1917c82acf00dfe90bbf37701aa7208eceac979
Godot --headless --path <exact archive> --editor --quit
Godot --headless --path <exact archive> --script res://tests/test_runner.gd
Godot --headless --path <disposable authored-damage mutation> --script res://tests/test_runner.gd
Godot --headless --path <exact archive> --script res://tests/p0_f03/validate_conventions.gd
Godot --headless --path <exact archive> --export-debug "Windows Development" <exe>
<bootstrap-console> --rendering-driver d3d12 --audio-driver Dummy -- --smoke-test
<lab-console> --resolution 1280x720 --rendering-method forward_plus --rendering-driver d3d12 --disable-vsync --audio-driver Dummy --max-fps <30|60|120> -- --p2-f10-replay --p2-f10-log-name=<tag>
<lab-console> <same backend> --fixed-fps 60 --write-movie <core-replay.avi> -- --p2-f10-replay --p2-f10-log-name=<tag>
<lab-console> <same backend> --max-fps 60 --quit-after 540
```

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | --- | --- |
| P2-F11-T01 | B/C | Canonical focused and integration coverage | All 12 canonical groups passed and the F11 probe appears as a named group. | PASS | 12 groups | `runner.log` |
| P2-F11-T02 | C/D | Real repeated action and reset | Software W/J on the real lab reaches dummy 101, lands one 10-damage hit per instance, preserves local hold, and clears transient state on reset. | PASS | Three fresh lab trials | `runner.log` |
| P2-F11-T03 | D/F | Repeated process determinism | All three independent headless process summaries match, including named group inventory and F11 checkpoints. | PASS | Three separate processes | `repeat-comparison.json` |
| P2-F11-T04 | D/F | Controlled authored damage regression | Disposable exact-source copy changed damage from 10 to 9. The named F11 damage assertion failed and the runner exited 1. Pristine candidate exits 0. | PASS | One bounded deliberate regression | `controlled-regression.json` |
| P2-F11-T05 | D/F | Native 30/60/120 software keyboard replay | Real Windows native replay produces matching 480-tick combat and overlay hashes, one hit and three held ticks. Existing F10 behavior matches. | PASS | 480 ticks per cap | `replay-comparison.json` |
| P2-F11-T06 | E/F | Independent native visual review | Visible approach, swing, hitstop and diagnostic state agree with raw telemetry. Software input. | PASS | 480 frames at fixed 60 FPS | `playtest-report.md` |
| P2-F11-T07 | A/F | Wrapper, prior regressions and Windows open | 114 governance tests, 12 Godot groups, seven conventions, debug export, native standalone bootstrap and normal lab launch passed. | PASS | Exact archive and native open | `run-checks.log` |

## Coverage against the P2 exit criteria

| Criterion | Automated coverage | Evidence |
| --- | --- | --- |
| Repeat a production attack against the dummy without duplicate damage, invalid target or stuck state | F04 selector scoring and invalidation, F06 transitions, F08 registry, F09 hitstop and F11 real repeated route and reset | Canonical groups and T02 |
| Production remains isolated from spikes | Governance static validator over verified product tree and range | T07 |
| Timing remains consistent across supported render rates | Three achieved native caps with matching fixed state | T05 |
| Gameplay diagnostics expose input, action phase/windows, target, instance and registry | F01 input, F07 action windows, F10 overlay owner-parity, F11 native visual witness | T01, T05, T06 |
| Core runs headlessly and in CI | Deterministic smoke plus focused F01 input, F02 motor, F03 camera, F04 target, F05 resource validity, F06 transitions, F07 animation, F08 hit, F09 hold, F10 overlay, and F11 integration. Actual exit propagation verified under a controlled regression | T01, T03, T04, T07 |

Phase P2 sign-off and P3 readiness use their own gate.

## 15. Verdict

- **Mandatory case count:** 7
- **Passed:** 7
- **Failed:** 0
- **Skipped/quarantined:** 0
- **Verdict:** PASS
