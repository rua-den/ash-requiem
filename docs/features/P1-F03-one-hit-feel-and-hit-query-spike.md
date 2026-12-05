# P1-F03 — One-hit-feel and hit-query spike

- **Phase:** P1
- **Status:** PASS
- **Owner/builder:** OpenAI GPT-5.6 Sol
- **Reviewer:** SELF-REVIEW / Advisor cold readiness review
- **Dependencies:** P0-F04 PASS
- **Selected after:** P1-F01 PASS; P1-F02 remains PLANNED and is still required by P1-F05
- **Referenced ADRs:** [ADR-0018](../decisions/ADR-0018-p1-f03-hit-and-feedback.md) records the gameplay decision. [ADR-0019](../decisions/ADR-0019-p1-f03-t10-scripted-input-review.md) governs the one-time T10 proof. [ADR-0020](../decisions/ADR-0020-pr16-closure-handoff.md) governs the closure handoff for PR #16.
- **Gate evidence:** `docs/evidence/P1-F03/gate.json`
- **Created:** 2026-12-02 ICT
- **Last updated:** 2026-12-02 ICT
- **Planning baseline:** `b57710cfbcdde09d923b2b16a22d7a9cc9b431d3`

## 1. Outcome and purpose

Build one disposable, project-owned melee-hit lab that makes attack timing, swept-hit detection, duplicate-hit prevention and feedback-clock behavior observable before any production combat action system exists.

The spike must demonstrate one primitive melee attack with:

- explicit simulation-time startup, active and recovery phases;
- deterministic authored attack displacement;
- a swept 3D shape query over the active path;
- a unique attack-instance ID per execution;
- receiver-level per-instance hit registry;
- hit versus whiff distinction;
- target reaction;
- prototype local hitstop;
- bounded additive camera impulse;
- toggleable presentation where core hit legality/damage remains unchanged.

P1-F03 is evidence, not production combat. No `game/**` code may depend on the spike.

PASS requires all catalog proof plus an **owner-accepted decision ADR** choosing the production direction for authoritative action timing, hit-query method, duplicate-hit identity and feedback-clock/hitstop behavior. The ADR is evidence output; it does not authorize P2 implementation by itself.

## 2. Definition of Ready

- [x] Catalog dependency P0-F04 is PASS.
- [x] P0 phase remains PASS.
- [x] Selecting P1-F03 before P1-F02 is dependency-safe; P1-F02 is not deferred or removed.
- [x] Disposable-only scope/path boundary is locked.
- [x] Experimental timing/displacement/query geometry are frozen as test inputs, not production tuning.
- [x] Existing P0-F03 collision layer names/bits are reused without project-setting edits.
- [x] Attack-instance and receiver-level hit-registry identity are explicit.
- [x] Local hitstop and presentation clock ownership are explicit; global time scale is forbidden.
- [x] Stable automated IDs cover 100-hit, high-speed, whiff/hit, multi-hurtbox, presentation-off and render-rate requirements.
- [x] Manual hit-feel procedure and stop/fail criteria are defined.
- [x] Performance/provenance/rollback/DoD are defined.
- [x] Completion ADR requirement is explicit.
- [x] Readiness SELF-REVIEW has zero open BLOCKER/MAJOR.
- [x] Spec, gate and project status all say READY.

## 3. Catalog contract

Source: P1-F03 in `docs/FEATURE_CATALOG.md`.

Deliverables, unchanged:

- one disposable attack with startup/active/recovery;
- attack displacement;
- swept shape query;
- attack-instance ID;
- hit registry;
- target reaction;
- prototype hitstop;
- camera impulse;
- toggleable presentation.

Mandatory proof, unchanged:

- 100 repeated hits without duplicate damage;
- high-speed crossing case;
- whiff versus hit distinction;
- render-rate matrix;
- logic works with presentation disabled.

PASS, unchanged:

> an ADR chooses authoritative action timing, query method, duplicate-hit prevention, and production feedback-clock direction.

## 4. Scope Contract

### In-scope behavior

The spike owns only a disposable attacker, one or more primitive dummy receivers, attack-phase clock, query geometry, hit registry and local presentation.

It may:

