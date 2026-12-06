# P2-F02 — Camera-relative player motor

- **Phase:** P2
- **Status:** PASS
- **Owner/builder:** ASH implementation agent under the repository owner's current readiness request
- **Reviewer:** Separate clean-context readiness reviewer; implementation review is a later independent stage
- **Dependencies:** P2-F01 PASS; accepted camera ADR-0024; prior P0 and P1 phase gates PASS
- **Referenced ADRs:** ADR-0024 camera basis; ADR-0025 input parity; ADR-0026 keyboard-first proof and controller validation at P7-F04; ADR-0015 operational CI quarantine
- **Planning base:** ecb1152c85ba886f21b5e4f33861fae5df1f0752
- **Gate evidence:** docs/evidence/P2-F02/gate.json
- **Created:** 2026-12-06
- **Last updated:** 2026-12-06

## 1. Outcome and purpose

One primitive production player can move on the ground in the direction shown by the accepted camera, using the existing keyboard or gamepad collector. Analog magnitude controls speed, walls constrain translation, walkable slopes support stable locomotion, and a caller can submit one bounded horizontal motion request without the motor deciding or executing an attack.

This is the next motor step in the P2 vertical thread. The interactive motor laboratory demonstrates movement and observability through the real production components. It does not claim a playable combat encounter or production camera completion.

