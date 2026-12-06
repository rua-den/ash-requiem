# P2-F02 motor test report

- **Feature:** P2-F02
- **Tested candidate/commit:** 52679df774b0b7d7ea2950d70df30d6a7833a464
- **Product tree:** `844589c64bc49113f1a95626d9d727ec2f06777e`
- **Report status:** PASS

## 1. Exact build

The product commit was fetched from GitHub and retested. Its tree is byte-identical to the local build source `dca80b1fcc4c47d1c0ea12a0928848996819b9e2`. The same Windows Development executable SHA-256 `CF42EB4F4B02FEB97A23FEA2225C1647D335A5D8B2327AA3C3A24AB59D0DD234` was used for the Windows replay and physical sessions. Artifacts in this report are relative to the preserved local directory `D:/stu/repo/ash/ash-requiem-artifacts/P2-F02/dca80b1`. The reviewer has access to the same files.

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | --- | --- |
| P2-F02-T01 | B/C | Planar screen-relative directions, bounded diagonal and preserved analog magnitude | Five vector and invalid-basis assertions passed; the invalid basis advances physics while rejecting intent | PASS | Five assertions | 52679df-runner.log |
| P2-F02-T02 | B/C | Bounded acceleration, speed reduction and braking | Top speed 5 m/s, partial input reaches 4.5 m/s on the first step, reversal bounded and braking meets the eight-tick and 0.36 m limits | PASS | Five assertions | 52679df-runner.log |
| P2-F02-T03 | C | Deterministic planar facing | Normal and opposite turns resolve consistently and neutral retains facing | PASS | Four assertions | 52679df-runner.log |
| P2-F02-T04 | C/D | Grounded slopes, bounded fall and landing | Seven slope and grounding assertions passed, including 44°, 45° and 46° physical contacts. Corrected lab route from default spawn climbs, falls and lands | PASS | Seven assertions and recovered scene route | 52679df-runner.log |
| P2-F02-T05 | C/D | Collision containment with direct and glancing input and recovery | Wall, corner escape and request envelope assertions pass with no traversal through geometry | PASS | Two assertions | 52679df-runner.log |
| P2-F02-T06 | C/D | Bounded one-tick motion request independent of ordinary input | Grounded request and explicit direction, omitted replacement and vertical rejection pass; recorded replays retain matching request and landing state | PASS | Three assertions and replay traces | 52679df-runner.log |
| P2-F02-T07 | C/D | Reset, focus loss and monotonic step handling | Invalid and duplicate ticks reject, focus and spawn reset clear stale movement, disabled composition preserves external replay ownership and spawn/free check passes | PASS | Six assertions including ten spawn/free cycles | 52679df-runner.log |
| P2-F02-T08 | C/D | Collector device removal and valid fallback | Gamepad input and button edges are observed, removal preserves keyboard fallback and reconnect needs fresh input | PASS | Five assertions | 52679df-runner.log |
| P2-F02-T09 | C/D | Real collector and motor seam, no combat edge consumption | Scene callback and fixed tick drive the motor with analog input; mapped attack edge is unconsumed | PASS | Two assertions | 52679df-runner.log |
| P2-F02-T10 | D | Repeat same fixed-tick state | Two clean 60 FPS processes matched all 600 sampled ticks exactly for position, velocity, facing and logical outcomes | PASS | Two 1800-tick runs, 600 sampled ticks per run | trace-60-b.jsonl |
| P2-F02-T11 | D/F | 30, 60 and 120 FPS real cadence and matching physics state | Four native process traces matched, with median FPS 30.015, 60.010, 60.020 and 116.564. All 29 full one-second windows per run met ±15%. Each run accepted 90 recorded motion requests | PASS | Four 30-second steady runs at 60 Hz physics | trace-120.jsonl |
| P2-F02-T12 | E/F | Two physical captures and owner observation under exact-build ADR-0027 | Physical telemetry records 158.998 seconds, corrected ascent and five takeoff/landing pairs. No matching video and other repetitions remain unobserved as recorded in the manual report | PASS | Two physical sessions | manual-fixed-60.jsonl |
| P2-F02-T14 | A/F | Runtime, regression, native export and provenance scope | Headless locked Godot imported and passed three fixtures with 3, 74 and 40 assertions; P0-F03 and P1 probes passed 7 and 56/10/8/7. Standalone bootstrap and lab launched on the same binary. Product uses no spike or external assets | PASS | One exact source rerun and two native entry points | standalone-motor.log |

## Ramp correction and artifact coverage

The owner previously reproduced a blocked ramp approach from the actual spawn on the earlier build. The scoped lab scene change lowers its low edge and connects its upper platform. The corrected W+A spawn probe ascended, crossed the platform, left the edge at sample 141 and landed at sample 160, all through the actual keyboard callback and player composition. The physical retest on the corrected build independently observed ascent and landing. The motor policy, tuning and no-stair behavior remain intact.

Raw replay files are `trace-30.jsonl`, `trace-60-a.jsonl`, `trace-60-b.jsonl` and `trace-120.jsonl`. Regression files are the `52679df-*.log` captures. Native package logs are `windows-export.log`, `standalone-bootstrap.log` and `standalone-motor.log`. The CLI scene argument rejected by the official template was replaced in the test copy with Godot's adjacent `override.cfg`. The project and executable remain byte-identical to the reviewed source and official export.

## 15. Verdict

- **Verdict:** PASS
