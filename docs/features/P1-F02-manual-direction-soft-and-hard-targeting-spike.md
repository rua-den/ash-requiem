# P1-F02 — Manual direction, soft and hard targeting spike

- **Phase:** P1
- **Status:** PASS
- **Dependency:** P1-F01 PASS
- **Planning base:** `f91c373bb61d04d9c8a32b124726b2ea21e09347`
- **References:** [Catalog](../FEATURE_CATALOG.md#p1-f02--targeting-intent-spike), [Gameplay contract](../GAMEPLAY_CONTRACT.md), [P1-F01 camera evidence](../evidence/P1-F01/camera-decision-brief.md), [ADR-0006](../decisions/ADR-0006-keyboard-first-p0-f03.md), [ADR-0015](../decisions/ADR-0015-skill-system-delivery.md)
- **Gate:** [P1-F02 gate](../evidence/P1-F02/gate.json)
- **Readiness review:** [P1-F02 Stage A](../evidence/P1-F02/readiness-review.md)

## 1. Outcome and readiness

In the same fixed spatial layouts, show where an intent press aims under manual direction, soft assistance, and optional hard lock. Compare intended and selected targets, persistence, switch latency, visibility and maximum correction. The catalog requires an owner-accepted, evidence-backed targeting ADR for completion.

P0 and P1-F01 are PASS. P1-F01 candidate is `896079c5469d38f2c6a54fb0c984a401324de1ab`. PR #26 closed P1-F04. Both main workflows passed on the planning base, no open CI quarantine was found and native Godot reports `4.7.2.stable.official.ed1daf0bf`. Stage A reviews the full scope, testability, provenance and gates. Start implementation only after ADR-0022, including the rendered player-intent proof method, is owner-accepted and published on main with green required CI, a clean-context reviewer confirms READY with zero open BLOCKER/MAJOR on that baseline, and spec/status/gate agree on READY and pass validation.

## 2. Scope contract

| Path | Deliverable |
| --- | --- |
| `spikes/targeting/targeting_spike.tscn` | One disposable scene, fixed orthographic camera, stationary player, up to three original primitive dummies and one wall. |
| `spikes/targeting/targeting_rules.gd` | Local deterministic selector, scoring, persistence, lock state and correction. |
| `spikes/targeting/targeting_spike.gd` | Normal input route, fixture changes, visibility queries and read-only visual/debug output. |
| `spikes/targeting/targeting_probe.gd` | Headless assertions and rendered input driver using real Godot events. |
| `spikes/targeting/README.md` | Controls, commands, evidence replay and fixture coordinates. |
| This spec and `docs/evidence/P1-F02/**` | Gate, readiness, test/playtest/review reports, decision brief and handoff. |
| `docs/PROJECT_STATUS.json` and `docs/asset_manifest.csv` | Conditional on prior-base owner grant. P1-F02 state/evidence and P1-F05 planning handoff only. Add four PROJECT_OWNED rows AR-PO-0036 through AR-PO-0039 for the scene, rules, controller and probe, respectively. |
| `docs/features/P1-F05-spike-synthesis-and-production-boundary.md` | Conditional at completion only. Matching BLOCKED planning stub for the next active feature, whose readiness is separate. |
| New owner decisions under `docs/decisions/` | Separate authorization and evidence-backed targeting decisions, each subject to owner acceptance. |

All other paths are outside scope. Exclude production targeting, enemy behavior, movement or attack simulation, damage, camera follow, camera policy changes, aim-driven translation or teleport, persistence across scenes, art imports, new plugins, global InputMap changes, and P1-F05 synthesis. One scene, three scripts and one bounded selector instance. Production and other spikes have zero dependency on this spike.

## 3. Runtime and state

Use 60 Hz physics. Input adapter owns held aim and fresh one-shot edges. Process reset first, then mode/fixture changes, then sample intent and conditions, update selection, handle explicit lock/switch, and finally emit the aim sample. Changing fixture or mode, losing focus, or resetting clears pending edges and selection. R returns to the initial fixture, manual mode and screen-up aim. Require a new edge for a held one-shot control after clearing. Hold events and keyboard echo never cycle a target. Zero aim holds last nonzero direction. Opposite keys cancel and diagonals normalize. Convert aim from camera screen axes to the XZ plane. Discard stale aim after reset or focus loss.

Use WASD for aim, J for a sample, Q toggle lock, E cycle, R reset, 1/2/3 select comparison mode, and F1–F6 load fixtures. Route standard Godot left-stick events with a radial 0.25 dead zone, A (south) sample, right shoulder toggle and left shoulder cycle through the same scene adapter. Probe both mapped event types. Keyboard remains a complete route. Mode/fixture keys are scene-only diagnostics. A sample draws raw and resolved aim and records the chosen ID if any. It never moves the player or acts as a hit.

The selector owns soft current ID, consecutive challenger ID and tick count, hard-lock ID and measured transition reasons. The scene provides a bounded snapshot with stable A/B/C IDs, alive/enabled, projected on-screen and in-front-of-camera flags, distance, height, angle and one world-only line-of-sight ray per eligible-by-other-filters dummy from player chest to dummy center. The camera only supplies view information and stays fixed as selection changes. HUD and markers read the selector result.

All assisted candidates must be alive, enabled, valid, within 8 m horizontal range, within 2 m absolute height relative to player aim origin, on screen (inside the viewport and in front of the camera) and unoccluded. Range and height limits are inclusive. A target within 0.000001 m horizontally is ineligible because it has no usable bearing. Reject nonfinite facts or duplicate IDs. Manual never selects an ID and keeps raw aim. Soft uses candidates inside an inclusive 50° intent cone and score `0.75 * (1 - abs(angle) / 50°) + 0.25 * (1 - distance / 8m)`. Find the exact maximum score first, then choose the lowest stable ID among scores within 0.000001 of that maximum. Compare the actual winner score with the incumbent score for the persistence threshold. With no valid incumbent, acquire the best candidate immediately. With a valid incumbent, retain it unless one challenger leads it by at least 0.10 for six consecutive simulation ticks. Reset the count on interrupted lead or challenger change. Invalidation, including leaving the cone, removes the old incumbent immediately and allows same-tick soft reacquisition. Clamp soft aim toward its target to 15° per sample in XZ.

Hard lock mode starts unlocked with manual aim. Q acquires the highest soft-eligible scored target or reports no legal target. The held ID survives aim changes while globally eligible. E cycles eligible IDs in stable order with wrap and ignores the intent cone while locked. Q releases. Global invalidation releases on the affected tick and requires another explicit Q. In hard lock, use target bearing as the aim reference, even when raw intent differs by up to 180°. Record the raw-to-resolved angle and keep the position unchanged. Treat hard lock as an explicit experimental mode. Completion ADR decides whether and how to carry it forward.

## 4. Fixtures and observability

F1 has one front dummy, F2 a symmetric tied pair, F3 three close dummies, with small aim oscillation and a diagnostic crossing that moves one dummy across the aim line on fixed ticks, F4 a legal front dummy and a wall-blocked one, F5 a front dummy plus side and rear dummies that can leave or enter view, and F6 low/high targets and a valid target that can be disabled. Use spike-local diagnostic keys for scripted wall/visibility/invalidation steps. Keep fixture coordinates and diagnostics explicit in the spike README. Probe exact numerical boundaries separately from visual fixtures.

Show mode, fixture, labeled eligible and blocked targets with reasons, raw/resolved directions, scores, current and locked IDs, challenger streak, simulation tick, input device, switch/invalidation reason and latency. Mark manual, soft and lock states with both text and visible geometry. Log bounded transition and sample events with no frame-dependent authority.

## 5. Test plan

| Case ID | Layer | Scenario | Action | Expected result | Evidence |
| --- | --- | --- | --- | --- | --- |
| P1-F02-T01 | A/B | Import, path and provenance | Validate exact checkout, inventory and locked Godot import | Clean import and four original manifest entries within authorized paths | Commands and diff |
| P1-F02-T02 | B/C | Manual reference | Aim front, side, rear, diagonally and at zero input using keyboard and stick events. Sample with and without visible targets | Camera-relative raw and resolved aim agree and selected ID is empty | Assertions and input trace |
| P1-F02-T03 | B/D | Soft scoring and bounds | Compare one front, side/rear, tied pair, and a three-score epsilon chain in forward and reverse enumeration. Cross cone/range/height boundaries and try coincident targets | Expected IDs, factors and tie policy reproduce. Maximum soft correction is 15° | Scores and assertions |
| P1-F02-T04 | B/D | Stability and latency | Oscillate aim among three close enemies. Hold a valid challenger lead and interrupt a lead at five ticks | No jitter switch, old ID held through tick five, new ID on tick six, interrupted streak resets | ID timeline and measured ticks/ms |
| P1-F02-T05 | C/D | LOS and visibility | Use actual occluder rays with clear/blocked/open states and move dummies in/out of frame at the arena edge | No assisted selection through wall or off screen, including legal fallback for soft and immediate hard-lock release | Query and selection trace |
| P1-F02-T06 | B/C | Explicit lock | Acquire, oppose with raw aim, cycle and wrap, hold/echo controls, release and attempt acquire with no candidates | Lock survives aim, only legal IDs cycle once per edge, invalid acquisition stays unlocked | Input, IDs and aim trace |
| P1-F02-T07 | C/D | Invalidation and reset | Disable or remove selected dummy, invalidate all, switch mode and fixture, interrupt focus and reset with controls held | Immediate cleanup, no stale ID or delayed edge, later legal input still works | Snapshots and replay |
| P1-F02-T08 | D/F | Determinism and budget | Run the same tick-stamped event stream twice and at measured 30/60/120 rendered FPS | Same normalized intent, target, scores, timing and correction traces, at most three LOS rays per tick | Raw runs and trace comparison |
| P1-F02-T09 | E | Player-intent and readability | Render matched keyboard and gamepad event sequences through all three modes and review moving output | Direction, target and switch/loss remain traceable, and each mode's tradeoffs are observed on the same layouts | Playtest report, raw input and capture |
| P1-F02-T10 | D/F | Regressions and delivery | Run canonical checks and P0-F03, P1-F01, P1-F03 and P1-F04 probes, then audit frozen diff and CI | No regression, provenance or scope drift and green required workflows | Test/review reports and CI links |

## 6. Manual validation

On each frozen candidate use native locked Windows Godot at 1280×720. Inject `InputEventKey`, `InputEventJoypadMotion` and `InputEventJoypadButton` through `Input.parse_input_event` and the scene's normal input route. Prepare the intended direction/ID and reason before recording. For each keyboard and joypad route, run the same tick-stamped sequence twice in Manual → Soft → Lock and Lock → Soft → Manual order. Use front/side/rear intent, tied pair, close cluster and crossing, wall and reopening, off-screen release at the arena edge, height boundaries, explicit cycle, and disable/reset. Keep each observed sample or transition visible for at least one second. Preserve build/candidate SHA and tree, hardware, viewport, cadence, input type, repetitions, actual duration, tuning, media/log paths and SHA-256. The playtest concerns intent and readability on known prompts. Physical-device ergonomics, hardware parity and player preference are outside the measured outcome. Physical controller verification belongs to the production controller work under ADR-0006.

A separate visual reviewer inspects moving output and synchronized traces for both input routes and counterbalanced orders. Per scenario record declared intent, initial and actual aim/ID, observed rendered event, and whether the event is explainable from visible feedback. Rate four dimensions PASS only if raw and resolved aim are distinguishable, markers consistently identify the selected candidate, persistence/switch reads correctly at the declared input, and visible reason explains rejection/loss. A mismatch to declared aim/ID outside the expected comparison tradeoff, misleading marker, unreadable switch, obscured aim or unexplained loss fails T09, with tick, case and replay link recorded. Keep observations separate from interpretation. Stop on inconclusive visual evidence and obtain the specific missing judgment before completion. The proof method requires explicit owner acceptance in ADR-0022 before implementation.

## 7. Performance, provenance and rollback

Check actual three-target count and ray budget across the same render-cap sequence. Compare simulation payloads in tick order without render-frame indices or wall time, and record observed FPS within 10% after startup. Use bounded telemetry and avoid project-wide scans or per-tick resource creation. Use Godot built-in shapes/text and original scripts only. No external code, assets, GDQuest or Axis imports, or notices required. Keep generated UIDs, caches and local capture media outside the delivery per the repository checks. Before integration preserve the failed trace and abandon the isolated product commits. Leave the accepted authority decisions in history. After integration obtain prior-base rollback authority to remove the five `spikes/targeting/` files and their four manifest rows, preserve the historical evidence with a rollback receipt, reconcile P1-F02 status, gate and P1 phase note, and repair the P1-F05 active handoff. Keep P0, P1-F01, P1-F03 and P1-F04 evidence/status intact. Keep the historical PASS record while an operational quarantine or rollback is being decided. A tracked state change requires a legal status transition and any separately accepted policy change the validator requires. Block P1-F05 and downstream work pending recovery. Supersede the accepted targeting decision through a new ADR and verify rollback governance and main CI.

## 8. Definition of Done and handoff

Require the universal DoD, exact candidate/tree, T01–T10 and substantive recorded manual observations, scope/provenance audit, independent PASS with zero BLOCKER/MAJOR, reviewed fixes and replays as needed, and required PR and integrated main CI. Freeze a local experimental candidate after READY. Bind its trial logs and decision brief to that SHA/tree. Bring the evidence-backed targeting ADR to the owner with the chosen scoring factors, persistence, hard-lock policy, off-screen/LOS behavior and maximum correction. ADR-0022 covers the matching P1-F05 BLOCKED handoff as part of P1-F02 completion. Publish the accepted decision separately on main and verify both required workflows. Rebase the approved P1-F02 readiness/product commits on that new main, freeze the delivery product SHA/tree and rerun T01–T10 including new rendered proof and independent review on that identity. Bind completion reports to the new product SHA and check the entire PR head including the evidence/status commit. P1-F05 receives a matching BLOCKED planning stub in that evidence/status commit. Run required PR CI, integrate when the gate passes and verify exact main CI.

Evidence lives at `docs/evidence/P1-F02/`: `gate.json`, `readiness-review.md`, `test-report.md`, `playtest-report.md`, `review-report.md`, `decision-brief.md`. Raw logs/media stay outside the product tree and are linked from exact-candidate reports. Advisor confirmed READY after publication of ADR-0022 and both required main workflows. The next action is the scoped disposable implementation and local trial freeze.
## 9. Completion and handoff

The accepted policy is [ADR-0023](../decisions/ADR-0023-p1-f02-targeting-policy.md), published before the delivery range on `6ff292a74583e489fbed151cf905fbc57c4ea98b`. The rebased product `51c0b85661a9bcf432f22a3870e23d17520f5593` / tree `8f64d18ce109ae9a606ada133ad612578aeaaff3` passed T01–T10, native keyboard and joypad replay, real-time cadence and independent review with zero open blocking findings. See the [test report](../evidence/P1-F02/test-report.md), [playtest report](../evidence/P1-F02/playtest-report.md), [implementation review](../evidence/P1-F02/review-report.md) and [decision brief](../evidence/P1-F02/decision-brief.md).

The batched delivery requires green PR and exact integrated-main CI. P1-F05 receives a [BLOCKED planning stub](P1-F05-spike-synthesis-and-production-boundary.md) with its own readiness review still pending.
