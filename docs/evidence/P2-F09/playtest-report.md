# P2-F09 independent native visual verification

- **Feature:** P2-F09
- **Tested commit/build:** `7a0b7a0f209814b70a972b78f1fc57cda0d1c3d0`
- **Tester:** `/root/f04_video`, independent of implementation
- **Engine/build configuration:** Godot 4.7.2 Windows Development, native D3D12 Forward+, fixed 60 FPS movie
- **Hardware/display:** NVIDIA RTX A1000 Laptop GPU, 1280×720, 480 frames
- **Scenario/spec:** [P2-F09-T06 and native proof](../../features/P2-F09-local-hitstop-and-combat-clocks.md#native-proof-and-dod)

The observer decoded the actual Windows AVI and matched frame state against the exact native JSONL. On ticks 37–39, the HUD counted down 3, 2 and 1 for both participants. The local swing marker stayed at z=1.1 radians and the cyan reaction marker stayed at y=3.769911 radians while camera, motor, input collector and HUD advanced. On tick 40 the swing advanced to z=0.7667 and the target reaction tick advanced to 37. The trace contains one accepted hit for 10 damage.

| Tick | Frame (zero-based) | Observation |
| --- | --- | --- |
| 20 | 19 | Player approaches stationary red dummy. Cyan target marker, HUD and camera visible. Health 100, hits 0. |
| 30 | 29 | Opener startup, instance 1. Yellow swing and cyan target reaction markers are distinct. |
| 36 | 35 | Opener active at 0.100 s, receiver 101 takes 10 damage. Health 90, hits 1. |
| 39 | 38 | Last held tick. From ticks 37–39 the swing and target rotations are identical, while camera, motor, input and HUD update. |
| 40 | 39 | Both holds end. Action resumes at 0.1167 s; both markers advance and health stays 90. |
| 45 | 44 | Same instance reaches recovery. No duplicate damage. |
| 480 | 479 | Neutral final state with health 90 and hits 1. |

Software keyboard events used the native Godot callback route. Physical keyboard feel is a separate activity. [Hashed native movie and trace](verified-artifacts.json)

## Required manual cases

| Case ID | Scenario | Observed | Result | Artifact/log |
| --- | --- | --- | --- | --- |
| P2-F09-T06 | Watch approach, hit, 50 ms local hold and resume | Dummy health drops 100 to 90 on the only hit. Held local poses and live HUD/camera match the synchronized trace, and both participant clocks resume. | PASS | [Native evidence](verified-artifacts.json) |

## Decision

- **Verdict:** PASS
