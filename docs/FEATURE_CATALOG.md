# Feature Catalog — ASH REQUIEM Combat Lab v1

**Status:** protected scope catalog

Every implementation unit has a stable feature ID. Feature IDs are never reused. Each entry is the feature's whole spec; no separate packet is required.

## Catalog rules

- Dependencies must be `PASS` before implementation starts.
- `Deliverables` define the allowed output boundary, not a suggestion to add more.
- `Mandatory proof` must appear in evidence tied to the verified commit.
- Acceptance criteria may be made stricter through a feature spec. They may not be weakened without an ADR.
- A feature that changes player feel, timing, camera, targeting, or readability requires a manual playtest report in addition to automated checks.
- A future-phase feature must not be implemented early merely because its data type or hook is convenient to add.

# P0 — Foundation and governance

## P0-F01 — Governance and goal lock

**Depends on:** none

**Deliverables:** charter, gameplay contract, roadmap, feature catalog, execution/test/review protocols, AI instruction files, machine-readable status, templates, validator, hooks, CI governance check.

**Mandatory proof:** validator passes from a clean clone; protected-file and invalid-PASS negative tests fail as intended; clean-context documentation review has no blocking findings.

**PASS when:** an unfamiliar agent can identify the exact active feature, legal next state, required evidence, and prohibited scope without conversational history.

## P0-F02 — Clean Godot bootstrap

**Depends on:** `P0-F01`

**Deliverables:** new Godot 4.7.2 project, Forward+ configuration, Jolt physics, 60 Hz baseline, primitive bootstrap scene, Windows development export preset, `.gitignore`, no copied demo project tree.

**Mandatory proof:** editor import smoke; headless startup; clean Windows development export launch; engine version captured.

**PASS when:** the project opens without error, launches a primitive scene, and contains no undeclared third-party content.

## P0-F03 — Input, collision, debug, and reference conventions

**Depends on:** `P0-F02`

**Deliverables:** stable device-neutral action names with keyboard bindings for the P0 baseline; deadzone policy for later analog bindings; collision-layer table; debug-build flags; reference resolution; reference test-machine record; deterministic seed convention.

**Mandatory proof:** automated input-map presence/binding test for the keyboard baseline; collision-layer validation; keyboard operational smoke; documentation review. ADR-0006 deferred controller proof from P0. P2-F01 passed functional keyboard/gamepad parity under ADR-0025. ADR-0026 places physical Windows standard-gamepad proof at P7-F04.

**PASS when:** later features can refer to named actions and layers without redefining them, while gamepad support can be added to the same actions without renaming gameplay intent.

## P0-F04 — Test harness

**Depends on:** `P0-F02`, `P0-F03`

**Deliverables:** headless test runner, assertion/report format, deterministic test scene support, exit codes, unit/integration directory conventions, one passing and one intentionally failing fixture used to verify the harness.

**Mandatory proof:** CI observes pass and fail correctly; local command produces machine-readable summary; failing fixture is not committed enabled.

**PASS when:** a test failure reliably blocks checks.

## P0-F05 — Provenance enforcement

**Depends on:** `P0-F01`

**Deliverables:** third-party policy, notices, provenance log, asset manifest, validator rules for external assets and imported source.

**Mandatory proof:** a fixture with missing license metadata is rejected; allowed project-owned primitive assets pass.

**PASS when:** unknown-license material cannot pass local governance or CI checks.

## P0-F06 — CI and Windows export smoke

**Depends on:** `P0-F02`, `P0-F04`, `P0-F05`

**Deliverables:** CI jobs for governance, headless import/tests, and Windows development export smoke; artifact retention policy; documented local equivalents.

**Mandatory proof:** all jobs pass on the verified commit; a controlled failing test blocks CI.

**PASS when:** the main branch receives the same minimum checks expected locally.

# P1 — Risk spikes and binding decisions

## P1-F01 — Camera projection and framing spike

**Depends on:** `P0-F06`

**Deliverables:** disposable arena supporting runtime comparison of orthographic and low-FOV perspective cameras, fixed/limited yaw, static/dynamic framing, launcher-height placeholder, and occlusion cases.

**Mandatory proof:** identical scenarios recorded under both projections; readability rubric; camera jitter test; target/player frame-bound metrics.

**PASS when:** evidence supports a camera ADR covering projection, pitch, yaw policy, distance/FOV, framing, collision, and rejected alternative.

## P1-F02 — Targeting-intent spike

**Depends on:** `P1-F01`

