# P1-F04 Playtest Report

- **Feature:** P1-F04
- **Tested commit/build:** `3b14a2e3216113d0081f9f4efa5b4949a867902f`
- **Date/time:** 2026-12-05 ICT
- **Tester:** Codex scripted input and `/root/p1f04_r2_independent` visual review
- **Hardware/display:** Native Windows, NVIDIA RTX A1000, 1280×720 Movie Maker capture at 60 FPS
- **Input:** J, L, T, R and diagnostic key events injected through `Input.parse_input_event` and the normal map
- **Engine/build configuration:** Godot `4.7.2.stable.official.ed1daf0bf`, 60 Hz physics
- **Scenario/spec:** [Feature §7](../../features/P1-F04-issen-input-and-timing-spike.md#7-manual-validation-and-capture)

## Observations

The capture contains 795 frames across 13 scripted scenarios. At 120 ms, the real-input 8/20/32 path logs a rejected edge at tick 20, commits an ordinary attack at 32 and receives the overhead hit at 36. The quiet 8/32 path produces True Issen at tick 32. The comparison records what the runtime renders and the inputs that caused it. It does not record human timing preference.

Independent review confirmed readable overhead motion and countdown, separate ordinary hit/guard cues, local freeze, token handoff, and reset. The cyan enemy and arc at frame 470 identify Deflect and follow the Perfect Guard log marker. The red player slash and commitment cue at frame 720 identify the rejected 8/20/32 route. Frame 770 shows the gold enemy and stronger True halo for quiet 8/32. The primary expiry result at frame 550 is visible. Its stale secondary hint is tracked as R02 in the [review](review-report.md).

## Evidence

The evidence root is `D:/temp/ash-p1-f04-final-native-r2`.

| Artifact | SHA-256 |
| --- | --- |
| `playtest.avi` | `35554dfe6c47f9909286571b065d96a7d07d2cf67ba0bb6645d5335686ef99b5` |
| `playtest.log` | `3cd27fcf081a15a9c5b0a09fa84315f778cf56a01c293e5b3825c94c2075e281` |
| `project/qa_issen_replay_r2.gd` | `e3c0b4cff5f1e9424196b99a59edb014b684e3489e220f73b31c1bb731a4e3f7` |

## Required manual cases

| Case ID | Scenario | Observed | Result | Artifact/log |
| --- | --- | --- | --- | --- |
| P1-F04-T10 | Fixed 60 FPS injected-input overhead and defensive outcomes | Independent visual review confirmed the telegraph, distinct hit/guard and Issen cues, timing and token transitions, freeze and reset, and the visible difference between the two cadence paths. | PASS | `playtest.avi` |

## Decision

- **Verdict:** PASS
