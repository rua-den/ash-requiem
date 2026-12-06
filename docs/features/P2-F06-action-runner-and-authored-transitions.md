# P2-F06 — Action runner and authored transitions

- **Phase:** P2
- **Status:** READY
- **Base:** `9d8950b9c49fa795215328f55224a753ef8f9404`
- **Dependencies:** P2-F01 and P2-F05 PASS.
- **Decisions:** ADR-0018 for authoritative phase timing and attack identity, ADR-0025 for collector authority.
- **Gate:** [gate.json](../evidence/P2-F06/gate.json)

## Outcome and readiness

The real player collector can start a validated fixture action and exercise authored transition decisions on the fixed-step runner. The observable state includes action ID, phase, elapsed simulation time, instance ID and explicit input decisions. The [catalog](../FEATURE_CATALOG.md#p2-f06--action-runner-and-authored-transitions) requires legal and illegal transitions, interruption at every phase, no stuck state after forced cancellation and correct consumption. The locked Godot editor, native Windows route, integrated prerequisite CI and [independent Stage A](../evidence/P2-F06/readiness-review.md) satisfy readiness.

## Scope contract

| Path | Class and purpose |
| --- | --- |
| `game/combat/action_runner.gd` | One production runner owning execution and diagnostics |
| `game/player/player.gd` | Optional runner setup and step through existing collector and motor outputs, cancel/reset wiring |
| `tests/integration/p2_f06_action_probe.gd`, `tests/test_runner.gd` | Deterministic runner/collector probe and registration |
| `tests/scenarios/p2_f06_action_lab.gd`, `tests/scenarios/p2_f06_action_lab.tscn` | Single native WASD/J/K lab, bounded replay and phase/readout evidence |
| `tests/fixtures/p2_f06/{opener,follow_up,cancel}.tres` | Three project-owned action fixtures, one neutral opener and one destination per route |
| Generated `.uid` sidecars for new scripts | Conditional on engine generation |
| `docs/asset_manifest.csv` | Append-only registrations for original scripts and fixtures |
| This spec, `docs/PROJECT_STATUS.json` | Scoped readiness and completion status |
| `docs/evidence/P2-F06/gate.json`, `readiness-review.md`, `handoff.md` in the same directory | Readiness, gate and handoff |
| `docs/evidence/P2-F06/test-report.md`, `playtest-report.md`, `review-report.md`, `verified-artifacts.json` | Exact automated evidence, independent visual review, scope and DoD, content hashes |
| `docs/features/P2-F07-animation-driver-and-normalized-windows.md` | Conditional at full completion only, BLOCKED planning stub |

Use the existing player and fixed camera resources in the lab, one flat primitive arena and one diagnostic text readout. Use no new dependencies or external art. Lab actions are data fixtures, with no production chain, heavy attack design, movement requests, live targeting, animation driver, hit detection, damage, hitstop, guard, Issen or new overlay system. All unlisted paths are outside scope, including existing selector/camera/motor/collector implementation, player scene, bootstrap, project bindings, exports, CI, protected contracts and spikes. The player flow with no configured action set continues using its existing motor path.

## Runner and player contract

- Configure a runner with the CombatAction set, supplied AnimationLibrary and opener ID. Validate once through P2-F05 before indexing by action ID. Refuse a failed validation or nonexistent opener, report actionable errors, and leave execution neutral. An opt-in configuration on the player root passes assets into the runner. The lab supplies the three scene resources and a library with their resolved keys. Binding confirmation has no runtime playback or animation callbacks.
- Each invocation of the runner step represents one 60 Hz simulation tick. The player advances the existing collector, steps the existing motor and passes grounded state and current collector into the runner once. Runner reports action-relative time as integer elapsed ticks divided by 60. At the tick of each newly accepted action the elapsed count is zero. Advance the existing action once at each later step. Determine phase from startup and active end and total with half-open intervals. Treat seconds within 1e-9 of a phase endpoint as that endpoint. Skip zero-duration startup or recovery. Compare sampled authored windows in Vector2 component precision as in P2-F05. No accumulation from render delta, interpolation or signals. A state snapshot exposes ID, phase, elapsed seconds, action time bounds, instance ID, queued destination and latest owned-input decision with its sequence.
- The runner uses the P2-F01 pending edges and consumption API. Consider only press edges for `attack` and `heavy_attack` in collector sequence order. Only the oldest matching edge can consume on its own tick or earlier retained ticks. The runner removes an owned press exactly once when it decides start, queue, cancel or reject. Rejecting consumes the owned press to prevent surprise action after neutral. Releases and other action edges remain in the collector. Expired edges are unavailable. No duplicate release or repeated held event can restart an action.
- Neutral accepts `attack` to the configured opener if eligible. During an action, `attack` inside its queue interval reserves the first eligible authored follow-up in list order, bounded to one reservation. Reserve consumes the collector edge immediately. Natural end rechecks that destination against current context, then starts it with a fresh instance ID or drops it and becomes neutral. `heavy_attack` during a matching authored cancel window takes the first eligible matching destination in list order, starts it immediately, and clears any queued follow-up. Neutral rejects `heavy_attack`. An owned press outside allowed windows, a second queued press, an unavailable destination, or an extra owned press after the same step already accepted a start or cancel is consumed with a reason. At natural end resolve a prior reservation before new presses for that step. At most one new action starts per step.
- Source constraints consult the grounded context at the attempted transition. Required targeting consults a caller-supplied availability flag. This lab passes false and fixtures use optional targeting. Test both flag values directly. The runner exposes destination constraint as authored data and applies no grounded-state change, targeting correction or displacement. These stay with their respective systems. Missing eligibility never causes an automatic alternate action besides the next explicitly authored eligible candidate.
- Each accepted start allocates the next positive monotonic instance ID for this single runner session. Interruption or forced cancel clears current action, queued destination and instance and discards retained owned presses, with bounded reason evidence. Reset and focus loss use the same cleanup. Unrelated collector input remains available on runner-only interruption. Existing player reset still clears collector and motor. Neither reset nor interruption rewinds the instance ID counter within a runner session. No state or armed queue survives scene recreation.

## Test matrix

| Case ID | Acceptance | Layer | Setup/action | Expected | Evidence |
| --- | --- | --- | --- | --- | --- |
| P2-F06-T01 | Authoritative phase ranges | B/C | Valid resources through runner, tick at and immediately around startup, active, recovery endpoints including zero startup/recovery, omit AnimationPlayer | Phase, elapsed ticks and terminal cleanup match the authored timeline without any visual signal | `test-report.md`, `runner.log` |
| P2-F06-T02 | Authored follow-up | B/C | Send actual keyboard/gamepad intent to real collector before, inside and at/after queue boundary, plus two legal presses | Only a legal first reservation survives, consumes exactly once and starts a fresh instance on natural completion | `test-report.md`, `runner.log` |
| P2-F06-T03 | Authored cancel/eligibility | B/C | Send early/in-window/late cancel presses, queue then legal cancel, multiple presses in one step, vary grounded and required-target context | Only a legal cancel immediately replaces action, clears reservation and raises instance ID. Ineligible and duplicate attempts return explicit reasons | `test-report.md`, `runner.log` |
| P2-F06-T04 | Interruption and reset | B/C | Force cancel in startup, active and recovery, interrupt with reserved follow-up and pending owned presses, reset, leave idle then send fresh press | All earlier state and owned presses cleared with diagnostics. Unrelated press remains on runner interruption and a fresh attack succeeds | `test-report.md`, `runner.log` |
| P2-F06-T05 | Input ownership | B/C | Repeat/hold, interleave collector commands and release, force an old edge to expire, invalidate a reserved destination, configure invalid set or opener | No repeated, stale or invalid execution. Original input order preserved and unrelated edges still inspectable | `test-report.md`, `runner.log` |
| P2-F06-T06 | Native deterministic route | D/F | Exact Windows Development lab in separate achieved 30/60/120 render cap runs, fixed 60 physics, identical tick-scripted WASD/J/K route through Godot collector callbacks | Matching action/instance/phase/decision traces per physics tick, with locomotion displacement and measured cadence | `test-report.md`, `trace-30.jsonl`, `trace-60.jsonl`, `trace-120.jsonl`, `replay-comparison.json` |
| P2-F06-T07 | Delivery regression | A/F | Full governance/range/runtime, prior probes and P0-F03 conventions, Windows Development export and unchanged bounded bootstrap smoke | Exact candidate passes prior checks, export and both Windows bootstrap markers with clean logs | `test-report.md`, `run-checks.log`, `conventions.log`, `windows-export.log`, `windows-smoke.log` |
| P2-F06-T08 | Independent native visual proof | E/F | Compare actual fixed-rate AVI frames and tick telemetry from the exact Windows export for scripted movement, queued follow-up and forced branch cancel | Independent observer confirms readable phase/action/instance information, matching motion and both transitions in video and trace | `playtest-report.md`, `action-replay.avi`, `action-replay.jsonl` |

## Native proof

J is the existing attack binding and K the existing heavy-attack binding. The fixture opener uses 0.10/0.10/0.20 seconds for startup/active/recovery, queue [0.25, 0.35) and cancel [0.20, 0.30). Follow-up and cancel destinations use 0.05/0.10/0.05 seconds and no outgoing transitions. These are verification values. The lab shows movement, action phase/ID, queue and last rejected or accepted command.

For each 480-tick replay, send W down/up at 5/20 and D down/up at 65/82. Send J presses at 30, 35, 45, 90, 105 and 140, and K at 100, 106 and 162, with each J/K release on the following tick. Inject before the same physics tick's player step, with ordinary Input.parse_input_event delivery and input accumulation disabled in replay only. Expect early J rejection at 35, queue at 45, follow-up at 54, early K rejection at 100, queue at 105, K cancelling at 106, and late K rejection at 162. The lab uses the regular player control path and native callback. Sample diagnostics after the player step.

Exclude wall time, render counts and measured FPS when comparing state traces. Require 30/60/120 achieved FPS within 10% over at least five steady seconds, stable 60 Hz sampling and identical action-state sequence. Use one separate fixed-rate 60 FPS capture for T08. Keep the capture distinct from the achieved-rate measurements. For T06 store per-cap timestamped frame and tick logs in the three named traces, with the comparison containing achieved rates and the matching per-tick state sequence hash.

## Manual validation

T08 is independent visual inspection of an actual native Windows 1280×720 Forward+ Development lab recording and its tick telemetry. A separate reviewer from the builder examines the visible player motion, the queued follow-up (ticks 45 and 54), and the cancel (ticks 105 and 106), recording actual tick/frame, state and reason matches in the canonical manual report. Fail if the actor or diagnostic readout is obscured, if either transition disagrees with telemetry, or if the exact build and source trace cannot be identified. Mark the capture as software-injected input. The physical-keyboard control-feel session remains consolidated with the later combined movement, action and hit build.

## Performance, evidence and rollback

Bound each step by the existing 32-edge retention, one reservation and authored transition lists. Validate assets only on setup. No physics queries, animation listeners or external resources. Register newly tracked original source, scenes and action fixtures. Archive raw outputs under `D:/stu/repo/ash/ash-requiem-artifacts/P2-F06/<full-candidate-sha>/`. The tracked `verified-artifacts.json` records full candidate SHA/tree, Windows executable SHA256, exact relative filename, byte size and SHA256 for each T01–T08 artifact named above, plus import and capture logs `godot-import.log` and `action-replay.log`. The test and playtest reports link that manifest and each case's evidence. Record exact product SHA, all case results, candidate build and hardware, commands, performance bounds, provenance and independent Stage B. Re-review all blocking fixes and the exact metadata-only delivery. Required exact PR-head and integrated main CI govern delivery.

Remove the opt-in fixture composition and revert the runner/probe in the branch for local rollback. After integration follow repository rollback authority, retain evidence and block dependent work if the runner contract is unavailable. Base motor, camera, collector and bootstrap use their existing paths.

## Handoff

See [readiness and prior integration evidence](../evidence/P2-F06/handoff.md).
