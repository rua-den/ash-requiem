# P1-F03 Playtest Report

- **Feature:** P1-F03
- **Tested commit/build:** `18656758b7d3a2d4cfc03cb2a9986dc033b58373`
- **Date/time:** 2026-12-05 ICT
- **Tester:** Repository owner for live observations. Codex Luna and the delivery agent for scripted input. Independent Codex visual reviewer `/root/pr16_visual_reviewer` for the rendered comparison.
- **Hardware/display:** NVIDIA RTX A1000 Laptop GPU, 1280×720 window
- **Input device:** Keyboard
- **Engine/build configuration:** Godot `4.7.2.stable.official.ed1daf0bf`, native Windows, Vulkan Forward+
- **Scenario/spec:** [P1-F03 §11](../../features/P1-F03-one-hit-feel-and-hit-query-spike.md#11-manual-one-hit-feel-validation)

## Question being tested

Can a person distinguish a hit from a whiff, read attack commitment and target reaction, and see the feedback benefits with presentation enabled? The spike must return to a clean state on reset and reject an attack request during an existing attack.

## Observations

The repository owner played the exact candidate and reported: “thấy cũng được á, mà nó hơi bị delay nhỉ hay do tốc độ ra đòn tuỳ thuộc vào độ nặng của vũ khí”. They later confirmed: “T10 tao chỉ nhớ đánh thấy ổn mà hơi delay, không nhớ số hit ON/OFF hay 6 điểm.” The owner gave no separate comparison of impact with presentation enabled or disabled.

The spike uses a fixed 100 ms startup. A regular center hit occurred at simulation time 0.116667 s and action recovery ended at 0.400 s. The optional 50 ms local hitstop starts at contact. This candidate has one experimental attack with fixed timing. Record the startup feel as an input to later authored-action tuning.

The completed human session log establishes 100 complete swings, including 45 single-target hits, 24 multi-target hits and 31 completed whiffs. There were no duplicate receiver hits within a completed swing and no Godot warnings or errors. The log does not label the presentation mode and scenario for each action. It does not establish the 20 ON / 20 OFF split or the full six-score rubric. Raw log SHA-256 is `0810255f74c311a361f8b95911b134dead0b02d09db94af7f864c2c405c622d3`.

The live observation and scripted runs used original candidate `ee28b2f3f9564ba621d24783cdb0f950f1a92309`. The delivery candidate has byte-identical tracked project and `spikes/hitfeel/` files, as required by [ADR-0019](../../decisions/ADR-0019-p1-f03-t10-scripted-input-review.md). The original rendered review accepted the A/B and whiff comparisons. Review requested longer reset and debug holds. The disposable fixture added those holds and reran the complete input sequence.

The replacement `t10-renderhold.avi` includes 1,454 frames at 1280×720 and 60 FPS. The reviewer extracted the frames independently from the AVI and checked the synchronized `t10-renderhold.log`. The log confirms 20 hits ON in two groups, 20 hits OFF in two groups, 10 completed whiffs with zero hit events, 150 rejected re-entry presses, reset and both debug scenarios. When ON, the first hit to a receiver starts local hitstop. When OFF, the same authoritative hit is accepted with zero hitstop and camera impulse. Neither run reported errors or warnings.

| Artifact | SHA-256 |
| --- | --- |
| `qa_input_harness.gd` | `0a3ead8debf578c99eda97fb9ff4448e4f42c174467188168a7d5bdd03885f81` |
| `t10-renderhold.avi` | `05dd047929609dd0afd9423c3673a98f73965419317a0a665a6e0b776f77493e` |
| `t10-renderhold.log` | `d9ede737019b08f98fec358014f988df3ca0dbdb4fe6487e059b1a6fcd9b9227` |

The local evidence directory is `D:/temp/ash-pr16-qa-renderhold-20261205`. The reviewer inspected these visual samples and issued an independent PASS under ADR-0019.

| Dimension | Observed at rendered frames (zero-based) | Result |
| --- | --- | --- |
| Attack commitment and readability | Frames 1, 8, 10, 12, 14 and 18 show startup, active approach, contact, local pause and recovery with readable actors and weapon motion. | PASS |
| Hit versus whiff | Frames 10–14 show the accepted hit, receiver flash and feedback. Whiff frames 1050, 1080 and 1100 show zero hit feedback. | PASS |
| Target reaction | Frame 12 shows the pale hit reaction. Frame 18 shows the target back to its normal color. | PASS |
| Hitstop contribution | Frames 10, 12 and 14 show hitstop 0.050 s, 0.017 s and 0.000 s, with pause steps advancing from 0 to 3. | PASS |
| Camera impulse contribution | Frames 10, 12 and 14 show the camera impulse falling from 0.120 to 0.053 while actors and query indicators remain readable. | PASS |
| Presentation OFF clarity | Frame 305 shows the accepted hit with zero hitstop and camera impulse. Timing and query state stay readable. | PASS |

Frame 1272 shows HIT-S02 in IDLE after reset, with instance 0, an empty registry and feedback at zero. Frame 1340 shows HIT-S03 with a valid swept hit and visible debug data. Frame 1402 shows HIT-S04 with two colliders resolving to one receiver and one accepted hit. The reviewed ON presentation reinforces contact while preserving timing and query readability.

## Required manual cases

| Case ID | Scenario | Observed | Result | Artifact/log |
| --- | --- | --- | --- | --- |
| P1-F03-T10 | ADR-0019 owner observation, scripted keyboard coverage and independent A/B review | Owner reported acceptable feel and slight delay. Real runtime input and a synchronized capture proved 20 hits in each mode, 10 whiffs, no re-entry or reset failure, and visible debug. Independent visual review passed all six dimensions. | PASS | [Technical test evidence](test-report.md) |

## Decision

- **Verdict:** PASS
