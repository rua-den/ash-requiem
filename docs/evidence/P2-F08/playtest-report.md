# P2-F08 independent native visual verification

- **Feature:** P2-F08
- **Tested commit/build:** `d8e2bf319a0c61edf1cc2f28d73a3c64bd87c274`
- **Tester:** `/root/f04_video`, independent of implementation
- **Engine/build configuration:** Godot 4.7.2 Windows Development, native D3D12 Forward+, fixed 60 FPS movie
- **Hardware/display:** NVIDIA RTX A1000 Laptop GPU, 1280×720, 480 frames
- **Scenario/spec:** [P2-F08-T07 and native proof](../../features/P2-F08-hit-system.md#native-proof)

The observer matched decoded AVI frames against the native tick trace. The stationary red dummy and moving orange query debug sphere are distinct. The actor and authored yellow strike marker are visible. The accepted event records attack instance 1, target 101, window 0 and health 100 to 90 on tick 36. The remaining trace contains no accepted damage.

| Tick | Frame (zero-based) | Observation |
| --- | --- | --- |
| 20 | 19 | Player approaches stationary red dummy. Health 100, hits 0, query inactive. |
| 30 | 29 | Opener startup on instance 1. The actor, dummy, yellow strike marker and separate orange debug sphere are visible. |
| 36 | 35 | Opener active on instance 1. Receiver 101 takes 10 damage in window 0. Health 90, hits 1, query hit. |
| 37 | 36 | Later active frame. Health 90, hits 1, no additional overlap. |
| 41 | 40 | Authored swing remains visible during active, with no additional damage. |
| 54 | 53 | Follow-up startup on instance 2. Dummy remains stationary, health 90, hits 1. |
| 99 | 98 | Later opener finds no receiver. Health stays 90. |
| 480 | 479 | Final neutral state shows health 90 and hits 1 throughout the rest of the replay. |

The native replay injects software input through Godot's keyboard-event callback. A physical keyboard feel session remains separate. [Movie and telemetry hashes](verified-artifacts.json)

## Required manual cases

| Case ID | Scenario | Observed | Result | Artifact/log |
| --- | --- | --- | --- | --- |
| P2-F08-T07 | Inspect native movement, swing, stationary dummy and first hit | Authored pose and health/hit HUD match instance 1, receiver 101, tick 36, damage 10 and 100 to 90. No later damage | PASS | [manifest](verified-artifacts.json) |

## Decision

- **Verdict:** PASS
