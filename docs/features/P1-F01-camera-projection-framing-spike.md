# P1-F01 — Camera projection and framing spike

- **Phase:** P1
- **Status:** PASS
- **Owner/builder:** OpenAI GPT-5.6 Sol
- **Reviewer:** SELF-REVIEW / Advisor cold readiness review
- **Dependencies:** P0-F06 PASS; P0 phase PASS
- **Referenced ADRs:** ADR-0011 (superseded for final evidence execution) and ADR-0012 (final isolated QA authorization); the evidence feeds the later P1 binding ADR set
- **Gate evidence:** `docs/evidence/P1-F01/gate.json`
- **Created:** 2026-12-02 ICT
- **Last updated:** 2026-12-02 ICT

## 1. Outcome and purpose

Build one disposable, project-owned camera comparison lab that makes the expensive camera choices measurable before production code exists.

The spike must let identical world states be viewed under:

- orthographic versus low-FOV perspective projection;
- fixed versus limited yaw;
- static versus dynamic framing;
- ground and launcher-height subject layouts;
- representative arena-edge and occlusion cases.

The outcome is **evidence**, not a production camera. P1-F01 passes when the evidence is sufficient for P1 synthesis to write a binding camera ADR covering projection, pitch, yaw policy, distance/FOV, framing, collision direction and the rejected alternative.

## 2. Definition of Ready

- [x] P0-F06 PASS and P0 phase PASS.
- [x] Catalog outcome/proof/PASS rule reconciled without expansion.
- [x] Disposable spike-only path boundary locked.
- [x] Exact primitive scene, scenario set and candidate camera parameters locked.
- [x] Camera/target responsibility boundary explicit.
- [x] Stable automated test IDs and manual A/B rubric defined.
- [x] Jitter/frame-bound metrics, deterministic capture format and stop conditions defined.
- [x] Project-owned provenance and manifest changes defined.
- [x] Rollback is deletion-only and leaves no production dependency.
- [x] Readiness review has zero BLOCKER/MAJOR.
- [x] `gate.json` readiness verdict READY.
- [x] Spec/status both READY.

## 3. Catalog contract

Catalog deliverables, unchanged:

- disposable arena;
- runtime orthographic versus low-FOV perspective comparison;
- fixed/limited yaw;
- static/dynamic framing;
- launcher-height placeholder;
- occlusion cases.

Mandatory proof, unchanged:

- identical scenarios recorded under both projections;
- readability rubric;
- camera jitter test;
- target/player frame-bound metrics.

PASS condition, unchanged:

> evidence supports a camera ADR covering projection, pitch, yaw policy, distance/FOV, framing, collision, and rejected alternative.

P1-F01 does not accept or bind that ADR; P1-F05 owns synthesis/accepted ADR consistency.

## 4. Scope Contract

### In-scope behavior

One scene owns explicit **scenario markers**, not gameplay actors. The camera consumes only:

- player anchor;
- relevant-subject marker supplied directly by the scenario;
- arena bounds;
- selected projection/yaw/framing/collision experiment mode.

The spike may use disposable shortcuts inside its own directory. It may not discover combat targets, read player-controller internals, or become a production dependency.

### Concrete deliverables

Expected implementation files:

- `spikes/camera/camera_spike.tscn` — primitive arena, markers, occluder, camera, debug HUD;
- `spikes/camera/camera_spike.gd` — scenario/variant controller and disposable camera math;
- `spikes/camera/camera_probe.gd` — headless deterministic metrics/jitter probe;
- `spikes/camera/README.md` — controls, commands, variant/scenario IDs.

Expected evidence:

- `docs/evidence/P1-F01/gate.json`;
- `docs/evidence/P1-F01/readiness-review.md`;
- `docs/evidence/P1-F01/test-report.md`;
- `docs/evidence/P1-F01/playtest-report.md`;
- `docs/evidence/P1-F01/review-report.md`;
- `docs/evidence/P1-F01/camera-decision-brief.md`.

Provenance:

- add `PROJECT_OWNED` manifest rows for the three persistent `.tscn/.gd` spike files;
- no external mesh, texture, animation, font, shader, audio, plugin or package.

### Allowed paths