**Deliverables:** manual directional aim, scored soft target, target persistence, and hard-lock comparison using fixed enemy layouts and keyboard/gamepad input.

**Mandatory proof:** expected-target scenarios; stability under three close enemies; switch latency; wall/line-of-sight cases; player-intent playtest.

**PASS when:** a targeting ADR defines scoring factors, persistence, hard-lock policy, off-screen rules, and maximum correction behavior.

## P1-F03 — One-hit-feel and hit-query spike

**Depends on:** `P0-F04`

**Deliverables:** one disposable attack with startup/active/recovery, attack displacement, swept shape query, attack-instance ID, hit registry, target reaction, prototype hitstop, camera impulse, and toggleable presentation.

**Mandatory proof:** 100 repeated hits without duplicate damage; high-speed crossing case; whiff versus hit distinction; render-rate matrix; logic works with presentation disabled.

**PASS when:** an ADR chooses authoritative action timing, query method, duplicate-hit prevention, and production feedback-clock direction.

## P1-F04 — Issen input and timing spike

**Depends on:** `P1-F03`

**Deliverables:** one enemy overhead attack; neutral attack True Issen; Perfect Guard then attack Deflect Issen; timing candidates; ordinary combo-mash simulation; input during prototype hitstop.

**Mandatory proof:** success/failure boundary tests; 80/120/160 ms or evidence-justified timing comparison; no prohibited accidental Issen during attack mash; render-rate independence.

**PASS when:** an ADR defines allowed source states, input sequence, eligibility, timing basis, feedback, and initial tuning range.

## P1-F05 — Spike synthesis and production boundary

**Depends on:** `P1-F01`, `P1-F02`, `P1-F03`, `P1-F04`

**Deliverables:** accepted ADR set; list of disposable files; list of reusable concepts; production requirements; unresolved risks assigned to later features.

**Mandatory proof:** clean-context cross-review checks ADR consistency with charter/gameplay contract; no production code depends on spike code.

**PASS when:** P2 can be implemented without reopening foundational choices through guesswork.

# P2 — Production combat core

## P2-F01 — Timestamped input collector and buffer

**Depends on:** `P1-F05`

**Deliverables:** input events represented with action, press/release, timestamp, device, optional direction, consumption state, and bounded expiry; keyboard/gamepad parity.

**Mandatory proof:** early/late input boundaries; expiration; ordering; held versus pressed; hitstop collection behavior; deterministic tests.

**PASS when:** action logic can query and consume intent without reading raw input directly.

## P2-F02 — Player motor

**Depends on:** `P2-F01`, camera ADR

**Deliverables:** camera-relative ground movement, acceleration/deceleration, facing rules, gravity/grounding, slope policy, attack-motion interface, and debug visualization.

**Mandatory proof:** movement-vector tests; frame-rate matrix; wall/corner cases; attack-motion handoff; injected analog deadzone, disconnect and fallback; native Windows physical-keyboard playtest (ADR-0026).

**PASS when:** locomotion is stable and contains no combat-action branching.

## P2-F03 — Production combat camera

**Depends on:** `P2-F02`, camera ADR

**Deliverables:** accepted projection/framing implementation, smoothing, bounds, occlusion/collision behavior, target/air-height framing hooks, debug overlays.

**Mandatory proof:** spike scenarios reproduced; no jitter in reference layouts; boundary/occlusion tests; manual comfort/readability report.

**PASS when:** camera behavior matches the ADR and does not depend on future combat features.

## P2-F04 — Production target selector

**Depends on:** `P2-F02`, `P2-F03`, targeting ADR

**Deliverables:** candidate collection, scored selection, persistence/hysteresis, target invalidation, optional hard lock, debug score display, target-change events.

**Mandatory proof:** fixed-layout expected-target tests; tie cases; occlusion; removed/dead target; rapid direction changes; three-enemy stability playtest.

**PASS when:** target selection is deterministic for deterministic inputs and exposes why a target won.

## P2-F05 — CombatAction resource and validator

**Depends on:** `P1-F05`

**Deliverables:** data resource for identity, animation reference, startup/active/recovery, hit windows, queue/cancel/turn windows, movement curve, targeting parameters, payload, tags, air/ground constraints, and multi-hit declaration.

**Mandatory proof:** valid resource passes; missing animation, reversed windows, zero invalid active range, illegal follow-up, and undeclared multi-hit fail validation.

**PASS when:** action behavior can be authored without embedding move-specific conditionals in the player controller.

