# P2-F10 independent native visual verification

- **Feature:** P2-F10
- **Tested commit/build:** `77de5b88791a7e44eac49981d6d5e9801c68adc6`
- **Tester:** `/root/f04_video`, independent of implementation
- **Engine/build configuration:** Godot 4.7.2 Windows Development, native D3D12 Forward+, fixed 60 FPS movie
- **Hardware/display:** NVIDIA RTX A1000 Laptop GPU, 1280×720, 480 frames
- **Scenario/spec:** [P2-F10-T06 and native proof](../../features/P2-F10-combat-debug-overlay-and-telemetry.md#native-proof-and-dod)

The independent observer decoded actual AVI frames and matched them to exact telemetry. The display was legible in inspected frames, including source-labeled precision, action/cancel windows, target score, health, registry, both holds and counters. The F10 trace identity remained explicit while inherited F09 telemetry remained intact.

| Tick | Frame (zero-based) | Observation |
| --- | --- | --- |
| 1 | 0 | Overlay hidden while the interactive scene stays visible. |
| 2 | 1 | F1 opens readable telemetry. Tick, seed, state, windows, score, hits and counters are visible. |
| 20 | 19 | Approach by WASD. Target 101, soft mode, score 0.9588900171, health 100. |
| 30 | 29 | Opener startup on instance 1. Target 101, score 0.9651400149. |
| 36 | 35 | First and only hit. Instance 1, hit window 0, receiver 101, registry 1, health 90. |
| 38 | 37 | Both hold counters show 2. Elapsed stays at 0.100 and health remains 90. |
| 40 | 39 | Local holds clear and action resumes at elapsed 0.117. |
| 60 | 59 | Labeled synthetic precision fixture displays OPEN at its inclusive start. |
| 65 | 64 | Precision becomes CLOSED at exclusive end 65. |
| 75 | 74 | F1 hides the display while player and dummy remain visible. |
| 480 | 479 | Scene remains visible. Trace ends at health 90, hits 1, registry [101]. |

Input was injected as software keyboard events into the native Godot callback. The visual verdict concerns readability and telemetry correspondence. [Native AVI and JSONL](verified-artifacts.json)

## Required manual cases

| Case ID | Scenario | Observed | Result | Artifact/log |
| --- | --- | --- | --- | --- |
| P2-F10-T06 | Observe native F1, WASD/J, hit, hold and labeled precision window | Visible label matches inspected phases, target and registry. Synthetic precision opens and closes on its declared ticks. Hiding the overlay preserves scene visibility and damage history | PASS | [Native video and trace](verified-artifacts.json) |

## Decision

- **Verdict:** PASS
