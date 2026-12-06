# P2-F02 — Windows keyboard motor validation plan

- **Feature:** P2-F02
- **Plan status:** PLANNED; this document contains no executed test result
- **Planning base:** ecb1152c85ba886f21b5e4f33861fae5df1f0752
- **Required cases:** P2-F02-T11, P2-F02-T12 and Windows portion of P2-F02-T14
- **Authority:** ADR-0024 camera basis and ADR-0026 keyboard-first proof and mandatory P7-F04 physical controller proof
- **Date:** 2026-12-06 ICT

## 1. Resource and identity preflight

Before independent READY, record an available native Windows execution route, the responsible human tester (or explicit planned assignment), an attached physical keyboard and a way to capture device/motor logs and a recording. Record the distinct measured-render route if a second machine is used.

Before executing the product cases, freeze and record the full product candidate SHA/tree, delivery relationship, actual Windows build hash, tester/session/date, OS, CPU/GPU/driver, display/resolution, keyboard type and connection, locked Godot 4.7.2.stable.official.ed1daf0bf, Forward+ rendering backend, Jolt, 60 Hz physics and every changed tuning value. Verify the observed runtime is this candidate. Keep the original logs and failed attempts.

The laboratory path planned by readiness is res://tests/scenarios/p2_f02_motor_lab.tscn. Launch it in native Windows using the locked Godot binary and the explicit scene path with the opt-in debug flags required by its eventual implementation. The standalone Windows Development build must be launched with the same explicit scene override to exercise the motor, in addition to the unchanged bootstrap export smoke. Record the exact commands actually used; this plan does not claim the scene already exists.

## 2. T11 — Measured rendered-rate replay

Use rendering enabled at 1280x720, fixed physics 60 Hz and the same seed/input-by-physics-tick schedule. Disable VSync only for this fixture/session if it prevents the requested rates; do not modify protected defaults or replace Forward+ with a different proof configuration.

Run caps 30, 60 and 120 individually, with five-second warm-up followed by at least a 30-second steady capture. Record actual monotonic process-frame and physics timestamps, requested cap, measured median/p95/max frame time, one-second rate windows, physics-step count and per-tick body state. Each median is within 10 percent of the requested cap and at least 90 percent of observed one-second rate windows are within 15 percent. If hardware cannot produce a cell, mark it NOT RUN and use a capable machine before PASS.

Compare the final identical 600-physics-tick movement/request schedule: logical outcomes match, position difference at each sampled tick is at most 0.01 m, velocity difference at most 0.01 m/s and facing difference at most 0.5 degree. A headless loop, alternate delta, overlay label or argument alone is insufficient. Report divergence as a failure; preserve the trace and fix/retest without relaxing tolerances.

## 3. T12 — Native keyboard movement and readability

[ADR-0027](../../decisions/ADR-0027-p2-f02-exact-build-keyboard-evidence.md) defines the sole exact-build exception. On candidate tree `844589c64bc49113f1a95626d9d727ec2f06777e` and executable SHA-256 `CF42EB4F4B02FEB97A23FEA2225C1647D335A5D8B2327AA3C3A24AB59D0DD234`, verify the two physical captures, direct owner observation and passing automated corroboration listed in that ADR. Report the actual duration, absent video and unobserved cases. On any other build, use the full procedure below.

Use the accepted orthographic 14 m vertical size, 45-degree yaw / 52-degree downward camera basis and nominal 26.1 m boom in the primitive laboratory. Run at least five minutes, with each action below repeated three times:

1. From the marked safe spawn, walk each cardinal and diagonal direction. Compare screen direction with intended direction and check equal maximum diagonal/cardinal speed.
2. Start, release, reverse and turn through the cardinal directions. Observe stopping and turn response; repeat with short taps and sustained holds.
3. Walk directly and obliquely into a wall and inside corner, then move out. Traverse the walkable ramp up/down, stand still on it, attempt the steep ramp, then walk off the designated ledge and land.
4. Lose application focus while moving, regain focus, and require fresh input. Reset from moving, slope and falling states to the known spawn.
5. Repeat at 30 and 60 rendered FPS; use the measured T11 120 capture for state comparison and observe the high-rate view where the hardware supports it.

Record actual observations separately from interpretation. Judge direction/readability, release response, turning, collision snagging, slope drift and ground position as ACCEPTABLE or DEFECT with exact reproductions. A reproducible loss of control, unclear direction, persistent snag/drift or other BLOCKER/MAJOR prevents PASS. Screenshots alone cannot establish responsiveness. Preserve video plus the matching motor logs and tuning snapshot.

## 4. Reserved T13 — Physical controller at P7-F04

The [original procedure](https://github.com/rua-den/ash-requiem/blob/7868db07f9406696e64a0dec8224a1a16498f15d/docs/evidence/P2-F02/manual-validation-plan.md#4-t13--physical-standard-gamepad-on-windows) is mandatory on the exact packaged Windows candidate at P7-F04 under ADR-0026. T13 remains reserved and uncredited in P2-F02.

## 5. T14 — Native export and final evidence

Run the canonical checks and affected P0/P1/P2-F01 regressions against the frozen product. Export the existing Windows Development preset using the locked matching templates. Launch both the normal bootstrap smoke and the explicit motor laboratory in the standalone artifact; retain output, build hash and exit status. Check for engine errors/warnings and missing resources.

Use the canonical PLAYTEST_REPORT template for the real result. Include exactly the mandatory manual case row P2-F02-T12 with actual observations and a concrete artifact/log destination. Put T11 timing comparisons and export/build evidence in the test report. Link supplementary video/log hashes there rather than adding unrelated status evidence roles.

The tester reports failures to the builder. A changed product requires affected retest and independent rereview on the new SHA. Completion requires the actual manual PASS, full automated results, zero independent BLOCKER/MAJOR, synchronized gate/status and successful required PR/main CI. This plan itself supplies none of those completion verdicts.