## P2-F06 — Action runner and authored transitions

**Depends on:** `P2-F01`, `P2-F05`

**Deliverables:** neutral/startup/active/recovery flow, queued follow-up resolution, explicit cancel graph, interruption, state exit cleanup, rejected-input diagnostics.

**Mandatory proof:** legal/illegal transition tests; interruption at each phase; no stuck state after forced cancellation; buffer-consumption tests.

**PASS when:** action state is authoritative and independent of animation completion signals.

## P2-F07 — Animation driver and normalized windows

**Depends on:** `P2-F05`, `P2-F06`

**Deliverables:** locomotion/action animation interface, normalized action time, authored event-window evaluation, animation-speed changes, placeholder animation binding, model-independent contract.

**Mandatory proof:** speed scaling preserves normalized windows; missing clip fails clearly; action state survives visual animation replacement; event boundary tests.

**PASS when:** animation presents action state without owning combat state.

## P2-F08 — Hit system

**Depends on:** `P2-F05`, `P2-F06`

**Deliverables:** hitbox/hurtbox components, swept query, attack-instance IDs, per-instance hit registry, hit payload, filtering, team rules, optional multi-hit reset policy, debug shapes.

**Mandatory proof:** duplicate-hit suite; high-speed crossing; multiple targets; disabled/dead hurtbox; same target re-hit by new instance; declared multi-hit behavior.

**PASS when:** damage application is deterministic and query behavior is inspectable.

## P2-F09 — Local hitstop and combat clocks

**Depends on:** `P2-F06`, `P2-F07`, `P2-F08`

**Deliverables:** local freeze/pause behavior for attacker and target, unaffected input collector, defined camera/UI behavior, nested-request policy, debug display.

**Mandatory proof:** input collected during hitstop; action windows resume correctly; overlapping requests resolve deterministically; UI/camera do not inherit unintended freeze.

**PASS when:** production hitstop uses no global time-scale dependency.

## P2-F10 — Combat debug overlay and telemetry

**Depends on:** `P2-F01` through `P2-F09` as applicable

**Deliverables:** opt-in overlay for player state, action ID/time, queue, cancel/active windows, target and score, attack-instance ID, hit registry, incoming precision windows, deterministic seed, performance counters.

**Mandatory proof:** overlay values match assertions in a known scenario; release export excludes or disables debug controls appropriately.

**PASS when:** a reviewer can diagnose most combat-state failures without adding temporary prints.

## P2-F11 — Production-core automated tests

**Depends on:** `P2-F01` through `P2-F10`

**Deliverables:** unit/integration suites for input, movement contracts, target scoring, action transitions, resource validation, hit registry, hitstop, and smoke scene.

**Mandatory proof:** suite runs headlessly and in CI; controlled regression fails; flaky-run check succeeds across repeated runs.

**PASS when:** P2 gate scenarios are automated wherever technically reasonable.

# P3 — Ground combat slice

## P3-F01 — Light ground chain

**Depends on:** `P2-F11`

**Deliverables:** compact authored light chain, queue windows, target correction, reactions, placeholder animations, style-event hooks without score implementation.

**Mandatory proof:** normal, early, late, mashed, interrupted, and target-death sequences; manual responsiveness report.

**PASS when:** the chain is reliable, readable, and each step has a reason to exist.

**Gauntlets (generated by `weapon_content_authoring.gd`, proof `gauntlet_chain_smoke`):** Light (J by default) x4 = left punch, right punch, high kick, spin-kick finisher. Chain skills, with Heavy (K by default): Light Light + Heavy = rising combo uppercut (launcher), Light Light Light + Heavy = axe kick (posture breaker), light 1 or finisher + Heavy = charge; dash attack + Light = high kick. The body poses the high kick, spin kick, axe kick and uppercut itself (`skeletal_animator.gd` `CHAIN_POSES`), alongside the greave rig.

## P3-F02 — Heavy or delayed branch

**Depends on:** `P3-F01`

**Deliverables:** one deliberate branch with different commitment, force, or crowd-control purpose; authored input distinction and transitions.

**Mandatory proof:** branch timing boundaries; damage/reaction distinction; interruption/cancel tests; playtest confirms input is intentional.

**PASS when:** branch choice is meaningfully different from continuing light attacks.

## P3-F03 — Dash attack

**Depends on:** `P2-F02`, `P2-F04`, `P3-F01`

**Deliverables:** approach attack, bounded target magnetism, obstacle-safe displacement, whiff behavior, follow-up rule.

