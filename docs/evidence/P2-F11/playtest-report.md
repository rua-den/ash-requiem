# P2-F11 independent native visual verification

- **Feature:** P2-F11
- **Tested commit/build:** `74c5273fd20b619a23b80e9af218cff06b93eb99`
- **Tester:** `/root/f04_video`, independent observer
- **Engine/build configuration:** Godot 4.7.2 Windows Development, native D3D12 Forward+, fixed 60 FPS AVI
- **Hardware/display:** NVIDIA RTX A1000 Laptop GPU, 1280×720, 480 frames
- **Scenario/spec:** [P2-F11-T06](../../features/P2-F11-production-core-automated-tests.md#required-tests)

The reviewer decoded the exact 480-frame AVI and matched the label and scene to the archived trace. The inherited overlay remains labeled P2-F10. The release candidate's video witnesses are listed below.

| Tick | Frame (zero-based) | Observation |
| --- | --- | --- |
| 1 | 0 | Gameplay visible and overlay hidden. |
| 2 | 1 | F1 turns on readable inherited F10 telemetry. |
| 20 | 19 | W moves the actor toward dummy 101, health 100 and hits 0. |
| 30 | 29 | Opener startup, attack instance 1, target score 0.9651400149. |
| 36 | 35 | Sole hit reduces health to 90 and adds receiver 101 to the registry. |
| 38 | 37 | Both holds show two ticks, action elapsed remains 0.100 seconds. |
| 40 | 39 | Action resumes at 0.117 seconds with no new overlap. |
| 65 | 64 | Synthetic precision reads CLOSED at the exclusive window end. |
| 75 | 74 | F1 hides telemetry; gameplay scene stays visible. |
| 480 | 479 | The final state is neutral, with health 90 and one hit. |

The movie uses software keyboard events injected through the ordinary Godot callback. [artifact manifest](verified-artifacts.json)

## Required manual cases

| Case ID | Scenario | Observed | Result | Artifact/log |
| --- | --- | --- | --- | --- |
| P2-F11-T06 | Independently watch native movement, swing, hit and diagnostic overlay | Windows footage and live telemetry match. The sole hit reduces dummy health from 100 to 90 and the scene remains visible after overlay hides. | PASS | [artifact manifest](verified-artifacts.json) |

## Decision

- **Verdict:** PASS