- `spikes/camera/**`;
- `docs/asset_manifest.csv`;
- `docs/features/P1-F01-camera-projection-framing-spike.md`;
- `docs/evidence/P1-F01/**`;
- `docs/PROJECT_STATUS.json`.

### Conditional paths

- `.github/workflows/p1-f01-camera-qa.yml` only on the ADR-0012-authorized `qa/p1-f01-camera-final` ref. It is evidence transport, never product history.

A protected or canonical path outside the list requires stopping for a new readiness decision and, where applicable, a prior owner-accepted ADR.

### Forbidden paths/subsystems

- `game/**`;
- `project.godot`, `export_presets.cfg`;
- `.github/workflows/**` except the single branch-only ADR-0012 QA path above;
- governance scripts/tests/hooks;
- P0/P2+ production test harness changes;
- targeting/soft-lock/hard-lock implementation;
- player motor/input buffer/combat action/hit detection/enemy logic;
- production camera code;
- external assets/plugins.

### Explicit non-goals

- choosing target-selection policy;
- validating gamepad targeting;
- production camera collision polish;
- camera shake/hit feedback;
- combat movement;
- attack/launcher implementation;
- final tuning or final art.

### Change budget

- one disposable scene;
- two disposable GDScript files;
- one README;
- three project-owned manifest rows;
- primitive meshes/material colors only;
- no autoload, plugin, shader, external dependency or production interface.

### Architecture touch points

| Component | Responsibility changed | Why here | Dependency/interface |
| --- | --- | --- | --- |
| `spikes/camera` | disposable camera experiment | P1 owns risk spikes | scenario-provided anchors only |
| production camera | none | decision not yet bound | must not depend on spike |
| target selector | none | P1-F02 owns target intent | spike receives explicit marker |
| manifest | register project-owned spike source | P0-F05 provenance requirement | no external source |

## 5. Design, state, and data contracts

### Coordinate/environment lock

- viewport: existing project `1280x720`;
- physics: existing 60 Hz;
- arena floor: 18 m × 14 m, centered at world origin;
- Y is vertical;
- player placeholder: project-owned primitive, 1.8 m visual height;
- relevant-subject placeholder: project-owned primitive, 1.8 m visual height;
- airborne marker height: 3.5 m above floor;
- no production physics actor/controller is used.

### Candidate camera parameters

These are **experimental inputs**, not accepted production values.

Common:

- baseline yaw: 45° around world Y;
- downward pitch: 52° from horizontal;
- focus reference height: 1.2 m.

Orthographic:

- size: 14.0 m.

Perspective:

- vertical FOV: 30°;
- focus-plane distance: 26.1 m, chosen to approximately match 14 m vertical coverage at the focus plane.

Yaw modes:

- `YAW_FIXED`: exactly baseline 45°;
- `YAW_LIMITED`: offset clamped to ±12° around baseline;
- maximum yaw speed: 30°/s, therefore ≤0.5° per 60 Hz physics step plus 0.01° numeric tolerance.

Framing modes:

- `FRAME_STATIC`: focus remains at arena center + 1.2 m height;
- `FRAME_DYNAMIC`: desired focus = 60% player anchor + 40% relevant marker in X/Z; Y = clamp(1.2 + 0.35 × relevant-marker height, 1.2, 2.6);
- dynamic focus uses a bounded exponential approach; no teleport on scenario motion;
- hard per-physics-step camera-origin delta guardrail: ≤0.25 m.

Occlusion modes:

- `OCCLUSION_OFF`;
- `OCCLUSION_BOOM_SHORTEN`: ray from focus to intended camera, place camera 0.35 m in front of first world hit, never closer than 5.0 m from focus;
- collision comparison is evidence only, not production camera collision architecture.

### Base variant matrix

All six scenarios run through:

- `ORTHO / FIXED / STATIC`;
- `ORTHO / FIXED / DYNAMIC`;
- `ORTHO / LIMITED / STATIC`;
- `ORTHO / LIMITED / DYNAMIC`;
- `PERSPECTIVE / FIXED / STATIC`;
- `PERSPECTIVE / FIXED / DYNAMIC`;
- `PERSPECTIVE / LIMITED / STATIC`;
- `PERSPECTIVE / LIMITED / DYNAMIC`.

Occlusion scenario additionally records both occlusion modes for each base variant.

