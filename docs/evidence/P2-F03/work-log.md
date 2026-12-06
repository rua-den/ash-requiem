# P2-F03 camera candidate handoff

- **Working state** — Testing and review. The feature passed Stage A readiness. The completion gate has no PASS verdict.
- **Integrated dependency** — P2-F02 PASS at `cac60564bbc395b9c0caab660d02419e787b277c`. [Governance CI](https://github.com/rua-den/ash-requiem/actions/runs/47650675105) and [Windows and runtime CI](https://github.com/rua-den/ash-requiem/actions/runs/47650675058) passed.
- **Frozen candidate** — `dcdc54380aa913dc716b45a10fad816d77592d12`, tree `aa819dfb48e9bf044089d9941b152be4857e1666`.
- **Independent code review** — `/root/camera_product_review` re-reviewed the exact candidate against the integrated base. Both MAJOR findings closed after fixing the lab's duplicate physics update and preserving the shortened boom during reset and recovery. Zero open BLOCKER or MAJOR code findings. Final evidence and DoD review pending.
- **Scope** — The implementation commit touches only the production rig script and scene, the integration probe, the lab script and scene, the test runner and the project-owned asset inventory. No production dependency on a spike or test fixture. Motor, input, bootstrap, export settings and CI files match the integrated base.

## Verification

`python scripts/validate_project.py --staged`, `python scripts/validate_project.py --all`, and `git diff --check cac6056..HEAD` passed. Godot 4.7.2 headless import and runner passed with four suites and zero failures. Camera, motor, input and smoke reported 25, 40, 74 and 3 assertions. The P0 conventions and P1 camera, targeting, hitfeel and Issen probes passed 7, 56, 10, 8 and 7 cases respectively.

The exact candidate passed the Windows Development export and standalone bootstrap smoke. The package in the lab copy shares SHA-256 `BEB58F065D0E1BF2EB079F68B1A28238242DB51A4192C0F64CD02A5D12C2D4E3` with the bootstrap copy. The lab uses an adjacent `override.cfg` to select the fixture. The logs, hashes and raw JSONL live in `D:/stu/repo/ash/ash-requiem-artifacts/P2-F03/dcdc543`.

Native Vulkan Forward+ ran at 1280×720 in three separate Windows processes using `--disable-vsync --max-fps <cap> -- --p2-f03-replay`. The successful retry measured mean steady render rates of 29.999, 60.002 and 120.005 FPS. Each run logged 1,800 consecutive physics ticks at 60 Hz. At logged precision, camera focus, position, orientation, boom, clearance and projected anchors matched across all three caps. The first attempt hit its median caps with dips in elapsed cadence and is retained under `replay-attempt-1`. The retry results and raw logs are in `replay-comparison.json`, `native-*.log` and `trace-*.jsonl`.

Both Motion routes and the settled segments of all six layouts met the projected-anchor rules. Static metrics were assessed after 30 setup ticks following intentional fixture teleports. Motion metrics included all ticks. The Occlusion layout recorded 240 supported hits, a minimum boom of 6.19647 m and 0.35 m minimum clearance. No ordinary-motion violation or unsupported result in the accepted layouts. The largest raw ordinary step was 0.250001281 m in Air, within the comparison's 0.00001 m floating-point allowance. The independent reviewer verified the package hashes, bootstrap, native traces, cadence, layout setup boundary and clearance. This supplies automated T06 and T07 evidence for final review.

## Remaining acceptance

Complete the T08 Windows human playtest. T08 needs 1280×720 video, fixture telemetry and the owner's observations about framing, movement, airborne readability and obstruction recovery. Have the independent reviewer reconcile the final evidence with the exact candidate before closing the gate and delivering for CI. Keep the movement-plus-dummy attack playtest for the build that contains both the production action and hit paths.
