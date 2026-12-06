# P2-F06 independent native video verification

- **Feature:** P2-F06
- **Tested commit/build:** `989b387c3240d15cf5c59d129f723b0169758ca6`
- **Tester:** Independent visual reviewer `/root/f04_video`
- **Engine/build configuration:** Godot 4.7.2.stable.official.ed1daf0bf, Windows Development, D3D12 Forward+, fixed 60 FPS capture and fixed 60 Hz physics
- **Hardware/display:** Windows, NVIDIA RTX A1000 Laptop GPU, 1280×720
- **Scenario/spec:** [P2-F06 native proof and T08 rubric](../../features/P2-F06-action-runner-and-authored-transitions.md#native-proof)

## Observations

The reviewer extracted JPEG frames from the actual 480-frame AVI and matched the actor and diagnostic readout against the scripted native trace. Footage shown here uses injected Godot key events through the native collector callback. The reviewer did not operate the keyboard. This capture supplies visual state observations and not human input feel or damage evidence.

| Physics tick | Zero-based frame | Time | Observed motion or state |
| --- | --- | --- | --- |
| 6 to 83 | 5 to 82 | 0.083 to 1.367 s | Player moved during the W/D segments, from X/Z approximately (-0.018,-0.018) to (0.020,-1.643) |
| 45 | 44 | 0.733 s | Opener recovery, instance 1, authored follow-up reserved |
| 54 | 53 | 0.883 s | Follow-up startup, new instance 2, queue empty and reason `queued_follow_up` |
| 105 | 104 | 1.733 s | Opener recovery, instance 3, authored follow-up reserved |
| 106 | 105 | 1.750 s | Cancel startup, new instance 4, queue empty and reason `authored_cancel` |

The actor and diagnostic phase, queue, instance and reason were readable at the assessed moments. The fixed capture is a separate result from the measured cadence matrix. Artifact files and digests are bound in the [manifest](verified-artifacts.json).

## Required manual cases

| Case ID | Scenario | Observed | Result | Artifact/log |
| --- | --- | --- | --- | --- |
| P2-F06-T08 | Native fixed-rate movement, reserved follow-up and authored cancel video | Actor moved, labels stayed readable, and the queue and cancel frames agreed with instances 1→2 and 3→4 in the exact telemetry | PASS | [AVI and JSONL hashes](verified-artifacts.json) |

## Decision

- **Verdict:** PASS

T08 visual proof passes. This result is separate from the later native cadence T06 retest.
