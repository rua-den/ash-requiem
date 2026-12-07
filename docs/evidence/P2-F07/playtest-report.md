# P2-F07 independent native visual verification

- **Feature:** P2-F07
- **Tested commit/build:** `2f56b5631de6b2106c04bdd63e770928c3abbccb`
- **Tester:** `/root/f04_video`, independent of implementation
- **Engine/build configuration:** Godot 4.7.2, Windows Development, native D3D12 Forward+, fixed-rate movie
- **Hardware/display:** NVIDIA RTX A1000 Laptop GPU, 1280×720, 480 frames at 60 FPS
- **Scenario/spec:** [T06 and manual protocol](../../features/P2-F07-animation-driver-and-normalized-windows.md#manual-validation)

The reviewer extracted actual AVI frames and matched the diagnostic action, phase and instance to the tick telemetry. The actor and authored marker were visible. Input was software-injected through the inherited native Godot callback. This inspection supplies animation observations. Physical keyboard control feel remains deferred.

| Tick | Frame (zero-based) | Observation |
| --- | --- | --- |
| 20 | 19 | Player moved and the marker used a locomotion pose |
| 30 | 29 | Opener entered startup on instance 1 and marker changed from locomotion |
| 40 | 39 | Opener active on instance 1 with a distinct authored swing pose |
| 54 | 53 | Queued follow-up entered startup on instance 2 |
| 106 | 105 | Cancel entered startup on instance 4 and cleared the queue |

The full 480-tick action snapshot hash matched F06. [Hashed native movie, log and trace](verified-artifacts.json)

## Required manual cases

| Case ID | Scenario | Observed | Result | Artifact/log |
| --- | --- | --- | --- | --- |
| P2-F07-T06 | Native software-injected movement, opener, follow-up and cancel | Visible authored poses matched the diagnostic action phase and instances without trajectory or action-state changes | PASS | [Native AVI and telemetry](verified-artifacts.json) |

## Decision

- **Verdict:** PASS
