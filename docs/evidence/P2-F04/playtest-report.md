# P2-F04 independent native three-dummy playtest

- **Feature:** P2-F04
- **Tested commit/build:** 82892a0dd69711dbd73deb8a0df00cb14a259602
- **Tester:** Independent native frame reviewer `/root/f04_visual`, with product evidence reviewer `/root/camera_product_review`
- **Hardware/display:** Windows 11 and 1280×720 Forward+ on NVIDIA RTX A1000 Laptop GPU
- **Engine/build configuration:** Godot 4.7.2 Windows Development export, 60 Hz physics and a fixed 60 FPS movie capture
- **Scenario/spec:** [P2-F04 readiness proof route](../../features/P2-F04-production-target-selector.md#tests-and-visual-proof)

## Observations

The exact candidate emitted ordinary collector key events for movement, lock and cycle. Three fixture actors have stable IDs and readable labels. HUD and telemetry show score, target, mode and why the selected or locked ID changed. The video follows the tick trace across the interrupted lead, the 101 to 202 switch, acquisition and cycling, obstruction and recovery, fresh acquire and explicit release. The final Manual segment shows all three moving actors without a selected target. The approved initial readiness route uses built-in native scripted input and independent visual judgment. The render-cadence measurements use separate real-time processes.

The 480-frame movie lasts eight seconds. The reviewer found labels and debug reasons legible in the selected transitions. Labels A and B crowd in some compositions. The HUD carries the main distinction between soft selection and hard lock.

## Required manual cases

| Case ID | Scenario | Observed | Result | Artifact/log |
| --- | --- | --- | --- | --- |
| P2-F04-T07 | Exact standalone three-dummy native scripted route | Independent review confirmed readable identity and HUD, visible LOS obstruction, and the traced stability, lock loss, recovery and release | PASS | [Native movie, trace and frame hashes](verified-artifacts.json) |

## Decision

- **Verdict:** PASS