- consume the already-defined `attack` InputMap action for manual operation;
- use raw spike-only keys for reset/presentation/debug toggles;
- create primitive meshes and collision Areas under its own scene;
- drive explicit deterministic simulation through public probe helpers.

It may **not** implement input buffering, production action resources, production player state, targeting, production camera, health framework, enemy AI, animation framework, style, souls, Issen, combo branching or production hitstop services.

### Concrete implementation files

Expected:

- `spikes/hitfeel/hitfeel_spike.tscn` — root scene only;
- `spikes/hitfeel/hitfeel_spike.gd` — disposable attacker/receivers/query/feedback/manual HUD;
- `spikes/hitfeel/hitfeel_probe.gd` — deterministic automated proof;
- `spikes/hitfeel/README.md` — launch, controls, markers and evidence commands.

Expected evidence:

- `docs/evidence/P1-F03/gate.json`;
- `docs/evidence/P1-F03/readiness-review.md`;
- `docs/evidence/P1-F03/test-report.md`;
- `docs/evidence/P1-F03/playtest-report.md`;
- `docs/evidence/P1-F03/review-report.md`;
- `docs/evidence/P1-F03/hit-decision-brief.md`.

Expected project-owned manifest rows:

- `AR-PO-0027` — scene;
- `AR-PO-0028` — spike controller;
- `AR-PO-0029` — automated probe.

### Allowed product paths

- `spikes/hitfeel/**`;
- `docs/asset_manifest.csv`;
- `docs/features/P1-F03-one-hit-feel-and-hit-query-spike.md`;
- `docs/evidence/P1-F03/**`;
- `docs/PROJECT_STATUS.json`.

### Conditional completion path

A P1-F03 decision ADR under `docs/decisions/` may be added **only after evidence exists and the repository owner explicitly accepts the concrete decision**. The AI may draft/recommend it but may not self-accept it.

[ADR-0020](../decisions/ADR-0020-pr16-closure-handoff.md) allows `docs/features/P1-F04-issen-input-and-timing-spike.md` in the PASS delivery only. The matching project status names P1-F04 as the active planning item in BLOCKED state pending its own readiness packet and review.

### Not authorized now

- any `.github/workflows/**` change;
- any permanent/protected CI change;
- any P1-F03 hosted feature-specific QA workflow.

If the current environment cannot execute the exact render-rate/probe proof, remain TESTING or obtain a **prior owner-accepted ADR** for a narrow branch-only QA workflow. Do not smuggle feature tests into permanent CI.

### Forbidden paths/subsystems

- `game/**`;
- `project.godot`;
- `export_presets.cfg`;
- `.github/**`;
- governance scripts/hooks/templates;
- P0 test fixtures;
- P1-F01 camera spike edits;
- P1-F02 targeting implementation;
- production input collector/buffer;
- production motor/action runner/CombatAction resource;
- enemy AI/coordination;
- Issen/guard/dodge/soul/style/combo/aerial systems;
- plugins or external assets.

### Change budget

- one scene;
- two GDScript files;
- one README;
- three project-owned manifest rows;
- feature-local docs/evidence/status;
- built-in Godot primitives/materials only;
- zero autoloads/plugins/external dependencies;
- zero generic framework extraction.

## 5. Architecture and state ownership

### Authoritative attack clock

The spike uses explicit **simulation time** at 60 Hz.

Locked experimental timing:

- startup: **0.100 s** = 6 fixed simulation steps;
- active: **0.100 s** = 6 steps;
- recovery: **0.200 s** = 12 steps;
- total action simulation time: **0.400 s** = 24 steps.

These values are test inputs, not accepted production tuning.

Rendered frames, animation-finished events and wall clock are never authoritative for hit legality.

Phases:

`IDLE → STARTUP → ACTIVE → RECOVERY → IDLE`.

Phase transition boundaries must be observable and deterministic.

### Attack displacement

Experimental authored displacement:

- total forward displacement: **0.90 m**;
- direction: spike-local +X;
- displacement occurs across STARTUP+ACTIVE only;
- deterministic smoothstep progress by authoritative attack simulation time;
- no root motion, CharacterBody motor, wall slide or production movement interface.

The manual scene resets attacker/dummy positions between scenarios. No claim is made about production wall interaction.

### Attack-instance identity