### Scenario IDs

| ID | Setup | Purpose |
| --- | --- | --- |
| `CAM-S01-CENTER` | player (-2,0,2), subject (2,0,-2) | baseline ground readability |
| `CAM-S02-SPREAD` | player (-6,0,3), subject (5,0,-3) | wide two-subject framing |
| `CAM-S03-EDGE` | player (7,0,5), subject (3,0,1) | arena-edge framing |
| `CAM-S04-AIR` | player (0,0,2), subject (0,3.5,-1) | launcher-height readability |
| `CAM-S05-OCCLUSION` | ground pair; pillar placed on baseline focus→camera ray | obstruction/collision policy |
| `CAM-S06-MOTION` | player and subject cross mirrored 4 s paths | motion comfort/jitter/frame bounds |

Scenario geometry and motion are identical across compared camera variants.

### Runtime controls

Spike-local raw key shortcuts are allowed only as disposable tooling; they do not modify InputMap or define production controls.

- 1/2: orthographic / perspective;
- 3/4: fixed / limited yaw;
- 5/6: static / dynamic framing;
- 7/8: occlusion off / boom shorten;
- [ / ]: previous / next scenario;
- R: reset current scenario;
- Space: pause/resume scripted motion;
- F1: toggle metric/debug HUD.

The HUD displays scenario ID, projection, yaw mode, framing mode, occlusion mode, camera transform, normalized player/subject screen coordinates and current frame-bound state.

### Automated metric format

`camera_probe.gd` must emit one machine-readable line per variant/scenario:

`AR_P1_F01_CAMERA_METRIC <json>`

and finish with:

`AR_P1_F01_AUTOMATED_SUMMARY PASS cases=<n>`

Each record includes:

- scenario ID and variant ID;
- projection parameters;
- sample count;
- player/subject normalized min/max screen coordinates;
- on-screen sample ratio;
- safe-margin [0.08,0.92] sample ratio;
- max rest position delta;
- max rest angular delta;
- max motion position delta per physics step;
- max yaw offset/rate;
- occlusion hit/distance where applicable;
- deterministic state hash.

### Automated guardrails

These guardrails prove the spike is measuring coherent variants; they do **not** decide which projection wins.

- no NaN/Inf;
- no required anchor may remain behind the camera after settle;
- repeated identical automated run must produce identical state/metric hash;
- after 60 settle frames, 120-frame rest jitter:
  - max camera-origin delta ≤0.0001 m;
  - max angular delta ≤0.01°;
- limited yaw never exceeds ±12.0° + 0.1° tolerance;
- limited-yaw per-step change ≤0.51° at 60 Hz;
- dynamic/motion camera-origin delta ≤0.25 m per physics step;
- boom-shortened camera distance remains within [5.0 m, intended distance] and does not pass the first world hit.

Frame-bound and safe-margin ratios are recorded for decision evidence. A poor candidate may score poorly and still be valid evidence; it may not produce invalid/undefined metrics.

## 6. Edge and failure cases

- scenario switch resets scripted motion and camera transient state;
- variant switch preserves world scenario exactly;
- pause stops scripted scenario motion but not corrupt metric state;
- window/viewport is locked to project 1280×720 for accepted evidence;
- occluder is world geometry only and never becomes a combat entity;
- no target disappearance/death behavior is implemented here;
- headless probe must terminate deterministically;
- scene close/reload leaves no autoload/global state;
- malformed/unknown scenario or variant ID must fail with an actionable message;
- any production path importing `res://spikes/` remains a governance failure.

## 7. Debug and observability

Required live HUD:

- variant/scenario IDs;
- projection/FOV/ortho size;
- pitch/yaw and limited-yaw offset;
- framing focus world position;
- camera distance;
- player/subject normalized screen positions;
- on-screen/safe-margin flags;
- occlusion hit and boom distance.

Required automated markers are defined in §5.

## 8. Implementation plan

1. Add three PROJECT_OWNED manifest rows atomically with spike files.
2. Create primitive arena/markers/occluder scene.
3. Implement deterministic scenario definitions and eight base camera variants.
4. Add spike-local controls/HUD and occlusion submode.
5. Implement headless probe and stable JSON metrics.
6. Run automated matrix twice and verify deterministic hashes/guardrails.
7. Freeze candidate; run full P0 regressions/provenance.
8. Run manual A/B comparison and capture evidence.
9. Cold-review full diff and produce camera decision brief.
10. PASS only when evidence is sufficient for later camera ADR synthesis.

