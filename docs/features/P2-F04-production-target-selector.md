# P2-F04 — Production target selector

- **Phase:** P2
- **Status:** PASS
- **Dependencies:** P2-F02 PASS, P2-F03 PASS and [ADR-0023](../decisions/ADR-0023-p1-f02-targeting-policy.md)
- **Planning base:** `20e0b04d42df286f81103c4f5adf545993e910bc`
- **Last updated:** 2026-12-06 ICT

## Outcome and readiness

On the production Windows lab, the player can run with camera-relative intent, see why one of three fixture actors is selected, and explicitly acquire, cycle or release a hard lock. Equivalent tick inputs yield the same decisions. The [catalog](../FEATURE_CATALOG.md#p2-f04--production-target-selector), [architecture](../ARCHITECTURE.md#target-selector), ADR-0023 and the [production boundary](../evidence/P1-F05/production-boundary.md#4-production-ownership-and-proof) define the outcome.

P2-F02 is integrated and green. P2-F03 integrated at the planning base with green [Governance](https://github.com/rua-den/ash-requiem/actions/runs/47659307151) and [Runtime and Windows CI](https://github.com/rua-den/ash-requiem/actions/runs/47659307032). Independent Stage A review passed with zero open BLOCKER or MAJOR. The [readiness record](../evidence/P2-F04/readiness-review.md) identifies the reviewed packet.

## Scope contract

| Allowed path | Deliverable |
| --- | --- |
| `game/targeting/target_candidate.gd` | Registered actor anchor, positive stable ID and live/enabled state |
| `game/targeting/target_selector.gd` | Production discovery from the registered roster, world LOS, scoring, hold/lock state and diagnostics |
| `tests/scenarios/p2_f04_targeting_lab.gd` and `.tscn` | One primitive native fixture with three dummies, the production player/camera/selector, keyboard entry point, opt-in HUD and bounded replay |
| `tests/integration/p2_f04_targeting_probe.gd` and `tests/test_runner.gd` | Selector contract and seam probes plus registration |
| `docs/asset_manifest.csv` | Append project-owned rows for new source and scenes |
| `docs/features/P2-F04-production-target-selector.md`, `docs/evidence/P2-F04/**`, `docs/PROJECT_STATUS.json` | Readiness, scope, proof, review and handoff |

Change budget is two production scripts, one two-file lab, one probe and one runner registration. Keep the production player, input map, motor, camera rig, bootstrap, export configuration, CI, spikes and protected docs outside the change. Use no external assets. Attack execution, action state, hit detection, enemy AI, camera motion policy and positional magnetism are outside P2-F04. No conditional product paths.

## Ownership and behavior

- **Registration and observations.** An owning scene supplies a bounded explicit roster; the selector gathers a fresh observation from each valid registered actor per physics tick. A stable ID persists for that actor's registration and is positive and unique. Reject ambiguous duplicate IDs deterministically with a diagnostic. Removed/freed actors and nonfinite anchors are ineligible. Use the production camera viewport observation and a world-only LOS ray from the player anchor to the target anchor. Apply at most one ray per candidate per tick after cheaper filters. The lab caps the roster at three. The camera continues player-only framing in the primary acceptance route so the winner cannot change the visibility test that chose it.
- **Input and timing.** The fixture composes the real P2-F01 collector, P2-F02 player and P2-F03 rig. The player advances the collector and motor, the camera steps, then the fixture feeds world-space intent and consumes only `target_lock` and `target_switch` pressed edges in collector order. Keep HOLD/echo, focus-loss and restart semantics at the collector seam. Neutral movement retains the last nonzero aiming direction for the selector, with forward as the initial fallback. Aiming remains separate from player position and facing. Tests/replays drive an explicit 60 Hz selector tick and avoid render-frame or real-time selection state.
- **Soft and manual.** Manual returns the raw aim and no target. Soft requires live/enabled, in front of camera, on screen, clear LOS, horizontal range ≤8 m, absolute anchor height delta ≤2 m and inclusive intent cone ≤50°. Use the accepted 0.75 angle and 0.25 distance score. Compute the exact maximum before applying the 0.000001 tie band and stable lowest ID. Correct only the output bearing, at most 15° per decision. Fallback uses raw aim. Hold a legal incumbent until the same challenger leads by at least 0.10 for six consecutive ticks. A changed challenger, interrupted lead or skipped tick breaks the streak, while duplicate/older tick submissions do not advance it. Illegal incumbent loss permits same-tick legal soft fallback.
- **Explicit hard lock.** A fresh lock edge chooses the best soft-eligible candidate. Subsequent aim does not invalidate a globally eligible lock. Cycle by stable ID among globally eligible targets including those outside the soft cone. Explicit release and invalidation produce distinct reasons. Invalidate on removal/death/disable, viewport/behind-camera, LOS, range or height. An invalidated lock requires a fresh subsequent acquire. Clear state, stale edges and lead counters on reset or focus loss, through the fixture's lifecycle.
- **Output and diagnostics.** Expose raw/resolved bearing, selected and locked IDs, scores, eligibility/loss reasons and tick. Emit selection and mode transitions deterministically, including explicit release/loss even when the next soft result is unchanged. The lab draws opt-in diagnostics and exposes expected winners and loss reasons. The selector does not change the target's transform, the player motor or the camera.

## Tests and visual proof

| Case ID | Layer | Setup/action | Expected |
| --- | --- | --- | --- |
| P2-F04-T01 | B/C | Drive Manual mode, neutral, diagonal and conflicting input through the collector seam | Raw aim and release fallback remain usable, no target in Manual and no positional correction |
| P2-F04-T02 | B/C | Score candidates inside, at and outside angle/range/height thresholds, reverse candidate order, exercise exact and epsilon ties | ADR-0023 scores and eligibility match, true maximum governs the tie band, finite correction stays ≤15° |
| P2-F04-T03 | C/D | Use the exact P2-F03 viewport and world LOS with off-screen/behind and obstructed/clear actors, then remove, disable and mark actors dead | No illegal target or stale lock, immediate legal soft fallback and reason, at most one world ray per candidate |
| P2-F04-T04 | C/D | Competing leads for five and six ticks with changed challenger, interruption and rapid intent jitter | Expected winner sequence on every tick, no churn or stale streak across gaps, repeats or changes |
| P2-F04-T05 | C/D | Hard acquire, 180° aim reversal, stable cycle, explicit release, lock loss, focus/reset and fresh input | Correct stable order and reason, no stale auto-relock or reuse of buffered edges |
| P2-F04-T06 | D/F | Three native Windows 1280×720 Forward+ processes at achieved 30/60/120 FPS and fixed 60 Hz, same tick-indexed inputs | Matching IDs, lock transitions, reasons and normalized direction within 0.001, achieved cadence and raw traces retained |
| P2-F04-T07 | E/F | Three moving dummies, known expected targets, camera-relative input, rapid intent, hysteresis, lock and world blocker changes on the exact native export | Independent observer verifies HUD winner/reason, target readability, observable switching, loss and recovery against matching telemetry |
| P2-F04-T08 | A/F | Full scope/provenance/project checks, earlier probes, Windows Development export and standalone launch | Exact candidate identity, clean launch and required previous behavior remain green |

For T07, a builder runs a bounded native scripted recording using normal collector key/joypad events and the production scene. An independent reviewer inspects the gameplay video and matching telemetry, including the five-tick retained incumbent, sixth-tick selection, manual raw aim, lost lock and fresh acquire. This follows the [P1-F02 visual and scripted input proof](../evidence/P1-F02/test-report.md). The observer's judgment supplies the Layer E result. The scripted input path and fixed-rate recording are documented separately from physical input and actual T06 cadence. Store artifact hashes and paths under `D:/stu/repo/ash/ash-requiem-artifacts/P2-F04/<candidate>`.

## Delivery and rollback

At completion, the project status may designate P2-F05 BLOCKED and link its planning stub. That handoff grants no implementation scope.

Use exact frozen product commit and tree, 1280×720 Windows Forward+, fixture seed and bounded trace. Verify normal bootstrap, then stage a byte-identical lab copy with adjacent `override.cfg` selecting the native scenario. Run project governance, smoke, input, motor, camera, conventions and P1 probes. Verify one-feature scope, no spike references, recorded project-owned source, the eight cases and T07 visual judgment. Require independent code/DoD review with zero open BLOCKER/MAJOR and green required PR/main CI. Roll back the selector, candidate class, scenario, probe/runner registration and manifest additions together to the P2-F03 integrated base.