**Mandatory proof:** near/far angle cases; no wall penetration; target invalidation; whiff recovery; multi-enemy selection.

**PASS when:** it closes reasonable distance without feeling like uncontrolled teleportation.

## P3-F04 — Dodge

**Depends on:** `P2-F02`, `P2-F06`

**Deliverables:** direction selection, duration, invulnerability/collision window, recovery, allowed cancel sources, debug window.

**Mandatory proof:** exact boundary hits; repeated dodge cost/cooldown rule; wall/corner behavior; attack-cancel restrictions; render-rate independence.

**PASS when:** dodge is responsive but cannot erase all attack commitment.

## P3-F05 — Guard and Perfect Guard foundation

**Depends on:** `P2-F06`, `P2-F09`, `P3-F04`

**Deliverables:** guard state, incoming-hit response, cost/recovery, Perfect Guard window and success state; no Issen follow-up yet.

**Mandatory proof:** guardable/unblockable fixtures; perfect-window boundaries; held-guard behavior; attack-state restrictions; feedback clarity playtest.

**PASS when:** guard and Perfect Guard are mechanically distinct and reliable.

## P3-F06 — Basic melee grunt and attack coordination

**Depends on:** `P3-F01`, `P3-F04`, `P3-F05`

**Deliverables:** one grunt role, navigation/movement, one or more readable attacks, recovery, damage reaction, launch placeholder eligibility, bounded attack-token or equivalent coordination.

**Mandatory proof:** deterministic attack-state tests; telegraph review; off-screen rule; multiple-grunt coordination; no deadlock.

**PASS when:** the grunt creates readable pressure without uncontrolled dogpiling.

## P3-F07 — Three-versus-one reliability

**Depends on:** `P3-F03`, `P3-F06`

**Deliverables:** fixed encounter layouts, collision/separation tuning, target persistence tuning, off-screen handling, regression scenarios.

**Mandatory proof:** five-minute soak; target-layout matrix; no trapped player from collision artifacts; no camera/target oscillation beyond accepted thresholds.

**PASS when:** three-grunt combat remains controllable and debuggable.

## P3-F08 — Ground-combat tuning gate

**Depends on:** `P3-F01` through `P3-F07`

**Deliverables:** frozen tuning snapshot, playtest script, results, defect list, fixes, phase-gate report.

**Mandatory proof:** at least the defined owner/internal playtest scenarios; all regressions; clean-context review.

**PASS when:** the ground game is enjoyable enough to justify adding aerial complexity and has no unresolved blocking defect.

# P4 — Aerial combat slice

## P4-F01 — Launcher

**Depends on:** `P3-F08`

**Deliverables:** launcher action, target eligibility, launch velocity/state, player follow behavior if accepted, camera hook.

**Mandatory proof:** eligible/ineligible targets; ceiling/obstacle case; target death; repeated launch limits; framing report.

**PASS when:** launch starts a predictable aerial opportunity without camera loss.

## P4-F02 — Aerial continuation

**Depends on:** `P4-F01`

**Deliverables:** compact air chain, air targeting, gravity/action policy, target juggle reactions, air-action limits.

**Mandatory proof:** input boundaries; target drift; whiff/fall behavior; enemy death; camera stability.

**PASS when:** the player can deliberately continue a launch instead of relying on accidental overlap.

## P4-F03 — Air finisher, slam, and landing

**Depends on:** `P4-F02`

**Deliverables:** finisher or displacement option, ground slam, target impact response, landing recovery and cleanup.

**Mandatory proof:** ground-height variation; interrupted slam; target missing/dead; landing state reset; impact query accuracy.

**PASS when:** the full aerial route terminates cleanly and returns to valid ground state.

## P4-F04 — Juggle limits and anti-infinite rules

**Depends on:** `P4-F02`, `P4-F03`

**Deliverables:** juggle budget/decay, repeated-launch rule, gravity/reaction scaling or accepted alternative, elite restrictions.

**Mandatory proof:** exploit scripts; repeated route; multiple enemies; deterministic recovery.

**PASS when:** no known infinite loop survives and limits remain understandable.

## P4-F05 — Aerial readability

**Depends on:** `P4-F01` through `P4-F04`

**Deliverables:** ground shadow, target marker/height cue, camera framing, off-screen correction, optional debug trajectories.

**Mandatory proof:** readability rubric at minimum/maximum allowed height; occlusion cases; effects-off comparison.

