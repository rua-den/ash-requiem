# P2-F03 — Production combat camera

- **Phase:** P2
- **Status:** READY
- **Depends on:** P2-F02 PASS and the camera decision in [ADR-0024](../decisions/ADR-0024-p1-f05-camera-and-synthesis.md)
- **Planning base:** `cac60564bbc395b9c0caab660d02419e787b277c`
- **Last updated:** 2026-12-06 ICT

## Outcome

A player can run through the six reference layouts with a stable orthographic view, readable ground position and bounded framing of an optional fixture subject. World geometry shortens the boom inside the supported envelope. A blocker outside that envelope produces an explicit unsupported-layout result.

The [catalog](../FEATURE_CATALOG.md#p2-f03--production-combat-camera), [production boundary](../evidence/P1-F05/production-boundary.md#4-production-ownership-and-proof) and ADR-0024 govern the scope. P2-F02 integrated at the planning base and its [Governance](https://github.com/rua-den/ash-requiem/actions/runs/47650675105) and [Runtime and Windows CI](https://github.com/rua-den/ash-requiem/actions/runs/47650675058) passed.

## Readiness

- [x] Dependency and accepted camera authority verified on the exact main base.
- [x] Camera outcome, implementation paths, test matrix, native review route, and rollback drafted.
- [x] Independently review all camera contracts, path limits and evidence requirements.
- [x] Synchronize spec, status and gate at READY after zero open BLOCKER or MAJOR readiness findings.

## Scope contract

| Allowed path | Purpose |
| --- | --- |
| `game/camera/combat_camera.gd` | Production camera pose, framing, obstruction result and read-only viewport observation |
| `game/camera/combat_camera.tscn` | Reusable rig with a single current camera when activated by its owner scene |
| `tests/scenarios/p2_f03_camera_lab.gd` and `.tscn` | One native lab composing the existing player and camera, with six reference layouts, read-only diagnostics and bounded replay capture |
| `tests/integration/p2_f03_camera_probe.gd` | Deterministic direct and fixture tests |
| `tests/test_runner.gd` | Register the required probe and preserve earlier results and fail-closed behavior |
| `docs/asset_manifest.csv` | Append only required original source/scene rows |
| `docs/features/P2-F03-production-combat-camera.md`, `docs/evidence/P2-F03/**`, `docs/PROJECT_STATUS.json` | Feature readiness, scope, test and delivery evidence and bounded status transitions |

P2-F04 may receive a matching BLOCKED status and a planning stub at P2-F03 completion only. Add one rig and one world ray per physics update. Keep the passed player motor, input collector, P2-F02 lab, bootstrap, export settings, spike source, approved ADRs, CI and protected contracts outside the change. Add no external assets, camera yaw variants, selector, lock-on, attack, action clock, camera impulse, or gameplay implementation for later phases. Build the new lab from project-owned primitives and use the P1 evidence as a reference.

## Camera contract

- **Pose.** Use orthographic 14 m vertical size, fixed 45° world yaw, 52° downward pitch and nominal 26.1 m boom. Feed camera positioning from the post-motor player anchor and arena context at the 60 Hz physics boundary. The player continues to own locomotion. Use the accepted planar viewing basis without adding raw input or changing motor behavior. Initial placement and explicit lab reset seed the pose before ordinary updates.
- **Framing.** Blend 60% player and 40% optional relevant subject on X/Z. Compute focus height above the supplied arena floor as `clamp(1.2 + 0.35 * subject_height, 1.2, 2.6)` metres. Use the player anchor and 1.2 m reference height when the optional subject is absent, freed or invalid. The rig consumes high-level framing anchors and exposes viewport visibility to later callers. It grants no target eligibility and owns no target LOS.
- **Smoothing.** Smooth focus using physics time with a documented starting response of 8 s⁻¹, capped at 0.25 m per ordinary physics step. Test both focus and camera origin against the accepted 0.25 m ordinary-motion guardrail. Report sudden inward correction for an obstruction separately. Collision clearance takes priority over smoothing; outward restoration is bounded to the same ordinary step limit while clearance permits. Report no camera yaw change during crossings.
- **Boom.** Raycast from smoothed focus to nominal boom against world-only geometry using the existing world bit. For a first hit at or beyond 5.35 m, select a distance that is at least 5 m from focus and at least 0.35 m before the hit. Never smooth inward so slowly that the camera remains behind the clearance boundary. Keep a single floating-point comparison tolerance of 0.0001 m for hit-distance equality and verification of both constraints. A measured hit on the 5.35 m boundary within this tolerance uses the 5 m boom. Hits below the boundary by more than this tolerance are outside the supported layout envelope. The fixture excludes that geometry from accepted layouts and exercises a diagnostic failure case with no valid pose claimed on that tick. Preserve the last verified display transform until re-entry, with the unsupported state explicit. A retained transform cannot be counted as clear for the invalid pose or as evidence of a supported layout. No synthetic safety result on unsupported geometry.
- **Diagnostics.** Expose requested and smoothed focus, basis, requested and actual boom, first-hit distance, clearance, unsupported reason, render time and relevant actor positions in the fixture. Use finite samples and detach the optional subject cleanly on invalidation. Keep overlays opt-in and captures out of production.

## Proof plan

Run the P1 reference families at 1280×720 with the unchanged motor route and project physics. Use the reference anchors and paths in the [P1 camera decision brief](../evidence/P1-F01/camera-decision-brief.md) and [test report](../evidence/P1-F01/test-report.md). Compare visibility and normalized actor anchors against the historical 0.08–0.92 safe rectangle where the reference layout requires it. Track silhouette clipping separately in the native visual review. Keep the nominated ordinary motion sample at or below 0.25 m per fixed tick.

| Case ID | Layer | Setup/action | Expected |
| --- | --- | --- | --- |
| P2-F03-T01 | B/C | Initialize/reset and compare pose and projected horizontal basis on a known flat layout. | Accepted orthographic size, orientation and nominal boom, aligned screen-relative motor direction, finite reset pose. |
| P2-F03-T02 | B/C | Frame the player alone and with grounded, elevated, removed and invalid subjects. | Exact 60/40 X/Z math, bounded 1.2–2.6 m focus height, deterministic player-only fallback and no actor correction. |
| P2-F03-T03 | C/D | Replay ordinary translation and crossing, then reset and restore after clear-ray re-entry. | Monotonic bounded convergence, stable yaw, no ordinary camera step above 0.25 m, repeatable reset. |
| P2-F03-T04 | C/D | Place world and non-world colliders between focus and camera; move world blocker in and out. | Only the first world hit limits boom, at least 0.35 m clearance and 5 m distance on supported rays, safe inward correction and bounded restoration. |
| P2-F03-T05 | C/D | Put the first world hit at 5.34, 5.35 and 5.36 m, plus clear and obstructed re-entry. Record measured hit and clearance. | First case is flagged outside the supported layout, equality and above obey both limits within 0.0001 m, no unsupported pose is credited. |
| P2-F03-T06 | C/D | Run Center, Spread, Edge, Air, Occlusion and Motion from P1, including player-only moving fixture. | Actual projected anchors satisfy the reference safe/visible rules; obstruction and step limits hold; no solver stall or unrelated motion. |
| P2-F03-T07 | D/F | Repeat a tick-indexed replay in native Windows Forward+ processes at achieved 30, 60 and 120 FPS with physics at 60 Hz. | Same legal decisions at matching ticks; focus/position within 0.01 m, pose angles within 0.1°, projected normalized anchors within 0.01. Preserve raw cadence, timing and trace. |
| P2-F03-T08 | E/F | Human native Windows review of marked reference layouts, moving edge crossing, height and obstruction with 1280×720 video and telemetry. | Reviewer observes readable actor shape and ground position, stable framing during motion, no unexpected whip or jitter and useful obstruction recovery. Record tester observations and artifacts. |
| P2-F03-T09 | A/F | Run canonical checks, relevant earlier regression probes, native launch/export and scope/provenance review on the frozen build. | Existing motor and spike regressions remain green, no production dependency on fixtures or spikes, exact candidate and review identities recorded. |

## Execution and exit

Use the locked Windows station, engine and capture route demonstrated on P2-F02. Record candidate, hardware, renderer, frame-time median/p95/max, viewport and per-tick repro traces. Compare full, no-subject and supported-obstacle scenes directly. Use exact native human evidence for camera comfort; the P2-F02 playtest exception has no effect here. Keep launches opt-in and regressions green. Reverting the feature-local rig, fixture, test registration and owned manifest rows restores the existing motor scene and bootstrap.

The planned T08 human tester is the repository owner on the local Windows 11 station used for the motor playtest. The builder stages the exact frozen Godot 4.7.2 Windows Development export, verifies the default bootstrap, and creates a byte-identical test copy with an adjacent `override.cfg` selecting `res://tests/scenarios/p2_f03_camera_lab.tscn`. Launch that copy at 1280×720 with Forward+ on the reference station. Record Game Bar or Snipping Tool video and matching fixture telemetry in the local artifact directory `D:/stu/repo/ash/ash-requiem-artifacts/P2-F03/<candidate>`. The tester inspects all six labelled layouts, records any timing, obstruction or framing issue and gives the observations to the independent DoD reviewer with raw paths and hashes. A clean export, a telemetry-only run or a proposed tester assignment does not supply T08 PASS.

Before PASS, complete all nine cases including T08, review the exact candidate and diff with zero open BLOCKER/MAJOR, audit scope and DoD, synchronize gate and status, and verify required delivery and integrated CI. Keep the owner-requested combined movement and dummy attack tuning for the point in P2 when the attack and hit path exists on the same build. Camera acceptance retains its own proof.
