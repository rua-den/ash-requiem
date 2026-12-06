# P2-F03 camera visual playtest

- **Feature:** P2-F03
- **Tested commit/build:** 63d3c60741526df5d3658731d27ef926ff1d99fb
- **Date/time:** 2026-12-06 ICT
- **Tester:** Independent visual reviewer `/root/camera_lab_recovery`, with final evidence verification by `/root/camera_product_review`
- **Hardware/display:** Windows 11, NVIDIA RTX A1000 Laptop GPU, 1280×720
- **Input device:** Exact-build built-in replay and separate production motor boundary harness
- **Engine/build configuration:** Godot 4.7.2, Windows Development, Forward+, 60 Hz physics
- **Scenario/spec:** [Camera feature](../../features/P2-F03-production-combat-camera.md) and [ADR-0028](../../decisions/ADR-0028-p2-f03-camera-evidence-substitution.md)

## Procedure and observations

Captured 1,800 frames at a fixed 60 FPS from the exact Windows executable. The reviewer inspected the ordered frames from Center, Spread, Edge, Air, Occlusion and Motion and compared the crossing, release and player-only samples with the matching physics trace. The two actor silhouettes remained readable and inside the frame in the inspected samples. The airborne subject remained visible. Arena rails marked the floor boundary. Occlusion shortened the boom with 0.35 m minimum clearance and the clear-ray return restored the boom while keeping both actors framed. The exact-candidate motor harness remained on the floor and within the rails on five movement routes.

The earlier owner session on `dcdc543` is defect-discovery evidence. The two desktop automation attempts on the replacement build stalled before player movement. The rendered movie contains the built-in route, so its fixed rate demonstrates the visual transitions. Actual rendering cadence comes from the separate native T07 processes. Human-perceived input feel was outside the approved replacement evidence.

## Required manual cases

| Case ID | Scenario | Observed | Result | Artifact/log |
| --- | --- | --- | --- | --- |
| P2-F03-T08 | Exact Windows visual replay and independent inspection under ADR-0028 | All six layouts and player-only framing reviewed, crossing and elevated subject readable, supported Occlusion and clear-ray recovery corroborated by footage and telemetry | PASS | [Evidence manifest](verified-artifacts.json) |

## Decision

- **Verdict:** PASS
