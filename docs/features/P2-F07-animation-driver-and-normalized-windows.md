# P2-F07 — Animation driver and normalized windows

- **Status:** READY
- **Dependencies:** P2-F05 and P2-F06 PASS.
- **Base:** `b5729f87c6826b9903ac2c3d5ba001fd0b2cc32e`
- **Gate:** [gate.json](../evidence/P2-F07/gate.json)

## Outcome and authority

A visible placeholder poses from the actual player action without owning any state transition. Expose normalized action time and the authored windows from simulation time. The [catalog](../FEATURE_CATALOG.md#p2-f07--animation-driver-and-normalized-windows), ADR-0018 and architecture split remain authoritative. The runner stays unchanged. Godot's animation callbacks, clip length and presentation rate cannot determine phase, eligibility, window boundaries, movement or input consumption.

## Exact scope

| Allowed path | Purpose |
| --- | --- |
| `game/combat/action_windows.gd` | Pure view of authored hit windows and normalized time |
| `game/player/player_animation_driver.gd` | Optional AnimationPlayer presentation adapter |
| `game/player/player.gd` | Optional adapter update after motor and runner, no new authority |
| `tests/integration/p2_f07_animation_probe.gd`, `tests/test_runner.gd` | Contract integration probe and registration |
| `tests/scenarios/p2_f07_animation_lab.tscn` | Inherit the F06 lab route, bind one primitive swing marker and project-owned placeholder clips |
| New generated script `.uid` files | Conditional on Godot generation |
| `docs/asset_manifest.csv` | Append original source, fixture and scene provenance |
| This spec, `docs/PROJECT_STATUS.json` and `docs/evidence/P2-F07/{gate.json,readiness-review.md,test-report.md,playtest-report.md,review-report.md,verified-artifacts.json,handoff.md}` | Gate and exact evidence |
| `docs/features/P2-F08-hit-system.md` | Conditional blocked stub after completion |

Budget one pure window helper, one driver, one opt-in player integration, one inherited lab scene and one probe. Use Godot primitive resources only. Keep previous lab files, runner, motor, collider, collector, targeting, camera, engine setup, InputMap, CI and protected docs outside changes. No hit query, damage, root motion, hitstop, actual character rig, imported clip, new combat move or presentation event controlling gameplay.

## Contracts and behavior

- `ActionWindows.sample(action: CombatAction, elapsed_seconds: float) -> Dictionary` returns normalized progress in [0,1] and an ordered array of currently open authored hit-window indices. Normalize by phase duration sum. Null, invalid total or nonfinite elapsed fail closed to zero and no indices. Finite elapsed below zero or at/above total opens no window. Match F06 Vector2 precision for window comparisons. Window membership remains half-open [start,end), including exact adjacent boundaries. No Node dependencies, animation callbacks or side effects.
- The opt-in driver consumes the player's current resource and runner snapshot after its fixed physics step plus horizontal motor velocity. Instance ID distinguishes repeated moves. Neutral selects idle vs move from horizontal speed (>0.05 m/s). Action uses its exact animation key. The adapter accepts an AnimationPlayer through an exported node reference and a positive, finite presentation rate. Invalid rates are rejected and retain the last valid rate. Use clip length only for visual sampling. Action pose position is clip length multiplied by clamped normalized progress × visual rate. Use paused seek/update without method/audio callbacks. Neutral loops the requested locomotion clip at the presentation rate. Rebind the player or library through a small explicit API and resample on the next update. Report missing/null/zero-length clips with an inspectable key and reason once per changed binding. Recovery with a valid replacement must leave the runner, instance, time and windows untouched.
- Drive a project-owned pivot marker in the native lab using visibly different idle/move and action placeholder clips. Inherit the P2-F06 replay event path and bindings. Visual nodes may use translations/rotations for placeholder poses only, with no player-body movement or collision changes. A missing visual asset is degradable presentation and cannot cancel or delay gameplay. Player scenes without an assigned driver preserve their existing path.

## Tests

| Case ID | Acceptance | Layer | Setup/action | Expected | Evidence |
| --- | --- | --- | --- | --- | --- |
| P2-F07-T01 | Window boundaries | B | Sample before, exactly at and immediately after starts/ends, adjacent windows, null/invalid input and total | Open authored indices only inside half-open bounds, valid normalized value and inert invalid results | Canonical runner |
| P2-F07-T02 | Real runner and speed independence | B/C | Drive the F06 collector/runner with opt-in driver at 0.5×, 1× and 2×, compare per-tick action ID, phase, instance and window indices | Identical authoritative snapshots and window results for same inputs, visibly distinct sampled clip positions | Canonical runner |
| P2-F07-T03 | Failure and replacement | B/C | Mid-action remove the binding or supply missing/empty clip, replace with valid different-length clip, use invalid rate | Explicit diagnostic, no action-state drift, replacement resamples, invalid rate preserves last valid setting | Canonical runner |
| P2-F07-T04 | Locomotion and mode ownership | B/C | Vary horizontal velocity and repeat same action key with fresh instance | Idle/move presentation switches correctly, action pose takes precedence and the new instance restarts its own visual clock | Canonical runner |
| P2-F07-T05 | Build and regression | A/F | Exact canonical wrapper, earlier probes, conventions, Windows export and native bootstrap | All prior groups and conventions pass. Native bootstrap launches with both required markers | Raw wrapper/export/launch logs |
| P2-F07-T06 | Native visual proof | E/F | Fixed-rate native Windows lab replay on exact candidate. Inspect frames at neutral movement, opener startup and active, queued follow-up, and cancel | Actor and swing marker readable. Fixture poses differ across action time and match state readout/log. Presentation introduces no new movement or action transitions | Independent video inspection and tick trace |

## Manual validation

T06 uses the exact Windows Development lab at 1280×720 Forward+, fixed movie recording at 60 FPS, using the inherited scripted input route. An agent independent of implementation inspects actual frames and matches tick/action/phase/instance to telemetry. Use the previously authored movement (ticks 5–20 and 65–82), opener at tick 30, follow-up at 54 and cancel at 106 to identify witness frames. Preserve Exe SHA-256, actual clip/pose observation and trace. Label as software-injected input and visual state proof. Physical keyboard control feel waits for the combined hit build.

## Review and rollback

Stage A must approve scope and proof before synchronized READY. Report F07 cases separately in the canonical runner; retain existing regressions. Archive exact candidate assets under the P2-F07 artifact folder by full SHA. Track test logs, native movie/trace, Windows hash and file digests in verified-artifacts.json. Validate full scope and rollback of opt-in driver/helper without changes to frozen runner/motor state. Stage B separately reviews product and metadata delivery, verifies fixes before recommending merge, then exact PR/main CI gates release.
