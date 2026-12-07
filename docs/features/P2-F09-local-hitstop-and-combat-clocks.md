# P2-F09 — Local hitstop and combat clocks

- **Status:** BLOCKED
- **Dependencies:** P2-F06, P2-F07 and P2-F08 PASS on verified main.
- **Base:** `75d484e910b1ece9c5a163f91b423e0ea5801e5b`
- **Blocker:** Independent Stage A review and synchronized READY.
- **Gate:** [gate.json](../evidence/P2-F09/gate.json)

## Outcome and authority

A confirmed hit in the Windows lab briefly holds the attack pose and the struck dummy's reaction clock. During the hold, the keyboard collector still timestamps input and the camera and HUD continue updating. The same action resumes on the same instance and deals damage only once. [Catalog](../FEATURE_CATALOG.md#p2-f09--local-hitstop-and-combat-clocks) · [ADR-0018](../decisions/ADR-0018-p1-f03-hit-and-feedback.md)

## Scope contract

| Path | Purpose |
| --- | --- |
| `game/combat/local_hitstop.gd` | Small participant-owned integer clock and request policy |
| `game/combat/melee_hitbox.gd`, `game/combat/hit_receiver.gd`, `game/player/player.gd` | Route accepted authored feedback to its two participants and gate local state updates |
| `tests/integration/p2_f09_hitstop_probe.gd`, `tests/test_runner.gd` | Canonical direct and integration tests |
| `tests/scenarios/p2_f09_hitstop_lab.gd`, `tests/scenarios/p2_f09_hitstop_lab.tscn`, `tests/fixtures/p2_f09/hitstop_opener.tres` | One inherited lab, native replay, debug proof and authored 50 ms fixture |
| Matching generated sidecars for new scripts | Conditional on Godot generation |
| `docs/asset_manifest.csv` | Append original source and fixture provenance |
| This spec, `docs/PROJECT_STATUS.json`, `docs/evidence/P2-F09/{gate.json,readiness-review.md,test-report.md,playtest-report.md,review-report.md,verified-artifacts.json,handoff.md}` | Feature evidence |
| `docs/features/P2-F10-combat-debug-overlay-and-telemetry.md` | Conditional next-feature BLOCKED stub at closure |

All other paths are outside the contract. One clock value per participant, no extra query pass, no dependency, singleton, engine/global pause, camera feature, audio or hit effects, target reaction implementation, input schema or buffer policy change. Preserve the motor path and all existing F06–F08 resources and scenes. Use original project primitives. Product code keeps no dependency on labs or spikes.

## Runtime contract

- Use a shared monotonically advancing fixed feedback tick from the 60 Hz physics frame and independent participant deadlines. On an accepted event during tick N with authored duration D, schedule the next ceil(D × 60) whole ticks, beginning at N+1. Keep the boundary stable for exact 0.05 s, which holds three subsequent ticks. Zero, negative or nonfinite durations do not request feedback. Guard integer conversion for finite overflow. Query the deadline against the same tick regardless of participant process order. Later positive requests extend to the maximum requested end tick, never add durations. Same-tick requests commute. Remaining ticks use the current feedback tick; expiry clears the hold before the first resumed action/target step.
- The hitbox schedules once per accepted receiver event, after immutable damage acceptance. Use the actual target object already resolved by the existing query. The attacker owns its local clock through the melee hitbox; each receiver owns its own clock. Duplicate/rejected hits, disabled feedback and zero-duration payloads schedule no hold. An unrelated receiver is unaffected. Optional feedback changes timing only and leaves the accepted hit identities, payload and damage intact. The passive receiver exposes a local reaction tick count and hold state; no new gameplay reaction is authored.
- For a held attacker tick, advance the collector once and preserve original edge timestamps and normally expiring input. Skip the attack runner step, attack query and the attack animation update. The existing movement motor continues its independent step; hitstop holds the attack pose and clock. The receiver's local reaction tick does not advance on held ticks. Camera and HUD continue on existing clocks; the lab readout shows elapsed action time, collector tick, camera/HUD progression, target reaction tick and both holds. The lab may animate a diagnostic marker using the target reaction clock. Production never sets global engine time scale or changes process modes.
- Resume the same action, instance, elapsed simulation time and registry. Invalidate only the hitbox's sweep anchor after each skipped query so resumed movement cannot bridge frozen travel. Preserve ordinary opt-out gameplay when no hold is scheduled. Reset and focus interruption clear the attacker hold and stale sweep history along the existing reset/interrupt pathways. Resetting target health clears its own hold and reaction tick. The lab reset resets both participants.

