# P1-F03 Test Report

- **Feature:** P1-F03
- **Report status:** PASS
- **Tested candidate/commit:** `18656758b7d3a2d4cfc03cb2a9986dc033b58373`
- **Date/time:** 2026-12-05 ICT
- **Tester/agent:** Repository owner, Codex Sol and Luna, and independent visual reviewer `/root/pr16_visual_reviewer`
- **Engine version:** Godot `4.7.2.stable.official.ed1daf0bf`
- **OS/build:** Windows 11, native Win64 build
- **Hardware/input:** NVIDIA RTX A1000 Laptop GPU. The human playtest uses the existing keyboard control.
- **Related feature spec:** [P1-F03 scope and tests](../../features/P1-F03-one-hit-feel-and-hit-query-spike.md)

## 1. Acceptance and DoD coverage

The probe covers timing, displacement, collision sweep, receiver identity, hit and whiff, registry lifetime and presentation separation. The render check compares all probe outcomes across actual cap configurations and augments them with a visible runtime-path check. The manual and affected-regression gates are recorded separately below.

## 2. Scope tested

The complete candidate adds the allowed spike scene, controller, probe and README, changes the P1-F03 spec and project status, and adds only the three P1-F03 provenance rows to the manifest on the current main base. The two repairs change test diagnostics and explicit reset coverage. The spike controller and scene match the original PR head.

## 3. Environment and configuration

The project used Forward+ with Vulkan and 60 Hz physics. Rendered probe and standalone runtime samples used 30, 60 and 120 FPS caps with VSync forced off. Source trees were exported from the exact Git candidate into disposable directories and imported with the locked engine.

## 4. Commands

The original candidate used the following commands. The delivery candidate repeated the Godot commands with `18656758b7d3a2d4cfc03cb2a9986dc033b58373` checked out. Its range and governance reruns used the ADR-0019 main base `7c55fa84cf29707621d15895b6c650ce171473b6`. Section 7 and §10 record the resulting logs.

```text
python -B -X utf8 scripts/validate_project.py --all
python -B -X utf8 scripts/validate_project.py --base-ref bceeec2eef0ac3bfeef65f78879652e8932e80be
python -X utf8 scripts/run_checks.py --all --require-godot --base-ref bceeec2eef0ac3bfeef65f78879652e8932e80be
python3 -X utf8 scripts/run_checks.py --governance-only --base-ref bceeec2eef0ac3bfeef65f78879652e8932e80be
git diff --check bceeec2eef0ac3bfeef65f78879652e8932e80be ee28b2f3f9564ba621d24783cdb0f950f1a92309
Godot --headless --path <exact export> --editor --quit
Godot --path <exact export> --disable-vsync --max-fps <30|60|120> --print-fps --resolution 768x432 --position 20,20 --audio-driver Dummy --script res://spikes/hitfeel/hitfeel_probe.gd -- --ar-render-cap=<cap>
Godot --path <exact export plus disposable harness> --disable-vsync --max-fps <30|60|120> --print-fps --script <disposable qa_runtime_harness.gd>
Godot --headless --path <exact export plus disposable harness> --script res://qa_input_harness.gd
```