- monotonically increasing positive integer per scene lifetime;
- one new ID for each accepted attack start;
- reset only on explicit scene reset/reload;
- current per-instance hit registry is cleared only when a new attack instance begins.

### Receiver identity and duplicate prevention

A receiver has one stable receiver ID independent of how many hurtbox Areas it owns.

The hit registry is keyed by **receiver ID**, not collider instance ID.

Therefore:

- two hurtboxes belonging to one receiver may both appear in query candidates;
- that receiver receives at most one logical hit for the attack instance;
- two different receivers may each receive one hit in the same attack;
- a new attack instance may hit the same receiver again.

No multi-hit action is implemented by this spike.

### Collision/query contract

Reuse P0-F03 exact layer names/bits:

- `enemy_hurtbox`: layer 5, decimal mask **16 / 0x10**;
- `player_hitbox`: reserved only; no persistent outgoing Area3D is required.

Dummy receiving volumes are `Area3D` on `enemy_hurtbox`, mask 0.

The attack query is a project-owned **sampled swept sphere**:

- sphere radius: **0.55 m**;
- query center follows the authored attack reach/displacement path;
- previous→current query center is sampled at maximum spacing **0.25 m**, including the endpoint;
- each sample uses `PhysicsDirectSpaceState3D.intersect_shape`;
- collision mask exactly 16;
- `collide_with_areas=true`, `collide_with_bodies=false`;
- candidates are resolved to receiver IDs and sorted before application so physics result ordering cannot decide hit ordering;
- maximum sweep samples per simulation step: **16**;
- maximum returned collider candidates per sample: **16**;
- queries run only during ACTIVE.

This is the spike candidate to be evaluated. An endpoint-only overlap is retained only as a **negative control** in the high-speed test; it is not a deliverable query implementation.

### High-speed crossing fixture

The high-speed fixture moves the query center **4.0 m in one simulation step** through a thin stationary receiver.

Required observation:

- endpoint-only overlap misses the receiver;
- sampled sweep catches it exactly once;
- the receiver-level registry still produces one damage event.

The fixture tests query tunneling, not production movement speed.

### Logical hit and target reaction

One accepted hit creates an immutable feature-local result record containing:

- attack instance ID;
- receiver ID;
- authoritative action simulation time;
- phase;
- query method;
- sweep sample index;
- deterministic logical damage unit = 1.

The dummy tracks logical hit count and reaction count. A hit applies one deterministic **0.40 m** receiver reaction displacement along +X for the manual fixture; this is disposable evidence, not production knockback tuning.

The receiver eases outward during the first 40% of the 0.120 s reaction, holds the exact 0.40 m peak through the middle 20%, then returns during the final 40%. This guarantees the fixed-step simulation physically reaches the locked peak and makes repeated manual hits visually comparable without accumulating dummy drift.

No health system is introduced.

## 6. Feedback-clock experiment

### Presentation enabled

On accepted hit:

- local hitstop duration: **0.050 s** (3 fixed 60 Hz feedback steps);
- attack simulation clock and receiver reaction progression are paused while local hitstop is active;
- the global engine time scale remains exactly 1.0;
- a separate feature-local feedback clock continues to count down hitstop;
- bounded camera impulse duration: **0.120 s**;
- maximum additive camera offset: **0.18 m**;
- deterministic non-random impulse envelope;
- dummy visual flash is allowed.

No global `Engine.time_scale` change, SceneTree pause or project-wide service.

### Presentation disabled

Presentation-off mode disables:

- local hitstop;
- camera impulse;
- flash/debug impact decoration.

It does **not** change:

- phase thresholds in attack simulation time;
- swept query;
- attack-instance IDs;
- registry;
- accepted hit set;
- logical damage/reaction event.

The ON and OFF runs may consume different wall/fixed steps because ON includes local pause, but their authoritative simulation-time hit outcome must match.

### Direction under test

The evidence must determine whether the future ADR should retain:

- explicit simulation-time attack phases;
- receiver-level per-instance registry;
- sampled swept shape query;
- local participant hitstop with independent feedback clock;
- presentation separated from hit legality.

The spike does not pre-accept that ADR.

## 7. Manual scene and observability

### Visual layout

Use only built-in primitives:

- gray arena/floor;
- blue attacker capsule;
- bright weapon/reach debug;
- orange primary receiver;
- optional second receiver in multi-target scenario;
- visible swept-query samples/accepted hit markers when debug is enabled.