**PASS when:** player and target height/ground location remain readable in accepted camera conditions.

## P4-F06 — Aerial reliability gate

**Depends on:** `P4-F01` through `P4-F05`

**Deliverables:** canonical route regression, 20-run reliability evidence, ground-regression report, phase review.

**Mandatory proof:** 20 consecutive ground → launcher → air continuation → slam successes in the fixed scenario; render-rate matrix.

**PASS when:** aerial combat adds expression without destabilizing ground combat, camera, or targeting.

# P5 — Precision defense, posture, and souls

## P5-F01 — Enemy precision-window data

**Depends on:** `P4-F06`, Issen ADR

**Deliverables:** attack definition fields for telegraph, active hit, Perfect Guard window, True Issen window, eligibility, chain eligibility, and debug visualization.

**Mandatory proof:** data validation; boundary tests; ineligible attack fixtures; timing remains simulation-time based.

**PASS when:** precision windows are authored data, visible, and independently testable.

## P5-F02 — True Issen

**Depends on:** `P5-F01`

**Deliverables:** allowed source states, incoming-threat match, attack input resolution, movement/targeting, basic-enemy outcome, reward events, failure behavior.

**Mandatory proof:** timing boundaries; prohibited active-attack state; attack-mash simulation; wrong target/direction; multiple incoming attacks; render-rate matrix.

**PASS when:** True Issen is intentional, difficult, decisive, and not an auto-counter.

## P5-F03 — Deflect Issen

**Depends on:** `P3-F05`, `P5-F01`

**Deliverables:** Perfect Guard success handoff, bounded follow-up input, Deflect Issen action, distinct reward and feedback.

**Mandatory proof:** early/late follow-up; guard held/released; target invalidation; comparison with True Issen.

**PASS when:** Deflect Issen is easier/safer but remains a deliberate two-step action.

## P5-F04 — Chain Issen

**Depends on:** `P5-F02`, `P5-F03`, `P2-F04`

**Deliverables:** chain-open state, eligible-target query, timing/input rule, ordering, movement safety, termination, camera response.

**Mandatory proof:** zero/one/many targets; wall and bounds; off-screen target rules; dead/ineligible target; timing fail; no repeated target unless explicitly allowed.

**PASS when:** chain behavior is predictable, legal, and cannot traverse invalid space.

## P5-F05 — Elite posture and Issen interaction

**Depends on:** `P5-F02`, `P5-F03`, `P5-F04`

**Deliverables:** elite placeholder/variant, posture meter/state, normal-hit contribution, Issen posture effect, break punish, recovery rule.

**Mandatory proof:** Issen does not instantly delete default elite; normal offense remains required; posture reset and repeated-break tests.

**PASS when:** precision defense creates a high-value opening without invalidating the broader moveset.

## P5-F06 — Souls and manual absorption

**Depends on:** `P5-F02`, `P5-F05`

**Deliverables:** soul spawn/value, manual hold/action, interruption, exposure or movement constraint, minimal temporary resource use, cleanup.

**Mandatory proof:** unsafe absorption can be punished; interrupted absorption preserves/loses value according to rule; no passive vacuum; scene reset cleanup.

**PASS when:** absorption creates a real combat decision without requiring a progression system.

## P5-F07 — Precision balance gate

**Depends on:** `P5-F01` through `P5-F06`

**Deliverables:** accidental-trigger suite, offensive-versus-defensive effectiveness comparison, passive-waiting test, tuning evidence, phase review.

**Mandatory proof:** mash and neutral tests; elite encounter; style hooks inspectable; manual playtest of multiple strategies.

**PASS when:** offense, positioning, dodge/guard, and Issen all remain meaningful choices.

# P6 — Style, feedback, second enemy, and performance

## P6-F01 — Style event and score model

**Depends on:** `P5-F07`

**Deliverables:** deterministic combat events, score/rank state, move novelty, precision bonus, pressure/variety concepts, debug breakdown.

**Mandatory proof:** event-to-score unit tests; deterministic replay of event sequence; rank boundary tests.

**PASS when:** score can explain itself and rewards the gameplay contract.

## P6-F02 — Style decay and anti-exploit rules

**Depends on:** `P6-F01`

**Deliverables:** repetition penalty, inactivity decay, damage penalty, farming protection, Issen balance, reset rules.

**Mandatory proof:** repeated-move script cannot sustain top rank; passive Issen waiting underperforms active mastery; damage/inactivity boundaries.

**PASS when:** highest rank requires varied competent play.