The harness spawned the actual spike scene with probe mode disabled, called `start_attack()` once after setup and observed the live physics process. It left the renderer running for 3.2 seconds after the attack. The original candidate's files were used directly and the helper was outside Git.

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | ---: | --- |
| P1-F03-T01 | Contract | Locked spike parameters | Mask 16, 0.55 m radius, 0.25 m spacing, 17 point cap, 16 collider cap and tuning match | PASS | Three probe processes | Rendered probe logs in §7 |
| P1-F03-T02 | Timing | STARTUP, ACTIVE, RECOVERY at 60 Hz | 6, 6 and 12 steps | PASS | Three probe processes | Rendered probe logs in §7 |
| P1-F03-T03 | Registry soak | One hit per attack across 100 executions | 100 unique instances and 100 events for primary, with registry retained until a new instance | PASS | 100 attacks per process | Rendered probe logs in §7 |
| P1-F03-T04 | Identity | Dedupe multiple hurtboxes by receiver | Two colliders for one receiver emitted one event, two receiver IDs emitted two events | PASS | Three probe processes | Rendered probe logs in §7 |
| P1-F03-T05 | Sweep | Endpoint misses and sweep hits once | Endpoint IDs empty, 17 samples, one event for primary | PASS | Three probe processes | Rendered probe logs in §7 |
| P1-F03-T06 | Hit/whiff | No events or feedback on a whiff | HIT with one event, WHIFF with zero events | PASS | Three probe processes | Rendered probe logs in §7 |
| P1-F03-T07 | Displacement/reset | Advance 0.90 m and reset deterministic state | X moved from -2.0 to -1.1, explicit reset restored -2.0 with empty registry | PASS | Three probe processes | Rendered probe logs in §7 |
| P1-F03-T08 | Feedback clock | Same authoritative hit and bounded local pause | ON paused three steps, OFF paused zero, both emitted one hit at 0.116667 s for primary and time scale stayed 1 | PASS | Three probe processes | Rendered probe logs in §7 |
| P1-F03-T09 | Render matrix | Equivalent authoritative results across measured caps | Actual 30/60/120 FPS at 60 Hz physics, identical probe result hash and phase/hit trace | PASS | Three probe launches and three live-runtime launches | Rendered and live-runtime logs in §7 |
| P1-F03-T10 | Manual | ADR-0019 owner observation, scripted keyboard input, independent rendered A/B and safe reset | Owner reported acceptable feel with slight delay. The automated controls completed the mechanical matrix and the independent reviewer passed all six visual dimensions, reset and debug. | PASS | 100 human swings observed, plus separate 20 ON, 20 OFF and 10 scripted whiffs | [Playtest report](playtest-report.md) |
| P1-F03-T11 | Regression/review | Canonical and affected checks plus full product diff | The delivery candidate passed range validation, 114/114 governance regressions on Windows and Linux, native Godot checks and independent seven-path product scope review. | PASS | Original and delivery candidates identified in §10 | Scope and regression evidence in §10 |

## 6. Manual scenario and scripted keyboard evidence

The exact product candidate was exported without changes to tracked files. A disposable supplemental fixture sent matching physical keyboard events through `Input.parse_input_event`, with probe mode disabled and the real `_physics_process` handling attack requests. It ran four alternating ten-hit batches, then the whiff, reset, scenario and debug checks. It did not invoke an attack method or step the action loop directly.

| Check | Scripted input result |
| --- | --- |
| HIT-S01 ON/OFF | 20 hits with presentation ON, 20 hits with OFF. ON produced three local pause steps and OFF produced none. |
| HIT-S02 | 10 completed whiffs and zero logical hit events. |
| Re-entry | 150 requests spread across startup, active and recovery caused no extra or queued attack. |
| Reset and debug | R restored IDLE and cleared registry, history, hitstop and camera impulse. Bracket navigation visited HIT-S03 and HIT-S04. F1 toggled debug twice. |

The locked Godot run exited 0 with no errors or warnings and printed `AR_P1_F03_INPUT_SUMMARY PASS hits_on=20 hits_off=20 whiffs=10 reentry_attempts=150`. The orchestrator reproduced the same markers and exit status in a separate run. The fixture SHA-256 is `16102593fefac3913e127226d89c91c5e07f9d97d34b5a802cd16c2d3e70c272`. Raw log SHA-256 values are `35877d1a639a9d49abbf0a819f6da807a4b1b8ff2e38255663f04d586b7437ff` and `881bd8997d038448c3501c5b2de368f61d44903e4f32558600897cf405697344`. [Human observations and limits](playtest-report.md)

## 7. Timing/render-rate matrix