A feature-local orthographic debug camera may use the P1-F01 evidence direction for readability, but may not import/preload P1-F01 spike code and does not make the camera decision binding.

### Controls

- existing `attack` action (physical J in current keyboard baseline): start attack if IDLE;
- `P`: toggle presentation ON/OFF;
- `R`: reset current scenario/counters;
- `[` / `]`: change manual scenario;
- `F1`: toggle debug HUD/query visualization.

No InputMap changes.

### HUD

Must display:

- scenario;
- presentation ON/OFF;
- phase;
- authoritative action time;
- attack-instance ID;
- registry receiver IDs;
- accepted hit count;
- sweep sample count/current query center;
- local hitstop remaining;
- camera impulse remaining/amplitude;
- receiver logical reaction count;
- whether last attack HIT or WHIFF.

### Stable markers

Automated/diagnostic output:

- `AR_P1_F03_PHASE <json>`;
- `AR_P1_F03_QUERY <json>`;
- `AR_P1_F03_HIT <json>`;
- `AR_P1_F03_CASE <case-id> PASS`;
- final per-process `AR_P1_F03_PROBE_SUMMARY PASS cases=8` for T01–T08.

T09 is closed only by an external 30/60/120 multi-process comparison marker such as `AR_P1_F03_RENDER_MATRIX PASS caps=30,60,120`. T10 requires the playtest report and ADR-0019 visual review. T11 requires canonical regression and review. The feature probe reports T01–T08.

Output must include candidate, engine version and render-cap tag in the evidence report.

## 8. Scenarios

| ID | Setup | Purpose |
| --- | --- | --- |
| HIT-S01-CENTER | primary receiver placed for normal contact | normal one-hit feel |
| HIT-S02-WHIFF | receiver outside all sweep samples | whiff distinction |
| HIT-S03-HIGH-SPEED | query travels 4.0 m in one step across thin receiver | tunneling proof |
| HIT-S04-DUAL-HURTBOX | one receiver owns two overlapping hurtboxes | receiver-level dedupe |
| HIT-S05-TWO-RECEIVERS | two receiver IDs intersect one sweep | one hit per receiver |
| HIT-S06-PRESENTATION | same normal hit with presentation ON then OFF | feedback separation |
| HIT-S07-REPEAT | reset same receiver for 100 attacks | duplicate/cleanup soak |

World geometry and receiver IDs are deterministic; no randomness is required.

## 9. Stable test matrix

| Case ID | Layer | Setup/action | Expected |
| --- | --- | --- | --- |
| P1-F03-T01 | scope/provenance/import | inspect candidate, scene, manifest | only allowed paths; project-owned rows complete; scene/probe parse |
| P1-F03-T02 | phase timing | step one attack at 60 Hz | exact STARTUP 6, ACTIVE 6, RECOVERY 12 simulation steps; legal terminal IDLE |
| P1-F03-T03 | 100-hit soak | HIT-S07, 100 complete attack instances | exactly 100 unique instance IDs and 100 logical damage events; zero receiver duplicate within an instance |
| P1-F03-T04 | receiver identity | HIT-S04 + HIT-S05 | two hurtboxes on one receiver => one hit; two receivers => one hit each |
| P1-F03-T05 | high-speed sweep | HIT-S03 | endpoint-only negative control misses; swept query hits exactly once |
| P1-F03-T06 | hit vs whiff | HIT-S01 then HIT-S02 | hit emits one hit/reaction; whiff emits none and never starts hitstop/camera impulse |
| P1-F03-T07 | authored displacement/reset | execute/reset/repeat | attacker reaches exactly 0.90 m authored displacement; reset restores deterministic origin/state |
| P1-F03-T08 | presentation/local hitstop | same logical hit ON vs OFF | accepted hit/result identical; ON locally pauses attack/reaction for 3 feedback steps; OFF does not; `Engine.time_scale == 1.0` |
| P1-F03-T09 | render-rate matrix | exact candidate at 30/60/120 render caps, physics 60 | phase simulation times, instance/hit results and deterministic result hash identical |
| P1-F03-T10 | manual one-hit feel | ADR-0019 owner observation, scripted input recording with 20 hits ON, 20 OFF and 10 whiffs, plus independent visual review | hit and whiff immediately distinguishable; attack commitment readable; presentation improves impact while preserving timing/query readability; no stuck state |
| P1-F03-T11 | affected regression/review | canonical checks + full diff | P0 remains PASS; P1-F01 remains PASS; no production dependency on spike |

