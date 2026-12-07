# P3-F01 — Light ground chain

- **Status:** BLOCKED
- **Dependencies:** P2-F11 and Phase P2 PASS.
- **Base:** `bf869f648a3dafaa1c4051d43a9bc43437b47903`
- **Scope amendment:** [ADR-0029](../decisions/ADR-0029-p3-f01-queued-action-runner-correction.md)
- **Gate:** [gate.json](../evidence/P3-F01/gate.json)

## Outcome and authority

A grounded player can approach dummy 101 with WASD and use three separate J presses to land a light opener, continuation and finisher. One accepted input reserves the next authored action. Readable placeholder poses and hit reactions distinguish steps. [Catalog](../FEATURE_CATALOG.md#p3-f01--light-ground-chain) · [Gameplay contract](../GAMEPLAY_CONTRACT.md) · [Timing ADR-0018](../decisions/ADR-0018-p1-f03-hit-and-feedback.md) · [Targeting ADR-0023](../decisions/ADR-0023-p1-f02-targeting-policy.md)

## Scope

| Path | Deliverable |
| --- | --- |
| `game/combat/light_chain/{light_opener,light_follow,light_finish,light_chain_animations}.tres` | Three production ground light resources and original placeholder animation library |
| `game/combat/action_runner.gd` | ADR-0029 current-step queued-start guard only. Persistent decision output and real same-step duplicate suppression stay intact. |
| `game/player/player.gd` | Optional existing F04 selector/target binding and one bounded correction decision at action start |
| `tests/scenarios/p3_f01_light_chain_lab.{gd,tscn}` | One inherited F10 Windows lab, actual keyboard path, reaction presentation and bounded replay |
| `tests/integration/p3_f01_light_chain_probe.gd`, `tests/test_runner.gd` | Canonical integration cases exercised through actual player, runner, hitbox and receiver |
| Matching generated sidecars for new scripts | Conditional on generation |
| `docs/asset_manifest.csv` | Append original project-owned resources and test provenance |
| This spec, `docs/PROJECT_STATUS.json`, `docs/evidence/P3-F01/{gate.json,readiness-review.md,test-report.md,playtest-report.md,review-report.md,verified-artifacts.json,handoff.md}` | Exact evidence |
| `docs/features/P3-F02-heavy-or-delayed-branch.md` | Conditional BLOCKED metadata stub at closure |

Budget three authored attacks, one animation library, one opt-in wiring point, one lab, one probe, existing selector and dummy. All other paths excluded. Preserve all runner behavior outside the ADR-0029 correction, plus motor, hit geometry, input/buffer semantics, target scoring, simulation clock, hitstop and previous scenes. No new damage/reaction framework, AI, heavy branch, aerial work, style scoring, global time change or new assets from outside the project. Rollback reverts this package and leaves the F10 Windows lab intact.

## Gameplay contract

- Three grounded attacks, `light_opener` (10 damage), `light_follow` (12), and `light_finish` (16). All have 0.100 s startup, 0.100 s active and 0.200 s recovery. Hit window is [0.10,0.20); opener and continuation queue [0.25,0.35) with one authored successor, finisher has no successor. Use 50 ms local hitstop on each accepted contact. Authored style events identify each distinct hit; no score, rank, combo multiplier or new event bus. Opener remains usable without a target. Continuation and finisher require current live eligible target, revalidated when the queued transition resolves. Death or removal of target before transition drops the reservation. Focus interrupt and R reset clear queued input and stale hit/hold state through existing APIs. Presses outside authored windows are rejected as consumed edges, and held/echo, mash and finisher cannot silently queue a further hit.
- Use the existing selector in soft mode and existing health/targetability. Opt-in only when matching scene dependencies are present; existing player call paths keep their prior behavior. The selected live dummy at action start can correct the hitbox facing once, capped at the smaller of the authored maximum and 15 degrees. Require an authored turn window containing elapsed zero ([0.0,0.05) for these fixtures). Pass horizontal corrected direction to the hitbox once on new instance; later ticks preserve the hitbox latch and never apply cumulative turns or motor displacement. Use raw facing when no eligible target. Use camera/world existing checks. There is no positional magnetism or lock-on API change.
- Use existing animation driver and actual authored keys. Provide distinguishable opener/continuation/finisher swing poses and an observable temporary target reaction driven by accepted damage and receiver reaction time. Readout names the current step, queue decision, instance, receiver health, last damage, and last accepted style event. Presentation reads simulation state. The Windows lab may show a passive color/pose reaction and a fixed marker for target selection. Gameplay runs with diagnostic presentation hidden. Optional reset in this lab restores dummy health and player spawn for repeatable attempts via the existing reset seam. No change to shipping key mappings.

## Required tests

| Case ID | Layer | Setup | Expected | Evidence |
| --- | --- | --- | --- | --- |
| P3-F01-T01 | B/C | Validate authored resources and real grounded W/J route with three timely presses | Three distinct instances and poses, exact damage 10/12/16, health 100→90→78→62, distinct accepted style events, three ticks of local hold for each hit | `runner.log` |
| P3-F01-T02 | B/C | Before-open, exact open, last in-window and exact close/late J, repeated and echo/mash in real collector | Only authored half-open inputs reserve one next action. No hold-repeat, unintended startup, fourth hit or stuck phase. A queued transition suppresses another owned press in the transition tick and permits an in-window press on a later tick | `runner.log` |
| P3-F01-T03 | C | Use real player key events to queue and interrupt. In a separate run kill or remove the actual live receiver before its queued successor resolves. Reset and replay | Queue/hold/input cleaned on interrupt or reset; required next action drops for dead target, no stale damage. Fresh normal route works | `runner.log` |
| P3-F01-T04 | B/C | Live eligible target off raw aim, out of range or dead target and current authored turn interval | Prove nonzero capped correction with an accepted off-axis hit, raw-facing controls for invalid targets, and a fixed facing latch through motion after startup. Compare authoritative outcomes with presentation on and off | `runner.log` |
| P3-F01-T05 | D/F | Native exact Windows software W/J replay with achieved 30/60/120 render caps, fixed 60 Hz physics | Matching 480-tick action/input/hit snapshots. Three accepted hits and clean neutral terminal state, correct queue and no duplicate or stale hit | `trace-{30,60,120}.jsonl`, `replay-comparison.json` |
| P3-F01-T06 | E/F | Independent manual responsiveness and visual inspection of exact fixed-rate native movie and matched gameplay/keypress timestamps | Reviewer assesses readability of attack/queue acknowledgement, distinct impact/reaction poses and visible reset/terminal recovery. Measure actual event spacing and disclose software input and limits of physical control feel | `playtest-report.md`, `light-chain-replay.avi`, `light-chain-replay.jsonl` |
| P3-F01-T07 | A/F | Full strict previous suite and conventions, Windows development export, standalone bootstrap and normal combo lab launch | All earlier groups, exact build/normal launch, provenance, governance and required PR/main CI pass | `run-checks.log`, `windows-export.log`, `windows-smoke.log` |

## Native route and evidence

Fresh native lab, W on ticks 5–19 and J at ticks 30, 49 and 76 with one-tick releases. Expected action starts 30/57/84 and first active hits 36/63/90, each at local 0.10 seconds. On each accepted hit hold the next three ticks. With no more input, return neutral at tick 111 with health 62 and hit count 3. Keep input event sequence and complete 480 physics rows; capture active windows, elapsed, queue state, hit event payload, reaction and marker pose, selection and motor snapshots, and actual render cadence. Match non-render state with five consecutive one-second bins within 10% and mean in tolerance per cap. Fixed 60 FPS capture is separate. An independent video reviewer manually judges readability and visible responsiveness with the accepted software event schedule, including queue acknowledgement versus intentionally delayed transition. The catalog requires a manual responsiveness report. Keep actual capture, reviewer observation and corresponding input/action timestamps. Physical human hand feel is separate and must not be claimed from injected input.

DoD requires each T01–T07 PASS with artifact hashes, exact candidate/SHA/tree, no skipped cases, independent review and video, scope and provenance PASS, zero open blocker/major, and both exact PR/main workflows. Preserve earlier branches and artifacts.
