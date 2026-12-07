# P2-F08 — Hit system

- **Status:** READY
- **Dependencies:** P2-F05 and P2-F06 PASS. P2-F07 is integrated and supplies the sampled window helper and visible fixture base.
- **Base:** `a850ae7f981c36d77b7233af0316638d5b058a0b`
- **Gate:** [gate.json](../evidence/P2-F08/gate.json)

## Outcome and authority

Open the native hit lab, walk toward the dummy using WASD, and press J to land a real attack through the collector, action runner, authored active window, physics hitbox query and receiver. See the hit count and health change. The [catalog](../FEATURE_CATALOG.md#p2-f08--hit-system), ADR-0018 and architecture govern title scope. The runner owns action timing and instance IDs. The hitbox owns query history, eligibility and registry. The receiver owns damage and health. Presentation reads those states.

## Exact scope

| Path | Purpose |
| --- | --- |
| `game/combat/melee_hitbox.gd`, `game/combat/hurtbox.gd`, `game/combat/hit_receiver.gd` | Three production components for query/registry, collider-to-receiver binding and authored damage acceptance |
| `game/player/player.gd` | Optional hitbox hookup after runner step and reset cleanup |
| `tests/integration/p2_f08_hit_probe.gd`, `tests/test_runner.gd` | Canonical multi-case physics integration and registration |
| `tests/scenarios/p2_f08_hit_lab.gd`, `tests/scenarios/p2_f08_hit_lab.tscn` | Inherited movement/animation lab with one dummy, hit telemetry, health and debug shape |
| `tests/fixtures/p2_f08/dummy_opener.tres` | Native proof action with existing opener timing, binding and authored damage 10 |
| Matching UID sidecars for new scripts | Conditional on generation |
| `docs/asset_manifest.csv` | Append original source/fixture provenance |
| This spec, `docs/PROJECT_STATUS.json` and `docs/evidence/P2-F08/{gate.json,readiness-review.md,test-report.md,playtest-report.md,review-report.md,verified-artifacts.json,handoff.md}` | Scoped gate and evidence |
| `docs/features/P2-F09-local-hitstop-and-combat-clocks.md` | Conditional closure planning stub |

Budget three small components and one optional wiring path, one lab, one fixture and one probe. All other paths are excluded. Reuse the F07 lab and F06 input replay schedule. Preserve existing bindings, runner, windows, motor, hurtbox layer definitions, camera, selector, earlier scenes/fixtures, engine settings, export presets and CI. Exclude AI, guard, reactions beyond damage/health, hitstop, physics body displacement, occlusion policy, effects pipeline and full combat tuning. The native proof uses a flat open floor and one passive dummy.

## Runtime contract

- A hitbox Node3D consumes the current CombatAction, action snapshot, motor global position and planar facing after normal movement and runner step. The optional player path has no effect when absent. The attack instance must be positive and sample inside an authored half-open hit window via ActionWindows; otherwise do no physics query. Track direction across startup and active. Latch normalized horizontal facing once per new instance, with facing fallback toward local forward if degenerate. A sphere radius 0.25 m at motor center plus 1.0 m latched forward is the proof geometry. Animation transforms and visual nodes never supply hit geometry.
- Query native physics Area3D colliders on configured hurtbox mask (player proof uses existing enemy_hurtbox layer 5). Exclude bodies. Between consecutive valid samples of the same instance and same window, sample both endpoints at spacing no larger than 0.25 m, including one sample for coincident positions. First active sample anchors at current center. The 4 m supported step envelope gives at most 17 samples. Never bridge outside the active window, instance changes, changed windows or reset. Use max 16 raw results per sample and fail the whole tick before any damage for saturation (16 results returned), nonfinite displacement, travel >4 m or ambiguous duplicate receiver IDs referring to different receivers. Record failure reason and sample count. No world-body ray or attack motion.
- The hitbox has exported positive integer `attacker_receiver_id` and `attacker_team`, configured by the consuming scene. A missing or nonpositive value fails closed before query. The attacker ID remains reserved even when the attacker has no receiver in this lab. A hurtbox resolves to a configured HitReceiver Node with exported positive integer `receiver_id` and `team_id`. Positive team identifiers are opaque equality keys. Reject invalid identities, disabled or missing hurtboxes/receivers, dead receivers, and any receiver whose ID equals the attacker ID even across team keys. Reject any equal-team receiver even when its ID differs. Distinct hurtboxes resolving to the same receiver ID and receiver count once. Deduplicate candidates, then apply accepted hits in ascending receiver ID order. Collect before applying so engine order does not decide damage. Registry is bounded to 64 accepted receiver IDs in one instance/window registration. Fail closed before damaging if staged new registrations would overflow. Clear registry on instance change and reset. Within an ordinary instance one receiver can be hit once across all windows. Reset on a later authored hit window only for a validated enabled RESET_PER_WINDOW action; repeat samples in that same window cannot re-hit.
- Copy authored payload fields to an immutable dictionary with attack instance, receiver ID, window index and latched direction. Do not read damage values from the visual scene. Apply finite nonnegative damage and clamp receiver health to zero. Zero damage remains inspectable. No extra reaction, global time or implicit re-hit. Readouts expose accepted event order, damage, before/after health, instance and window, plus last sample count, reason, current debug sphere and bounded registry size. Native lab shows health and cumulative hits derived from accepted receiver events. Debug visibility cannot modify acceptance.

## Tests

| Case ID | Acceptance | Layer | Setup/action | Expected | Evidence |
| --- | --- | --- | --- | --- | --- |
| P2-F08-T01 | Real overlap and once per instance | B/C | Real Area3D overlap for multiple frames and two hurtboxes with one receiver. Change instance and test reset | Exactly one hit per ordinary instance with immutable payload and fresh valid re-hit | `runner.log` |
| P2-F08-T02 | Production crossing and bounds | C/D | 4 m crossing with neither endpoint touching, same/opposite movement directions, first active sample, invalid or >4 m segment and saturated query | Detect supported crossing with ≤17 points, skip overflow/invalid tick without partial damage or bridging | `runner.log` |
| P2-F08-T03 | Deterministic targeting and filters | C/D | Multiple targets with reversed insertion order, same-ID self with other team, different-ID ally, missing/nonpositive identity, disabled hurtbox, disabled/dead receiver and ambiguous duplicate IDs | Distinct accepted receiver IDs apply in same stable order; self and ally are independently excluded and invalid or ambiguous cases cannot cause damage | `runner.log` |
| P2-F08-T04 | Authored windows and multi-hit | B/C | Before/at/after hit boundaries, target entering after closure, repeated queries and distinct authored reset window | Ordinary instance never re-hits across windows. Enabled reset re-hits exactly once in each separated window. No query while inactive | `runner.log` |
| P2-F08-T05 | Movement and presentation isolation | C/D | Real player collector J after movement, fixture hitbox enabled, visual debug toggled, fresh restart/reset | Track actual movement and action windows. Same hit and damage with debug on/off and after a fresh replay | `runner.log` |
| P2-F08-T06 | Measured native replay | D/F | Exact Windows lab in separate achieved 30/60/120 render cap runs, fixed 60 Hz physics, inherited software input through Godot callback | 480 matching action/hit snapshots, exactly one damage hit on instance 1 at active entry, dummy goes 100→90 and no later duplicate | `trace-30.jsonl`, `trace-60.jsonl`, `trace-120.jsonl`, `replay-comparison.json` |
| P2-F08-T07 | Independent native visual proof | E/F | Inspect exact native 1280×720 movie and tick trace at motion, swing and confirmed hit | Actor, dummy, strike marker, health and hit readout visible. Match damage and instance to telemetry. Explicit software input label | `playtest-report.md`, `hit-replay.avi`, `hit-replay.jsonl` |
| P2-F08-T08 | Exact build and regression | A/F | Canonical wrapper, earlier tests, conventions, Windows export/bootstrap and normal interactive lab launch | Earlier behavior remains green. Standalone bootstrap prints markers. Non-replay lab opens and remains interactive | `run-checks.log`, `windows-export.log`, `windows-smoke.log` |

## Native proof

Use inherited 480-tick input including W at 5–20 and J at 30. Configure the player hitbox with attacker ID 1 and team 1. Place dummy at world `(-1.6, 0.9, -1.6)` with a sphere hurtbox radius 0.30 m, team 2 and stable ID 101. The first opener startup ends at tick 36, and the hitbox overlaps at that tick. Keep dummy stationary, max and initial health 100. Later authored actions and opener locations in the 480-tick route do not deal additional damage. Log each physics snapshot with motor position, action/phase, instance, receiver, damage/hit count, health and query evidence. Record movement, first hit and unchanged health through its active ticks.

Measure native cadence after tick 60 by render timestamps and keep at least five consecutive one-second bins within 10% per 30/60/120 cap with mean in tolerance. Hash exact action/hit timeline across runs independently of wall-time fields. For T07 record a separate fixed 60 FPS native movie. Independent observer identifies actor approaching, active pose and first hit, then matches health/hit values to the same instance/tick and verifies no repeated damage. Video uses software input. A human-keyboard feel assessment remains distinct from the automated route.

## Evidence and rollback

Archive the frozen Windows candidate under the full product SHA. Track exact commands, candidate SHA/tree, hashes and sizes for `runner.log`, `run-checks.log`, `conventions.log`, `godot-import.log`, `windows-export.log`, `windows-smoke.log`, three native logs and traces, comparison JSON, `hit-replay.avi`, `hit-replay.jsonl` and `hit-replay.log`. Include executable fingerprint, case results and witness frames. Keep independent Stage A/B, scope, provenance and exact PR/main CI separate. Local rollback discards the opt-in hitbox and fixture; earlier player scenes and actions remain usable. After integration obey governed rollback and block dependent work until verified.
