# P3-F01 independent Windows responsiveness report

- **Feature:** P3-F01
- **Candidate:** `2589f184ba55767f303d542c00a0e7852f35600d`
- **Tree:** `c616d655e2095d63d3812793a2956ebc25b23487`
- **Base:** `bf869f648a3dafaa1c4051d43a9bc43437b47903`
- **Tested commit/build:** `2589f184ba55767f303d542c00a0e7852f35600d`
- **Tester:** `/root/f04_video`, independent observer
- **Engine/build configuration:** Godot 4.7.2 Windows Development, D3D12 Forward+, fixed 60 FPS AVI
- **Hardware/display:** NVIDIA RTX A1000 Laptop GPU, 1280×720
- **Scenario/spec:** [P3-F01-T06](../../features/P3-F01-light-ground-chain.md#required-tests)

The independent observer decoded 480 unique MJPEG frames from the exact native movie. At 60 FPS, zero-based frame index equals physics tick minus one. The last frame visibly shows tick 480 and the trace ends on the matching physics row. The trace has 479 explicit render events because the simulation completes in the final physics callback.

| Tick | Frame | Visible observation |
| --- | --- | --- |
| 20 | 19 | W input has moved the actor toward the red dummy; health 100 and no hit. |
| 30 | 29 | First J shows opener startup and instance 1 immediately in the matching frame. |
| 36–39 | 35–38 | First distinct swing deals 10. The dummy pulse is subtle in the movie; aligned telemetry records three held ticks and a 1.12× mesh scale. |
| 48–49 | 47–48 | `J NOW` is readable in opener recovery. The next J shows a `light_follow` reservation. |
| 57, 63 | 56, 62 | Follow-up starts as instance 2. Opposite swing pose deals 12, leaving 78 health. |
| 75–76 | 74–75 | `J NOW` is readable in follow-up recovery. The next J shows a `light_finish` reservation. |
| 84, 90 | 83, 89 | Finisher starts as instance 3. Distinct final swing deals 16, leaving 62 health and three hits. |
| 111, 480 | 110, 479 | Neutral recovery is visible and stable with no further damage. |

J acknowledgement is visible in the same numbered 60 FPS frame as each software press processed at ticks 30, 49 and 76. There is zero whole-frame offset at the movie’s resolution. The two queue acknowledgements precede their authored transition by eight ticks (133.3 ms); each action’s first accepted hit follows its startup by six ticks (100.0 ms). Internal timestamps from the physics state row to the same-tick render callback were 1.588, 1.639 and 1.427 ms. These measurements describe the software capture path. The stationary dummy and distinct orange swing marker were easy for the observer to track. The short dummy pulse was less prominent, while damage, hold and recovery aligned with the displayed state and trace. The observer passed visual readability and responsiveness.

Software keyboard events used the ordinary Godot callback. The visual review assesses readability and observed responsiveness. Physical hand feel was untested. [artifact manifest](verified-artifacts.json)

## Required manual cases

| Case ID | Scenario | Observed | Result | Artifact/log |
| --- | --- | --- | --- | --- |
| P3-F01-T06 | Observe native approach, queue acknowledgement, actual step poses, reaction and recovery | The independent observer verified readable J NOW prompts, same-frame queue acknowledgements, three different hit poses, a subtle but telemetry-confirmed dummy pulse, and stable neutral recovery. Software keyboard input. | PASS | [artifact manifest](verified-artifacts.json) |

## Decision

- **Verdict:** PASS