All three rendered probe runs exited 0, emitted `AR_P1_F03_PROBE_SUMMARY PASS cases=8` and produced result hash `3641841320`. The parsed result key and complete phase/hit marker stream matched byte-for-byte across the three logs. The SHA-256 of that normalized stream is `4a173d70df008a931fbebbc6b80e152f940b88851c01793f9d255df97e6ffbe9`. The short probe only printed actual FPS at 30. The separate live-physics runs below measured render cadence for all caps.

| Requested cap | Actual FPS samples | Authoritative phase times (s) | Logical hit | Probe log SHA-256 | Live runtime log SHA-256 |
| --- | --- | --- | --- | --- | --- |
| 30 | 30, 30 | 0.0, 0.1, 0.2, 0.4 | Instance 1, primary, 0.116667 s, damage unit 1 | `530dcb71a979df5011337a99c67b110487cc7029654563398ff107bb79ee5e04` | `fb2afe710ffb69dbd865c8c62616171b2feebf3fb6e417a7e195c5504856ad32` |
| 60 | 60, 60 | 0.0, 0.1, 0.2, 0.4 | Instance 1, primary, 0.116667 s, damage unit 1 | `e8c4a67b6a0ae8df3a22aaca03cc4c00ca270c7ab11c22145008e12693271f2b` | `e8207c36bd3fae8b6baefa2f6a18935f50d487e25048de47ab332ef7c41e2b2d` |
| 120 | 120 | 0.0, 0.1, 0.2, 0.4 | Instance 1, primary, 0.116667 s, damage unit 1 | `e424a9a3abc54bdd0e3ad6ccabd08cefe00861ccce98361478cc9ab4a9f78408` | `c0e4de570a11f3e631762c119161a54170210e036a476c1e32681ee254fd5f2f` |

Each live run reported the effective cap and physics rate, one landed hit and final IDLE at 0.4 s. All six runs were free of Godot errors and warnings. Frame-sampled HUD snapshots varied with render timing. Authoritative phase and hit events matched. The disposable harness SHA-256 is `040fbe21301178503c145bb55bf4c3bc2f02ce7146b81ce47c010abfc94a0798`.

The preceding runs tested local candidate `ee28b2f3f9564ba621d24783cdb0f950f1a92309`. The delivery candidate `18656758b7d3a2d4cfc03cb2a9986dc033b58373` shares the byte-identical tracked runtime and probe. The exact delivery candidate repeated all six Godot runs in `D:/temp/ash-pr16-deliver-1865675-matrix`. Live FPS observations were 29, 60–61 and 115 under the respective 30, 60 and 120 caps, with 60 Hz physics throughout. The three probes each passed eight cases with result key hash `3641841320` and normalized phase/hit SHA-256 `4a173d70df008a931fbebbc6b80e152f940b88851c01793f9d255df97e6ffbe9`. The live phase/hit trace matched across the three runs with SHA-256 `5817bcef7196e6deff3eae056ca532f94933b9ac2a423426e40c68270936cf81`. The report uses the original live sessions' exact measured 30, 60 and 120 cadence and verifies the same authoritative events on the delivery candidate.

| Cap | Delivery probe log SHA-256 | Delivery live log SHA-256 |
| --- | --- | --- |
| 30 | `cf5721a90d312611436a1c643cd16dbd64d1e3fc35992aecb29fa7d3649b8e36` | `d0e23c902dc8e79f6b8a1b20a5b1af39eb7fc5f62ad84162bbdb763d5cee74f7` |
| 60 | `de148f9331d7beb52ea916ca03a22742aaea8b994f7a650b67d4d3d3470e7701` | `023ae4541612af6be25a7846f248e49fc636d31e60d730a995c8065420220a39` |
| 120 | `590c1f0f1d673e2b04d58170cb936e3e9007e0833070471bbc59fb3f1dfde825` | `f43f5f40e5790d72f1a1d7af59ba9e7babe48cf56f606a25d520edf4d33e676f` |