All eleven IDs are mandatory.

## 10. Render-rate proof

Physics baseline remains 60 Hz.

The exact candidate must be exercised as separate Godot processes with render caps:

- 30 FPS;
- 60 FPS;
- 120 FPS (or uncapped only if the environment cannot hold 120, with reason recorded).

Same scene, timings, physics rate and scenario data.

Record:

- engine version;
- requested/observed render cap;
- phase transition simulation times;
- hit instance/receiver result list;
- deterministic result hash.

Render cadence may change frame presentation; it may not change authoritative hit outcome.

If feature-specific hosted execution requires a protected workflow, stop and obtain a prior owner-accepted ADR naming the exact QA path/ref/candidate. No same-push authorization.

## 11. Manual one-hit-feel validation

Required on the final candidate with Godot `4.7.2.stable.official.ed1daf0bf`.

For PR #16, [ADR-0019](../decisions/ADR-0019-p1-f03-t10-scripted-input-review.md) defines the evidence route. Preserve the owner's observed feel and the limits of their recollection. Inject the keyboard sequence below through the normal runtime input route with probe mode disabled. Record the visible result and matching case log, including hit legality, whiff feedback, re-entry and reset invariants, and both debug scenarios. Bind the runtime, fixture, media and log to the exact candidate. An independent reviewer must inspect both presentation modes and give an explicit verdict for each rubric dimension below. The playtest report contains the owner's observation, scripted trace and reviewer observations. All three are required for T10 PASS under ADR-0019.

Procedure:

1. Run HIT-S01 presentation ON for at least 20 hits.
2. Run the same scenario presentation OFF for at least 20 hits.
3. Run HIT-S02 for at least 10 whiffs.
4. Toggle ON/OFF in alternating order to reduce first-view bias.
5. Observe phase/HUD markers while deliberately pressing attack during STARTUP/ACTIVE/RECOVERY; the spike must reject re-entry because it has no buffer/cancel system.
6. Reset repeatedly and confirm no stuck registry/hitstop/camera offset.
7. Inspect HIT-S03/HIT-S04 debug visualization at least once.

Record a visual observation and a verdict for each dimension:

- attack commitment/readability;
- hit-versus-whiff clarity;
- target reaction readability;
- hitstop contribution;
- camera impulse contribution;
- presentation-off mechanical clarity.

Stop/fail:

- camera impulse hides actor/query readability;
- hitstop leaves attacker/receiver stuck;
- whiff triggers hit feedback;
- hit damages the same receiver twice in one instance;
- attack can re-enter while not IDLE;
- presentation OFF changes logical hit result.

The manual review may tune **presentation-only numeric values inside this spike** if evidence shows an obvious bounded issue, but any timing/query/identity architecture change requires fixing the spec/review state before implementation changes.

## 12. Performance and bounds

Diagnostic limits:

- hit queries run only in ACTIVE;
- maximum **17** sweep sample points per physics step (16 intervals, enough for the locked 4.0 m / 0.25 m high-speed fixture including both endpoints);
- maximum 16 raw colliders per sample;
- no scene-tree enemy search per frame;
- no external resource/node allocation per hit;
- no unbounded hit registry;
- registry lifetime exactly one attack instance;
- camera impulse is bounded and deterministic.

Record average and p95 frame time for a 100-attack presentation-ON soak on the manual/reference environment **when available**. Any reproducible feature-attributable frame spike >50 ms is a review finding. Do not invent performance data if unavailable.

## 13. Provenance

All implementation is project-owned.

Use only:

- Godot primitive meshes/shapes/materials;
- original GDScript;
- existing project input/layer names.

No animation, model, texture, audio, shader, plugin or external reference code is imported.

Reserved manifest IDs: `AR-PO-0027`–`AR-PO-0029`.

## 14. Rollback

Delete `spikes/hitfeel/**`, remove AR-PO-0027..0029 and feature-local evidence/status changes.

