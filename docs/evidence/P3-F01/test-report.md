# P3-F01 exact candidate test report

- **Feature:** P3-F01
- **Candidate:** `2589f184ba55767f303d542c00a0e7852f35600d`
- **Tree:** `c616d655e2095d63d3812793a2956ebc25b23487`
- **Base:** `bf869f648a3dafaa1c4051d43a9bc43437b47903`
- **Tested candidate/commit:** `2589f184ba55767f303d542c00a0e7852f35600d`
- **Report status:** PASS

Godot 4.7.2 Windows Development, 1280×720, NVIDIA RTX A1000 Laptop GPU, D3D12 Forward+, 60 Hz physics, seed 20261207. Achieved 29.953 / 59.946 / 116.478 FPS with 6 / 6 / 6 consecutive seconds in tolerance. [artifact manifest](verified-artifacts.json)

```text
python scripts/run_checks.py --all --require-godot --base-ref bf869f648a3dafaa1c4051d43a9bc43437b47903
Godot --headless --path <exact archive> --editor --quit
Godot --headless --path <exact archive> --script res://tests/test_runner.gd
Godot --headless --path <exact archive> --script res://tests/p0_f03/validate_conventions.gd
Godot --headless --path <exact archive> --export-debug "Windows Development" <exe>
<bootstrap-console> --rendering-driver d3d12 --audio-driver Dummy -- --smoke-test
<lab-console> --resolution 1280x720 --rendering-method forward_plus --rendering-driver d3d12 --disable-vsync --audio-driver Dummy --max-fps <30|60|120> -- --p3-f01-replay --p3-f01-log-name=<tag>
<lab-console> <same backend> --fixed-fps 60 --write-movie <light-chain-replay.avi> -- --p3-f01-replay --p3-f01-log-name=<tag>
<lab-console> <same backend> --max-fps 60 --quit-after 540
```

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | --- | --- |
| P3-F01-T01 | B/C | Grounded real W/J chain and authored resources | Real software W/J reached dummy 101. Contacts at ticks 36, 63 and 90 dealt 10, 12 and 16; health 62 and hit count 3. Separate marker angles and style events identify the attacks; both participants held for three ticks after each hit. | PASS | Headless integration | `runner.log` |
| P3-F01-T02 | B/C | Queue boundaries, held/echo/spam and current-step duplicate protection | Ticks 14 and 21/22 reject, ticks 15 and 20 reserve. Echo and mash add no second reservation. An extra J on the queued-start tick rejects, a later in-window J queues the finisher, and the finisher cannot reserve another attack. | PASS | Boundary fixtures | `runner.log` |
| P3-F01-T03 | C | Queued interruption, real receiver invalidation, reset and fresh replay | Focus interruption cleared real queued state. Killing the receiver before the successor transition dropped the reservation without stale damage. A software R reset restored health/hits and allowed a complete new combo in the same lab. | PASS | Real player and receiver | `runner.log` |
| P3-F01-T04 | B/C | Actual nonzero capped correction, raw ineligible aim, one latch and debug parity | An actual off-axis hit verified nonzero correction within 15°, retained across a later turning input. Separate dead/unavailable and far controls kept raw aim. Equivalent overlay on/off trials preserved hit, damage, style and latched direction. | PASS | Positive and negative controls | `runner.log` |
| P3-F01-T05 | D/F | Achieved 30/60/120 at fixed 60 Hz physics, identical non-render trace | Three hits at ticks 36, 63 and 90, holds 37–39, 64–66 and 91–93, final health 62. Matching 480-tick action/input/selection/hit traces. | PASS | 480 ticks per cap | `replay-comparison.json` |
| P3-F01-T06 | E/F | Independently observe exact native timing and readability | The independent observer verified readable J NOW prompts, same-frame queue acknowledgements, three different hit poses, a subtle but telemetry-confirmed dummy pulse, and stable neutral recovery. Software keyboard input. | PASS | Fixed 60 FPS Windows movie | `playtest-report.md` |
| P3-F01-T07 | A/F | Strict prior suite, provenance, Windows export/bootstrap/normal open | 114 governance tests, 13 Godot groups and seven conventions passed. Development export, standalone bootstrap and the normal combo lab opened successfully. | PASS | Exact archive and native open | `run-checks.log` |

## 15. Verdict

- **Mandatory case count:** 7
- **Passed:** 7
- **Failed:** 0
- **Skipped/quarantined:** 0
- **Verdict:** PASS