## 9. Failures and fixes during this cycle

- T05 at `35b05ff` attempted to interpolate an array as a list of format arguments, causing a runtime formatting error on the expected empty endpoint array. The fixed probe stringifies each array before interpolation. All three exact-candidate rendered runs were clean.
- T07 at `35b05ff` used repeat preparation and incorrectly expected the previous registry to clear. The fixed case uses explicit reset. T03 continues to exercise registry retention during repeat preparation.
- Concurrent provenance rows were reconciled in `f0c9699`. Rows AR-PO-0027 through AR-PO-0031 retain their original values and IDs.

## 10. Regression results

On original candidate `ee28b2f3f9564ba621d24783cdb0f950f1a92309`, native Windows canonical regression and Linux governance both passed 114/114 cases. Native Godot import, deterministic smoke, bounded bootstrap, seven P0-F03 convention checks and 56 P1-F01 camera checks passed. The independent static scope and fix verification covered the seven product paths. Final review must cover the assembled PR package.

| Validation | Result | Raw log SHA-256 |
| --- | --- | --- |
| Native canonical checks with committed range, governance 114/114 and Godot | PASS | `986f1183f3c02957caeba63676cf963b7e15358f3c8102b0adfb49efbd37fd6b` |
| Bounded bootstrap and frame-ready | PASS | `edf0dd31c3ac1ca6f5138180eac76ba5fd929b34548ed485759b6b369ab02f11` |
| P0-F03 convention checks, 7/7 | PASS | `988758574d4d32e436669817da3420498851147f49222eb6c815a9a0f3a72587` |
| P1-F01 camera probe, 56/56 | PASS | `3e93c9d5cbcf78a4e7d71185dae62de816a6899e849f10c5233101c4114cdd0f` |

On delivery candidate `18656758b7d3a2d4cfc03cb2a9986dc033b58373`, range validation, 114/114 governance regressions on Linux and Windows, Windows Godot import, deterministic smoke, bounded bootstrap, all seven convention cases and all 56 camera cases passed. The first Windows Python run had one false negative in `test_baseline`. The wrapper's child Python used CP1252 to read the goal statement's UTF-8 en dash, changing the decoded statement. Setting `PYTHONUTF8=1` resolved the environment mismatch with the same tracked bytes. The targeted suite passed 13/13 and the full rerun passed 114/114.

| Delivery check | Raw log SHA-256 or location |
| --- | --- |
| First Windows wrapper run, including locale failure | `23ae4a6abcfdc13a9ab787b479a250975e723a9340377e550b43e8750115dd15` |
| Bounded bootstrap and frame-ready | `b881a8bcaf92946c2c9630b13c412e79eeebe869c6b94078e10c2f0463615086` |
| P0-F03 convention checks, 7/7 | `cc816328711932e9163f7e1c32d6d0dfc0bdd826f472f6a5822cad47fddaf5fb` |
| P1-F01 camera probe, 56/56 | `a1512607b6e7e4ead61b118ce47cd08e76f2fa5e518afb33413a5fe0f27c541b` |
| Linux governance regression, 114/114 | `2e78243972cbe88ed18823a4425279b258b2d845b3dde8a742029cc0c4d146aa` |
| Windows UTF-8 governance regression, 114/114 | `0049693c97c9b131e4e7c0ff471915405ef41e0a366673e4c3d848910e3d5f21` |

## 15. Verdict

- **Mandatory case count:** 11
- **Passed:** 11
- **Failed:** 0
- **Skipped/quarantined:** 0
- **Verdict:** PASS
- **Next state recommendation:** REVIEW
- **Notes:** The owner accepted [the gameplay decision ADR](../../decisions/ADR-0018-p1-f03-hit-and-feedback.md) on 2026-12-05 ICT. T10 passed under ADR-0019. The release gate also records the independent DoD review and required CI. For future runs, use scripted input for reproducible controls and record the source of required subjective judgments.