All code remains disposable under `spikes/camera/`.

## 9. Candidate freeze and scope audit

Before TESTING:

- [ ] candidate identity recorded;
- [ ] complete diff captured;
- [ ] only allowed paths changed;
- [ ] no production path depends on spike;
- [ ] no future targeting/motor/combat code hidden in spike;
- [ ] all new source/scene files are PROJECT_OWNED in manifest.

## 10. Automated test matrix

| Case ID | Acceptance/DoD item | Layer | Setup/action | Expected |
| --- | --- | --- | --- | --- |
| P1-F01-T01 | spike integrity/isolation | governance/static | inspect scene/files/manifest/dependency scan | only allowed disposable paths; provenance PASS |
| P1-F01-T02 | identical scenario A/B | headless scenario | run all scenario states under both projections | identical world-state hash before camera application |
| P1-F01-T03 | projection metrics | headless metrics | run eight variants over S01–S04 | complete deterministic screen/frame-bound records |
| P1-F01-T04 | fixed/limited yaw | headless dynamics | drive limited-yaw request through clamp extremes | fixed stays fixed; limited clamp/rate guardrails PASS |
| P1-F01-T05 | static/dynamic framing | headless dynamics | S02/S03/S06 | deterministic framing metrics; no >0.25 m step jump |
| P1-F01-T06 | launcher-height readability data | headless + capture | S04 across both projections | valid player/airborne screen metrics + matched captures |
| P1-F01-T07 | occlusion/collision direction | headless + capture | S05 OFF vs BOOM_SHORTEN | valid hit/distance metrics, no penetration, matched captures |
| P1-F01-T08 | jitter/determinism | headless | settle + 120 rest frames; repeat run | rest jitter thresholds + identical metric hashes PASS |
| P1-F01-T09 | manual readability/comfort | manual A/B | rubric below, AB then BA order | complete rubric; variant-level stop failures recorded as rejection evidence; selected direction has no stop-condition failure; decision evidence |
| P1-F01-T10 | P0 regression/handoff | regression/review | canonical checks + bootstrap/conventions + full diff | P0 remains PASS; no production/spike dependency |

## 11. Manual validation

Required environment:

- Windows reference environment used by the current project evidence where available;
- Godot `4.7.2.stable.official.ed1daf0bf`;
- 1280×720 viewport;
- same scene/candidate as automated metrics.

Procedure:

1. Run all six scenarios in projection order **ORTHO → PERSPECTIVE**.
2. Repeat the same scenarios **PERSPECTIVE → ORTHO** to reduce first-view/order bias.
3. For S01–S04, compare the eight base variants.
4. For S05, additionally compare collision OFF versus BOOM_SHORTEN.
5. For S06, observe at least two complete 4-second crossing loops per compared variant.
6. Record screenshots or short captures with variant/scenario overlay visible.
7. Score each projection/framing family 1–5 for:
   - player ground-position readability;
   - player↔subject distance/depth readability;
   - airborne-height readability;
   - arena-edge framing;
   - occlusion recovery;
   - motion comfort/stability.

Interpretation:

- 1 = unacceptable / actively obscures intent;
- 3 = usable but obvious weakness;
- 5 = immediately clear/comfortable.

Stop condition:

- severe nausea/disorientation, camera clipping/invalid position, or inability to identify player ground position → stop that variant and record FAIL.

Decision sufficiency:

- at least one projection family must have complete automated metrics and no manual stop-condition failure;
- evidence must clearly describe strengths/tradeoffs and justify one projection/yaw/framing/collision direction or explicitly document why a narrow follow-up is required;
- a screenshot alone cannot choose the winner.

## 12. Performance and provenance

Performance is diagnostic, not a production optimization gate.

Record:

- average and 95th-percentile frame time for S06 over at least 10 loops on manual environment when available;
- no unexplained frame spike >50 ms attributable to camera logic;
- camera spike must allocate no per-frame external resource or scene node.

Provenance:

- all spike code/scene content is project-owned;
- built-in Godot primitive meshes/materials only;
- manifest IDs reserved for implementation: `AR-PO-0024` through `AR-PO-0026`;
- no external reference code/assets are imported.

## 13. Rollback

Delete `spikes/camera/**`, remove its three manifest rows, and remove P1-F01 feature-local evidence/status changes. No production scene/script may reference the spike, so rollback cannot break passed P0 systems.

## 14. Definition of Done

P1-F01 PASS requires:

- all P1-F01-T01–T10 PASS;
- all six scenarios and eight base variants recorded;
- both projections use identical world scenarios;
- manual rubric complete in both orderings;
- jitter/yaw/dynamic framing guardrails pass;
- occlusion comparison recorded;
- P0 regressions/provenance remain green;
- full diff scope audit PASS;
- no production dependency on `res://spikes/`;
- project-owned manifest complete;
- decision brief is specific enough for P1-F05 to create a camera ADR covering projection, pitch, yaw, distance/FOV, framing, collision and rejected alternative;
- review PASS with zero open BLOCKER/MAJOR;
- DoD COMPLETE.

## 15. Evidence

- Gate JSON: `docs/evidence/P1-F01/gate.json`
- Readiness report: `docs/evidence/P1-F01/readiness-review.md`
- Test report: `docs/evidence/P1-F01/test-report.md`
- Manual validation: `docs/evidence/P1-F01/playtest-report.md`
- Review/scope/DoD: `docs/evidence/P1-F01/review-report.md`
- Decision brief: `docs/evidence/P1-F01/camera-decision-brief.md`
- Candidate commit: `896079c5469d38f2c6a54fb0c984a401324de1ab`
- Remote CI: Governance `46924999102` PASS; permanent Linux/Windows `46924999217` PASS; final authorized feature QA `46925922079` PASS.

## 16. Work log and handoff

2026-12-02: P0 phase PASS. P1-F01 readiness packet locks disposable scope, candidate experiment parameters, six scenarios, eight base variants, metric format, manual rubric, provenance, rollback and test matrix. No implementation has begun in this packet.

**Next legal action after this READY packet lands and Governance passes:** implement only the allowed spike/manifest scope, freeze one candidate, then run automated and manual evidence before any camera decision is treated as binding.


## 17. Implementation start — 2026-12-02

Implementation starts from accepted READY base `68f5cc082e180a8c1c6f2c5fe3b9cb57a682d196`.

The implementation is confined to `spikes/camera/**` plus the three reserved PROJECT_OWNED manifest rows and feature status/work-log metadata. It creates no production camera, targeting, motor, combat, InputMap, project setting, workflow, plugin, external asset, or dependency from production code to the spike.

The automated probe covers the six locked scenarios, eight base camera variants, S05 boom-shortening variants, deterministic repeated metrics, finite-value checks, screen/frame-bound data, rest jitter, limited-yaw clamp/rate, camera-step guardrail and occlusion margin. Manual A/B evidence remains mandatory before PASS.


## 18. Fix/retest and final evidence authorization — 2026-12-02

Initial isolated QA found a warning-as-error parse defect in the probe. The typed repair then exposed an impossible occlusion fixture: the original large blocker intersected the camera ray inside the locked 5 m minimum boom, so the camera could not also remain 0.35 m in front of the hit plane. The final candidate `896079c5469d38f2c6a54fb0c984a401324de1ab` types yaw deltas explicitly and uses a smaller blocker farther along the same fixed baseline ray; it does not weaken the boom minimum or buffer.

ADR-0012 supersedes the old candidate pin for final acceptance evidence. P1-F01 is TESTING until the fresh authorized QA ref proves the exact repaired candidate.


## 19. Completion — 2026-12-02

Final candidate `896079c5469d38f2c6a54fb0c984a401324de1ab` passes P1-F01-T01 through T10.

Final evidence uses ADR-0012-authorized QA run `46925922079` from a prior authorization base. The automated matrix passes twice with identical metrics, matched 1280×720 capture evidence covers all still variants and more than two S06 loops, full scope/provenance review passes, and the camera decision brief recommends ORTHO / FIXED / DYNAMIC / BOOM_SHORTEN for P1-F05 synthesis.

P1-F01 is PASS. No production camera code is created by this closure.