## Required tests

| Case ID | Layer | Setup | Expected | Evidence |
| --- | --- | --- | --- | --- |
| P2-F09-T01 | B | Request zero, negative, nonfinite, fractional, exact 50 ms and overlapping duration at same or later ticks, in reversed same-tick order | No invalid request. Deterministic maximum deadline, exact expiry and reset | `runner.log` |
| P2-F09-T02 | C | Real Area3D hit, single receiver plus unrelated receiver, optional feedback on/off and no-hit case | Same accepted event and damage, independent participants and no duplicate, zero/whiff no pause | `runner.log` |
| P2-F09-T03 | C/D | Inject W and J through real collector during hold, check queue/cancel boundary and an aged edge during a longer hold | Collector advances, original edge is handled once on release or expires under existing policy. Windows and hit queries resume on the same instance, without stale sweep bridging | `runner.log` |
| P2-F09-T04 | C/D | Interrupt or reset while held and restart both participants, check receiver reaction and camera/HUD independence | No stale hold, stale event or reused sweep anchor in new run. Unrelated actor clock, collector, camera/HUD and engine scale unaffected | `runner.log` |
| P2-F09-T05 | D/F | Windows native software replay, exact same binary at achieved 30/60/120 render caps and fixed 60 Hz physics. Compare feedback off on the same fixture | Identical full fixed-tick trace across caps, one hit 100 to 90. Enabled route freezes three ticks and resumes; disabled preserves event and has no hold | `trace-{30,60,120,off}.jsonl`, `replay-comparison.json` |
| P2-F09-T06 | E/F | Independent visual inspection of fixed 60 FPS Windows capture with injected W/J, pause and resume, compare raw telemetry | Actual approach, hit confirmation, held attack pose with stopped target reaction marker, live camera/HUD and resumed pose. Label software input, no physical feel claim | `playtest-report.md`, `hitstop-replay.avi`, `hitstop-replay.jsonl` |
| P2-F09-T07 | A/F | Strict wrapper, prior canonical groups, conventions, native standalone bootstrap and normal lab opening | All regressions, Windows export and exact native boot passed | `run-checks.log`, `windows-export.log`, `windows-smoke.log` |

## Native proof and DoD

Reuse F08 lane, dummy identity and attack timings. Hold W during ticks 5–19, press J at tick 30, and generate one attack press during the hold. At tick 36 the first hit deals 10 and schedules hold on ticks 37–39. Trace post-player per-tick state: action elapsed/instance/phase, collector tick and edge identity/decision, motor position, accepted hit and target health, target reaction tick, camera and HUD updates, remaining deadlines, actual engine scale and render timestamps. Inspect movement and visual hold/resume on the same native build. Native cadence uses at least five consecutive one-second bins within 10% at each cap after stabilization and matching action/hit/hold digests independent of timestamps. Fixed-rate capture is separate from cadence measurement. Keep raw logs, exact commands, SHA/tree and artifact hashes including executable. Independent reviewers inspect visual evidence and full exact candidate. Require T01–T07, zero open blocker/major, scope PASS, DoD complete, and both exact PR and main workflows. Physical input feel is a separate activity.

Rollback by reverting the scoped product and lab using governed delivery. Preserve F08 and its exact evidence. A reversal of clock authority or change beyond the paths above requires a prior-base accepted decision.