## P6-F03 — Combat presentation pass

**Depends on:** `P6-F01`, stable mechanics from P5

**Deliverables:** impact VFX, sword trail, sound hooks/assets, camera impulses, rumble, critical/Issen feedback, effect intensity settings where justified.

**Mandatory proof:** mechanics pass with effects off; telegraph readability with effects on; licensing manifest; performance comparison.

**PASS when:** feedback improves force and clarity without hiding state or causing material frame-time failure.

## P6-F04 — Second normal enemy archetype

**Depends on:** `P5-F07`

**Deliverables:** a role contrasting the melee grunt, readable attacks, coordination integration, launch/Issen rules, tests.

**Mandatory proof:** role-comparison review; mixed-group encounter; off-screen behavior; no duplicated grunt behavior disguised by visuals.

**PASS when:** the enemy creates a new spatial or timing decision.

## P6-F05 — Readability, performance, and slice options

**Depends on:** `P6-F03`, `P6-F04`

**Deliverables:** reference performance capture, frame-time budget, effect limits, camera-shake/rumble controls, telegraph contrast checks, debug-off build behavior.

**Mandatory proof:** accepted reference-hardware benchmark; worst-case mixed encounter; settings persistence; presentation on/off comparison.

**PASS when:** the slice meets its documented performance gate and remains readable under its busiest supported encounter.

## P6-F06 — Full-combat tuning gate

**Depends on:** `P6-F01` through `P6-F05`

**Deliverables:** frozen tuning set, complete combat playtest script, defect fixes, regression and performance report, phase review.

**Mandatory proof:** ground, air, precision, souls, style, mixed-enemy, performance, and reset scenarios.

**PASS when:** all combat pillars coexist without one invalidating the others.

# P7 — Combat Lab vertical slice

## P7-F01 — Arena and wave director

**Depends on:** `P6-F06`

**Deliverables:** one bounded arena, spawn points, wave state machine, deterministic test mode, reset cleanup, no final-world scope.

**Mandatory proof:** wave transitions; empty/dead spawn cases; restart; deterministic seed; no stale entities.

**PASS when:** the arena reliably hosts the accepted encounter without becoming a level-production project.

## P7-F02 — Three-wave encounter composition

**Depends on:** `P7-F01`

**Deliverables:** learning wave, spatial-pressure mixed wave, elite precision wave; spawn/timing tuning; completion rule.

**Mandatory proof:** encounter purpose review; complete run playtests; no impossible overlap; duration evidence.

**PASS when:** the sequence teaches and tests all core systems in approximately 5–10 minutes.

## P7-F03 — Results and restart loop

**Depends on:** `P7-F02`, `P6-F01`

**Deliverables:** highest style, max combo, True/Deflect/Chain Issen, damage taken, clear time, restart, state reset.

**Mandatory proof:** metric accuracy tests; zero-action edge case; repeated restart soak; stale-state checks.

**PASS when:** results are correct and a new run starts immediately with clean state.

## P7-F04 — Windows build and packaging

**Depends on:** `P7-F03`, `P0-F06`

**Deliverables:** development/release presets as approved, settings defaults, input prompts, version metadata, distributable folder/archive, notices.

**Mandatory proof:** clean-machine launch and keyboard smoke; actual Windows standard-gamepad proof on the exact packaged candidate under ADR-0026, including connection/identity, neutral drift and deadzone, partial/full cardinal and diagonal movement, mapped press/release, disconnect cleanup and keyboard fallback, reconnect and reset; human observations and logs/video; settings persistence; notices present; no debug-only dependency.

**PASS when:** the accepted package can be tested without the editor.

## P7-F05 — Final QA and verification

**Depends on:** `P7-F04`

**Deliverables:** full regression, soak, performance, crash/log review, provenance scan, known-issues list, release-candidate report.

**Mandatory proof:** all phase gates rerun as required; repeated full runs; clean-machine result; zero unresolved blocker/major finding.

**PASS when:** a specific release-candidate commit/build is suitable for owner acceptance.

## P7-F06 — Owner acceptance and next-milestone decision

**Depends on:** `P7-F05`

**Deliverables:** owner acceptance report, accepted/rejected criteria, known limitations, archived evidence index, next-milestone ADR or explicit stop.

**Mandatory proof:** owner decision is recorded; status manifest matches the accepted commit.

**PASS when:** the owner explicitly accepts `AR-CLV1`. Only then may a scope-unlock ADR authorize post-v1 work.