No production code may import the spike, so rollback cannot break a passed production system.

If a decision ADR has been accepted, supersede it explicitly rather than mutating the accepted ADR.

## 15. Completion decision ADR requirement

P1-F03 cannot PASS from test reports alone.

After the candidate evidence and manual review exist, draft a concrete decision ADR covering at minimum:

- authoritative action timing clock/model and experimental timing result;
- chosen hit-query family;
- duplicate-hit key identity/policy;
- local hitstop/feedback-clock direction;
- rejected alternatives/tradeoffs;
- P2 production requirements;
- rollback/revisit condition.

The repository owner must explicitly accept that concrete ADR. The AI may recommend a decision but may not mark the ADR ACCEPTED on its own.

P1-F03 remains REVIEW/BLOCKED if the technical evidence is complete but owner acceptance is unavailable.

## 16. Definition of Done

P1-F03 PASS requires:

- P1-F03-T01 through T11 PASS;
- exact candidate identified;
- 100-hit soak has zero per-instance duplicate receiver damage;
- high-speed sweep proof valid;
- hit/whiff distinction valid;
- render-rate matrix valid;
- presentation-disabled equality valid;
- manual one-hit-feel report PASS;
- no global time scale hitstop;
- no production dependency on spike;
- provenance complete;
- full scope audit PASS;
- review PASS with zero open BLOCKER/MAJOR;
- owner-accepted P1-F03 decision ADR exists;
- DoD COMPLETE;
- required candidate/delivery CI is green.

## 17. Next legal action

After this READY packet lands and Governance passes:

1. implement only the disposable spike + three manifest rows;
2. freeze one candidate;
3. run direct/affected tests;
4. gather render-rate and manual evidence;
5. cold-review/fix/retest;
6. draft the evidence-backed decision ADR for owner acceptance;
7. PASS only after the ADR and complete gate are valid.

No P1-F02, P1-F04 or P2 implementation is authorized by this packet.


## 18. Readiness clarification before implementation — 2026-12-02

Before the first spike code edit, review caught one observability wording defect: the original generic automated-summary marker said `cases=11` even though T10 is manual and T11 is external regression/review. The proof burden is unchanged. The feature probe may claim only T01–T08; T09 requires a real 30/60/120 multi-process matrix, T10 human evidence, and T11 canonical regression/scope review.


### Sweep-bound clarification

The locked 4.0 m high-speed path at ≤0.25 m spacing requires 16 intervals and 17 sampled points when both endpoints are included. The sample-point cap is therefore 17, while the raw collider-result cap remains 16. This fixes an arithmetic contradiction without changing scenario distance, spacing tolerance, query family, or proof burden.


## 19. Implementation start — 2026-12-02

Implementation starts from accepted READY main `2076668d9b63086c3ce3bc708f7f8c950eca0235`.

The product change is confined to `spikes/hitfeel/**`, AR-PO-0027..0029, and feature-local status/work-log metadata. It adds no production action runner, input buffer, motor, target selector, production camera, project setting, permanent workflow, plugin, external asset or P1-F02/P1-F04/P2 behavior.

The first implementation exposes the locked 0.10/0.10/0.20 simulation-time phase model, 0.90 m displacement, bounded sampled swept sphere, receiver-level hit registry, target reaction, local 50 ms hitstop, deterministic camera impulse and presentation ON/OFF. The feature probe implements T01–T08 only; T09–T11 remain external/manual/regression gates as specified.


### Manual-control clarification

The final spike has no continuously scripted manual receiver-motion scenario, so no `Space` pause toggle is present. HIT-S03 is an automated high-speed query fixture rather than a visual motion loop. This removes a no-op control without changing the catalog outcome, mandatory proof, scenario set, or implementation boundary.

## 20. Completion and handoff — 2026-12-05

Product candidate `18656758b7d3a2d4cfc03cb2a9986dc033b58373` passed T01–T11. The owner accepted ADR-0018. T10 used the ADR-0019 route and includes the owner's observation, the scripted keyboard run and the independent rendered review. The [completion gate](../evidence/P1-F03/gate.json) binds the exact tested candidate and its test, playtest and review reports. ADR-0020 records the P1-F04 BLOCKED planning handoff. The next work is a dependency-safe P1-F04 readiness packet and review.