Sources: [catalog](../FEATURE_CATALOG.md#p2-f02--player-motor), [production boundary](../evidence/P1-F05/production-boundary.md#4-production-ownership-and-proof), [ADR-0024](../decisions/ADR-0024-p1-f05-camera-and-synthesis.md), [ADR-0025](../decisions/ADR-0025-p2-f01-input-parity-and-delivery.md), [ADR-0026](../decisions/ADR-0026-p2-f02-keyboard-first-controller-proof.md), and [collector contract](P2-F01-timestamped-input-collector-and-buffer.md).

## 2. Definition of Ready

- [x] P2-F01, P0 and P1 are PASS at the planning base.
- [x] Both required main workflows passed for integrated PR #29 and accepted ADR-0026 publication; complete live issue enumeration found no open CI quarantine.
- [x] Outcome, catalog acceptance, scope, ownership, tests, manual procedure, performance, provenance and rollback are specified below.
- [x] Locked Godot 4.7.2 is available in the current Linux execution environment; baseline governance, 114 Python regressions, import and existing input/runtime tests pass.
- [x] Independent review verified the native Windows keyboard, capture and measured render route and the planned human tester assignment.
- [x] Independent readiness review has zero open BLOCKER or MAJOR.
- [x] Gate readiness, this spec and project status say READY before the first motor implementation edit.

ADR-0026 requires the actual native Windows human keyboard playtest before P2-F02 PASS. The full physical controller procedure is mandatory on the exact packaged candidate at P7-F04. P2-F02 retains injected analog, deadzone and device-lifecycle testing.

Routine feature-local spec, gate, evidence, status and project-owned manifest edits use the ordinary feature workflow. No new ADR is needed merely for these updates. Changes to a protected file or accepted camera, proof, state-ownership or dependency decision require the applicable separately accepted prior-base authority.

## 3. Catalog contract

Deliver camera-relative ground movement, acceleration/deceleration, facing rules, gravity/grounding, slope policy, attack-motion interface and local debug visualization.

Mandatory proof includes movement vectors, actual rendered frame-rate matrix, wall/corner cases, attack-motion handoff and injected gamepad analog/deadzone/disconnect/fallback tests; and the physical Windows keyboard playtest. Locomotion must be stable and contain no combat-action branching.

## 4. Scope Contract

### In-scope behavior

Read normalized two-dimensional intent from P2-F01 through explicit scene composition. Convert it using the planar camera basis; apply bounded ground velocity, gravity, collision-safe motion and facing once per physics tick. Expose a one-step ground-motion override supplied by a fixture until its later production caller exists. Handle invalid input, neutral intent, focus loss, reset and device fallback without stale movement.

Provide a primitive motor laboratory, automated fixture, measured render-rate replay and opt-in local diagnostics. The laboratory camera is a test-only orthographic view with 14 m vertical size, fixed 45-degree yaw, 52-degree downward pitch and nominal 26.1 m boom about the fixture anchor, matching ADR-0024. Production dynamic framing, smoothing and obstruction behavior belong to P2-F03.

### Exact paths

| Path | Classification | Sole purpose |
|---|---|---|
| docs/features/P2-F02-camera-relative-player-motor.md | Readiness and feature evidence | This scope, acceptance, work log and handoff |
| docs/evidence/P2-F02/gate.json | Readiness and feature evidence | Honest planned/READY/completion verdicts and mandatory case IDs |
| docs/evidence/P2-F02/readiness-review.md | Readiness evidence | Exact base, operational proof, independent verdict and unresolved prerequisites |
| docs/evidence/P2-F02/manual-validation-plan.md | Readiness and feature evidence | Reproducible Windows keyboard procedure and deferred controller reference |
| docs/evidence/P2-F02/readiness-validation.log | Readiness evidence | Actual local baseline/check output, with no motor test claims |
| docs/PROJECT_STATUS.json | Scope-limited metadata | P2-F02 lifecycle/evidence, matching P2 note and last_updated; completion-only next-feature handoff below |
| game/player/player_motor.gd | Implementation after READY | One CharacterBody3D motor owning physical state |
| game/player/player.gd | Implementation after READY | Small composition driver establishing collector/motor update order |
| game/player/player.tscn | Implementation after READY | Scene-owned input collector, motor and built-in primitive collider/mesh |
| tests/integration/p2_f02_motor_probe.gd | Implementation after READY | Awaited fixed-physics motor/component proof |
| tests/scenarios/p2_f02_motor_lab.gd | Implementation after READY | Interactive/rendered/manual fixture and bounded capture |
| tests/scenarios/p2_f02_motor_lab.tscn | Implementation after READY | Original primitive floor, wall, corner and slope fixtures with fixed test camera |
| tests/test_runner.gd | Conditional implementation | Add the awaited motor fixture while retaining existing smoke and input suites |
| docs/asset_manifest.csv | Conditional implementation | Append original project-owned rows for the six new scene/script paths; retain existing rows |
| docs/evidence/P2-F02/test-report.md | Completion evidence | Exact candidate, complete case results, raw artifact links and regressions |
| docs/evidence/P2-F02/playtest-report.md | Completion evidence | Actual native Windows keyboard observations |
| docs/evidence/P2-F02/review-report.md | Completion evidence | Independent scope, implementation and DoD review |
| docs/features/P2-F03-production-combat-camera.md | Conditional at P2-F02 completion only | BLOCKED next-feature planning stub referencing ADR-0024 and separate readiness; no camera implementation |

The completion-only P2-F03 handoff is limited to its BLOCKED status, matching spec path, blocker and next readiness action when P2-F02 genuinely passes. The status validator requires an execution-active or BLOCKED active feature, so do not leave a PASS feature as active or activate the next feature early. P2 remains IN_PROGRESS. This conditional handoff is not part of the current readiness delivery.

The readiness refresh contains the first six paths plus the ADR-0026-authorized catalog and roadmap updates and the bounded deferred-proof entry in the backlog. Capture/build/video artifacts remain outside tracked source and are linked from reports by durable locations and hashes. No broad directory grant is implied.

### Forbidden paths and non-goals

Do not change project.godot, bootstrap, exports, player_input.gd, prior feature evidence, spike code, accepted ADRs, protected contracts, governance scripts, hooks or CI. A discovered upstream defect is reported for an authorized correction, not silently repaired here.

Do not add production camera smoothing/framing/collision, targeting or lock-on, action runner/resources, combos, attacks, damage, animation-state authority, dodge, jump, aerial steering/actions, Issen, souls, style, enemies or combat-wide telemetry. No stair solver, moving-platform support, root motion, final art, external assets, plugins, autoloads or generic movement framework.

### Change budget and ownership

Budget one motor, one small composition script, one primitive player scene, one integration fixture and one laboratory script/scene. No persistent input queue in the motor. One collision-safe body update per accepted physics tick; at most four slide contacts. No unbounded scene searches or actor enumeration. Per-frame diagnostics use a bounded snapshot; per-tick captures are fixture-only and stream to a bounded artifact.

| Component | Owns | Boundary |
|---|---|---|
| Existing P2-F01 collector | Raw events, normalized direction, held/device state, edge retention/consumption and collector ticks | Unchanged; motor never polls raw Input or consumes buttons |
| Player composition | Explicit per-tick ordering and reference injection | Disable collector auto_advance in this scene and advance it exactly once, then snapshot intent and step motor |
| Player motor | Horizontal velocity, gravity, floor state, collision-safe movement, facing and current-step motion acceptance | No action names, action legality, target decisions, animation clocks or input-device policy |
| Laboratory fixture | Test geometry, fixed camera basis, scripted request caller, observer panel and captures | Test-only scaffolding; no production dependency on tests or spikes |

## 5. Design, state and data contracts

### Coordinate and clock contract

Use world Y as up and X/Z as ground plane. Collector direction is X right and Y screen-down. Planar camera RIGHT times input.x plus planar camera BACK times input.y gives the intended world direction. Project and orthonormalize the supplied camera axes before use; reject nonfinite or degenerate bases. The accepted production orientation is fixed yaw 45 degrees and downward pitch 52 degrees from ADR-0024. Pitch must not create vertical input velocity.

P2-F01 already normalizes keyboard diagonals and applies a 0.20 radial stick deadzone with magnitude rescaling. Preserve the resulting analog magnitude; do not normalize every nonzero intent or apply a second deadzone. Finite input above unit magnitude is clamped to one; nonfinite intent is rejected to zero with an observable reason.

Use one 60 Hz physics update with elapsed seconds, independent of rendering. The composition supplies a monotonic physics-tick ID and the motor rejects duplicate/out-of-order steps before changing state. Collector auto_advance is disabled only for the composed instance; standalone P2-F01 behavior and tests stay unchanged. A scene reset clears motion and input while preserving collector tick and edge sequence monotonicity.

### Initial tuning and envelope

These are original starting values for this feature, not values copied from another game or a P1 motion fixture. Any evidence-driven adjustment must remain inside the accepted outcome, update the spec before retest and receive reviewer acknowledgement.

| Quantity | Initial value or bound |
|---|---|
| Ground locomotion desired speed / absolute cap | 5.0 m/s times input magnitude / 5.0 m/s |
| Ground acceleration | 30.0 m/s squared toward desired velocity with nonzero intent |
| Braking at zero intent | 40.0 m/s squared toward zero |
| Facing turn rate | 720 degrees per second, shortest planar turn |
| Gravity / fall-speed bound | 24.0 m/s squared / 35.0 m/s downward |
| Primitive capsule | Radius 0.35 m, total height 1.8 m |
| Walkable slope limit | 45 degrees relative to world up |
| Ground snap distance | 0.15 m |
| Collision safe margin / slide limit | 0.001 m / 4 |
| Supported current-step motion request | Finite horizontal velocity with magnitude at most 8.0 m/s |
| Normal test physics rate | 60 Hz |

Ground locomotion acceleration uses elapsed seconds exactly once. Keyboard diagonal speed equals cardinal speed. On a flat floor, stopping ordinary locomotion from 5 m/s takes at most 8 physics steps (0.134 seconds including rounding) and travels at most 0.36 m after the last nonzero input. For nonzero intent, velocity converges toward the desired vector by at most 30/60 m/s per tick, including reductions from full to partial magnitude; the smaller analog target is a desired/steady-state speed rather than an instantaneous cap. For example, changing straight full input at 5 m/s to magnitude 0.25 produces 4.5 m/s on the next tick while converging to 1.25 m/s. Ground locomotion reversal remains bounded by acceleration and the absolute 5 m/s locomotion cap. Accepted motion overrides have their separate 8 m/s envelope; inherited airborne momentum follows the precedence below.

Grounded facing follows nonzero desired ground direction, with neutral input retaining the last facing. During a fall, retain departure facing until grounded again or explicitly reset. Rotate only around Y. An exactly opposite direction uses one deterministic turn direction (positive yaw); tests verify the same result on repeat. A valid motion request may supply explicit horizontal facing; otherwise it preserves facing rather than silently choosing a target.

### Grounding, slopes and collision

All ordinary and requested displacement uses the same CharacterBody3D collision-safe movement route once per tick. The player uses existing player_body layer bit 2 and world mask bit 1; the fixtures use existing world bit 1. No new layer names or project settings.

Walkable slopes support ascent/descent without diagonal boosting; stationary grounded input stops on slopes. Use world-up floor classification, slope stopping, constant intended ground speed and the bounded ground snap. Floors below the limit are walkable and slopes above it are not. The boundary classification uses the floor normal angle with 0.0001-radian numerical tolerance; physical tests include 44-degree and 46-degree fixtures as stable controls and a documented 45-degree contact case. A boundary discrepancy must be diagnosed and reviewed, not hidden by widening the walkable limit.

Gravity acts while airborne. Preserve the collision-resolved horizontal departure velocity while falling, including departure caused by a valid grounded motion request (bounded by 8 m/s); no jump, active air steering or new airborne motion request is introduced. Wall contacts may reduce that velocity through the same body solver. On the first landing contact, clear horizontal departure momentum after collision resolution and clear downward velocity according to the solver; the next grounded step begins ordinary acceleration from zero. Snapping cannot pull an airborne player across a gap beyond its stated distance. Steps/ledges above 0.15 m are obstacles, not an implicit stair feature. The supported reference geometry contains static floors/walls and no moving platforms.

Direct and glancing wall contact must stop or slide without crossing geometry. Opposing input must allow exit from a corner. World position, velocity and facing remain finite. Idle settled position drifts no more than 0.02 m over five seconds on flat and walkable-slope fixtures. A collision is not permission to teleport, ignore the capsule, enlarge magnetism or skip a physics step.

### Action-motion interface

The step API receives an optional fixed-shape request containing horizontal velocity and optional horizontal facing. It is an argument for that one step, not a stored action or queue. A valid request replaces locomotion translation for that tick; it is never added on top of ordinary locomotion. Gravity, floor rules and world collisions still apply.

A request is accepted only while grounded, must be finite, must have zero vertical component within 0.000001 m/s, and must not exceed 8.0 m/s. Reject invalid or airborne requests and record the reason. A rejected request falls back to normal locomotion only while grounded, including the override-exit reset when applicable. While airborne it preserves collision-resolved departure momentum under the precedence below. It cannot move the player with rejected values.

If an override ends while the motor remains grounded, the next step without an accepted request initializes horizontal velocity to zero, then applies that step's ordinary locomotion acceleration. An omitted or rejected request both end the prior override; invalid replacement values cannot retain its velocity. A zero-velocity request is still a valid translation override. If the accepted request instead departed a ledge, airborne momentum takes priority: preserve the collision-resolved departure velocity until a collision/landing or explicit safety reset changes it. A request omitted or rejected while airborne does not reinitialize velocity or enable air steering. The fixture proves grounded and ledge start/end, rejected replacement, wall clipping, landing and reset without implementing an attack, action ID, target or damage.

### Lifecycle and failure behavior

Focus loss clears collector state through its existing lifecycle and clears motor horizontal velocity before the next move; no stale movement returns on focus regain. Explicit reset sets a known safe fixture spawn/facing, zeroes velocity, clears pending diagnostic state and collector intent, and requires fresh input. Reset is an explicit lifecycle operation, not a gameplay teleport or restart feature.

Controller disconnect is handled by P2-F01. With no surviving source while grounded in ordinary locomotion, zero intent brakes within the documented 8-step bound. When grounded and an override has just ended, the override-exit rule initializes velocity to zero first. While airborne, disconnect clears controller intent/edges but does not erase physical departure momentum; the player continues its bounded ballistic motion until collision/landing, with no air steering or renewed request. Surviving keyboard/other-source intent remains observable during a fall and controls movement upon grounded resumption. Do not erase valid keyboard state or consume unrelated button edges. Reconnection requires fresh events.

Lifecycle precedence is explicit: reset or focus-loss safety clearing overrides physical momentum in either grounded or airborne state; world collision/landing resolves next; ordinary airborne momentum overrides request omission/rejection and device changes; grounded request exit precedes ordinary grounded intent. Focus loss clears horizontal velocity while gravity may still settle the body. These rules distinguish a cleared input source from existing physical inertia.

A fixture may omit stepping the motor briefly while the collector continues to test separation; no production hitstop implementation is introduced. There is no retained motion request to replay on resumption. Invalid elapsed time or repeated/out-of-order tick returns a rejected-step diagnostic and makes no physical update. Removing/recreating the composed player leaves no duplicate callbacks or connection leaks.

## 6. Edge and failure cases

Required boundaries include neutral/cardinal/diagonal/opposite and partial analog intent, changing supplied basis, degeneracy/nonfinite input, zero and maximum velocity, reversing, wall head-on/glancing/corner contact, slope-limit controls, ledge fall/landing, transient request end and invalid request, focus loss, reset while moving/falling/overridden, disconnect with and without a surviving device, fresh reconnect, repeated spawn/free and actual varying render cadence.

Out-of-envelope requests fail visibly. Unavailable target cadence or a missing keyboard playtest observer is missing proof and cannot be a PASS result.

## 7. Debug and observability

The opt-in laboratory display and log expose physics tick, collector tick, selected device, normalized input, planar desired direction, desired/actual velocity, body position, grounded flag and floor angle, facing, motion-request accepted/rejected reason, slide count and raw mapped button edge metadata. Draw direction/facing and collision-contact arrows using project-owned primitives.

Observe button edges without consuming them or executing combat. Captures contain exact candidate/build, engine, OS, renderer, physics settings, measured process-frame timestamps, seed, fixture configuration and input provenance (injected or physical). A fixture may record raw physical axes solely for QA; production motor input still comes from P2-F01. Debug controls are fixture-only and opt-in, not a production combat overlay.

## 8. Implementation plan after READY

1. Register the six original scene/script paths in the manifest and build the primitive composition and motor with explicit tick ownership.
2. Implement planar direction, analog speed, acceleration/braking and facing; add deterministic vector and progression assertions.
3. Add grounding/slope and wall/corner fixtures, gravity/fall/landing checks and the one-step request seam.
4. Integrate reset/focus/disconnect lifecycle through the existing collector; prove no button consumption and no duplicate stepping.
5. Register the awaited fixture with the existing runner and add the opt-in rendered/manual laboratory.
6. Freeze the product candidate, run all required automated and actual rendered cases, then obtain native Windows keyboard observations.
7. Complete independent full-diff review, fix/retest findings, synchronize gate/status/evidence and deliver only under the ordinary completion policy.

## 9. Candidate freeze and scope audit

Record full base, product candidate SHA/tree, all changed files and conditional-path reasons. Confirm no production reference to tests or spikes, no raw Input use in motor/driver, no new action branch, no protected-path change and no hidden camera implementation. After freeze, only verified fixes or evidence work may change the candidate; changed product invalidates affected evidence and review.

## 10. Mandatory test matrix

The tolerances below are acceptance ceilings selected before code: compare replay position within 0.01 m, velocity within 0.01 m/s and facing within 0.5 degree at identical physics ticks; logical decisions and case outcomes match exactly. Deterministic vector-only math uses 0.00001 absolute component tolerance. Collision assertions use actual fixture boundaries and the 0.001 m margin, allowing at most 0.002 m numerical penetration. Never increase tolerances to mask a failure.

| Case ID | Acceptance/DoD item | Layer | Setup/action | Expected | Evidence |
|---|---|---|---|---|---|
| P2-F02-T01 | Camera-relative vectors | B/C | Cardinal, diagonal, opposite and partial magnitude at accepted 45-degree yaw; alternate supplied basis control; pitched/invalid bases | Correct right/back signs, zero input Y translation, preserved analog magnitude, no diagonal boost, invalid basis safely rejected | Motor probe raw case assertions |
| P2-F02-T02 | Velocity and braking | B/C | Full/partial intent, full-to-0.25 reduction, accelerate, release, reverse and zero/invalid elapsed time at fixed 60 Hz | Desired-speed convergence and absolute cap; 5-to-4.5 first reduction step; stop within 8 steps and 0.36 m; no invalid-step movement | Per-tick velocity/position trace |
| P2-F02-T03 | Facing | C | Cardinal changes, exact opposite, neutral, explicit request facing | Bounded shortest planar turn, deterministic opposite turn, neutral retention, no pitch/roll | Probe orientation trace |
| P2-F02-T04 | Ground, gravity and slopes | C/D | Settle; 30/44/45/46-degree fixtures; ascend/descend/idle; ordinary and accepted-override ledge departure/landing | Documented slope classification and constant speed; no steep climb; stable idle; bounded inherited fall; horizontal landing reset | Fixture normals, position and grounded trace |
| P2-F02-T05 | World safety | C/D | Direct/glancing wall, diagonal inside corner, step above snap height; reverse out; highest accepted request speed | No wall traversal or excessive penetration; correct slide/stop; escape corner; no step teleport | Collision/contact trace |
| P2-F02-T06 | Motion handoff | C/D | Override zero/nonzero, simultaneous locomotion, grounded/airborne omission, rejected nonfinite/vertical/over-speed replacement after accepted override, wall clipping and landing | Replace once; grounded exit clears old velocity; airborne departure momentum persists to landing; invalid values never move the body | Requested versus actual displacement trace |
| P2-F02-T07 | Reset/focus/tick lifetime | C/D | Reset moving/falling/overridden player; focus loss/regain; duplicate/out-of-order tick; ten spawn/free cycles | No stale movement or duplicate update/callback, fresh input required, collector time/sequence remains monotonic | Lifecycle assertions and raw logs |
| P2-F02-T08 | Device removal/fallback | C/D | Inject pad disconnect while grounded and airborne, with and without keyboard hold; fresh reconnect | Cleared pad edges; grounded stop bound; airborne inertia follows precedence until landing; surviving intent preserved; reconnect requires fresh input | Collector/motor paired trace |
| P2-F02-T09 | Real component seam | C/D | Normal Godot callbacks feed unchanged collector and composed motor; partial stick and mapped button; briefly omit motor steps | Correct analog movement, one collector advance per tick, no raw motor polling, no button consumption, no stored request replay | Integration log and semantic source audit |
| P2-F02-T10 | Repeatability | D | Two clean processes replay identical seed 20261202 and 600-tick movement/request schedule | Same logical outcomes; sampled position, velocity and facing within frozen tolerances; no leaks or engine errors | Two independently captured trace files |
| P2-F02-T11 | Actual render-rate matrix | D/F | Render the same physics-tick schedule at measured 30, 60 and 120 FPS with physics 60 Hz | All three real cadence cells meet capture criteria; state samples match tolerances; changing a label or delta alone cannot pass | Render timestamps, physics timestamps and comparable traces |
| P2-F02-T12 | Keyboard readability/feel | E/F | Native Windows reference laboratory and the physical procedure below. For the exact ADR-0027 build, use the two named physical sessions and required automated corroboration | Verify the applicable physical proof, including corrected slope ascent and landing. Apply the exact-build exception only while the named candidate and executable hash match | Actual Windows playtest observations and linked telemetry or recording as required by the applicable ADR |
| P2-F02-T14 | Regression, provenance and delivery | A/F | Canonical checks, existing P0/P1/P2-F01 probes, native Windows export/launch and independent full scope review | All mandatory checks pass; manifest complete; no spike/test dependency or out-of-scope behavior; exact candidate review clean | Test/review reports, raw check logs and exact PR/main workflows |

## 11. Manual validation

Manual validation is required. Use the [Windows keyboard procedure](../evidence/P2-F02/manual-validation-plan.md). T12 must have a matching PASS row with substantive observations and concrete artifact/log links in the canonical playtest report. The original T13 identifier is reserved for deferred physical proof at P7-F04 under ADR-0026. An unavailable tester, failed keyboard subcase or inaccessible observation prevents P2-F02 PASS.

[ADR-0027](../decisions/ADR-0027-p2-f02-exact-build-keyboard-evidence.md) authorizes the two hash-verified physical keyboard sessions and owner observation, corroborated by T01–T11 and T14, to satisfy T12 on the exact corrected tree and packaged binary it identifies. The report retains the actual duration, absence of matched video and unobserved repetitions. A different product tree or build restores the normal ADR-0026 procedure.

T11 is an actual rendered machine-measured test, complementary to the physical-keyboard T12. Injected analog and controller lifecycle proof remains mandatory in T08/T09.

## 12. Performance and provenance

Capture a 30-second steady segment per render condition after a five-second warm-up at 1280x720, on the locked engine with Forward+ and Jolt, physics 60 Hz. The process-frame rate median must be within 10 percent of 30/60/120 and the run must remain materially in that band (at least 90 percent of one-second observed rate windows within 15 percent). Record frame-time median/p95/max and observed physics-step count; a nominal cap is not a measured result. For T11 use the final 600 physics ticks of a fixed replay after cadence warm-up, collecting the surrounding steady segment. A high-rate cell that cannot be produced remains unexecuted; use capable hardware without substituting a label.

Record motor/physics cost, contact count and retained diagnostic size. The motor performs one bounded body update, at most four slide contacts, no scene-wide scans and no unbounded growing history. The P6 reference-hardware performance budget is not prematurely claimed here.

Use only independently written project code and Godot built-in primitives. Add manifest rows for all six new scene/script paths before or with them, using unique IDs rechecked against current main. No external source, asset, generated art, new license or notices change is anticipated. Generated UID/cache/export artifacts do not enter this feature's tracked scope.

## 13. Rollback

Before delivery, retain evidence and discard or repair the isolated candidate without modifying the passed input collector. The fixture remains opt-in and the existing bootstrap main scene is unchanged. After integration, preserve original evidence and use the normal reviewed correction/recovery process; an integrated CI failure triggers ADR-0015 quarantine. No grant to rewrite accepted ADRs, weaken tests, silently reverse PASS or bypass protected-file authorization is created by this spec.

## 14. Definition of Done

Every universal DoD item in FEATURE_WORKFLOW remains mandatory. Additionally:

- All thirteen required cases pass on the exact product candidate, including T12 physical-keyboard proof.
- Movement preserves camera-relative direction, analog magnitude, bounded acceleration/facing, stable slopes, gravity and world collision.
- The motion request has no action branching, double movement, sticky lifetime or forbidden caller dependency.
- P2-F01 intent/edge semantics and all earlier required regressions remain intact.
- The real rendered 30/60/120 matrix is measured at physics 60 Hz and compared at identical simulation ticks.
- Source, scene and manifest inventory matches the approved path ceiling; no prohibited future-phase work exists.
- Independent full-diff implementation review has zero open BLOCKER/MAJOR; fixes are retested and verified.
- Test, manual, review/scope/DoD reports and status resolve to the same candidate under canonical forward-evidence grammar.
- Required PR CI and integrated main CI succeed; actual issue enumeration remains clear under ADR-0015.
- Only after completion may the bounded P2-F03 BLOCKED planning handoff be created.

No completion checkbox is asserted by this readiness package.

## 15. Evidence destinations

Gate: docs/evidence/P2-F02/gate.json.
Readiness: docs/evidence/P2-F02/readiness-review.md.
Manual procedure: docs/evidence/P2-F02/manual-validation-plan.md.
Local readiness check output: docs/evidence/P2-F02/readiness-validation.log.
Product tests: docs/evidence/P2-F02/test-report.md.
Physical-keyboard observations: docs/evidence/P2-F02/playtest-report.md.
Independent scope/review/DoD: docs/evidence/P2-F02/review-report.md.
The completed motor candidate is `52679df774b0b7d7ea2950d70df30d6a7833a464`; the delivery requires the pending PR and integrated-main CI receipts.

## 16. Work log and handoff

2026-12-06: Recovered exact integrated PR #29 main bc007a18ecd921b9e80564b3b01a4c17914e0543, tree 4a5741705575a26cfefdd80bcc8fb226bd7643d0. Both required main push workflows passed on attempt 1. Open and relevant closed quarantine enumeration is recorded in readiness evidence. The owner requested readiness with no motor code before READY and unchanged physical Windows proof before PASS.

The builder completed the planning packet from the existing BLOCKED stub. Source-level cross-check confirmed routine feature metadata is not a protected-path change; no new ADR is proposed. Independent Stage A on 33721980cb24f9270b18730ef4f6da954c20c2bb found an operational route blocker (RA01), a grounded/airborne precedence conflict (RA02 MAJOR), and analog target/cap wording (RA03 MINOR). This revision clarifies request exit/rejection, ledge departure, disconnect inertia, focus/reset priority and landing; it adds their combined T04/T06/T08 expectations and the T02 full-to-partial example. Independent fix verification on 74c641c74299180fe25fa5b0343de7e62e7b8637 closed RA02/RA03 with scope audit PASS and no further specification defect. Readiness remains BLOCKED solely by RA01 until the available Windows/physical-controller QA route is confirmed and reviewed. Product tests remain PLANNED and no gameplay implementation has started.

Publication identity: the authorized GitHub connection created 74d0320690226a29cbaf9254e15be937309d556e with exactly the reviewed tree and planning parent; only Git author/committer metadata differs from local 74c641c74299180fe25fa5b0343de7e62e7b8637. The independent reviewer explicitly verified that identity and retained the same BLOCKED disposition. The full wrapper also passed on the exact remote candidate. Original logs keep their actual tested identities.

ADR-0026 subsequently published alone on main at ecb1152c85ba886f21b5e4f33861fae5df1f0752 and passed both required workflows. The refreshed keyboard-first proof, Windows preflight and planned tester assignment are recorded in the readiness evidence for independent review.
