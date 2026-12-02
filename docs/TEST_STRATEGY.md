# Test Strategy — ASH REQUIEM Combat Lab v1

**Status:** protected

Testing exists to keep long-running AI and human development honest. A test suite does not replace playtesting, and playtesting does not replace deterministic tests.

## 1. Test layers

### Layer A — Governance and static validation

Runs on every relevant commit:

- status schema and dependency validation;
- protected-goal constants;
- feature/phase transition legality;
- evidence-path existence for PASS states;
- third-party manifest/provenance checks;
- production-to-spike dependency scan;
- protected-file/ADR rule;
- branch and commit-message checks in hooks.

### Layer B — Unit tests

Use for deterministic logic with minimal scene dependency:

- input buffer ordering and expiry;
- target scoring and hysteresis;
- action-resource validation;
- transition/cancel rules;
- hit registry and multi-hit policy;
- style calculation;
- timing-window boundaries;
- posture and resource calculations.

### Layer C — Component/integration tests

Use primitive scenes to verify collaborating nodes:

- player motor with collision;
- action runner plus animation driver;
- swept hit query against hurtboxes;
- local hitstop plus input collection;
- camera plus target framing;
- enemy attack plus guard/Issen window;
- reset/cleanup behavior.

### Layer D — Deterministic scenario tests

Run fixed arena layouts, fixed inputs, and fixed random seeds:

- expected target selection;
- combo routes;
- interruption and recovery;
- multi-enemy coordination;
- launcher/aerial/slam route;
- accidental-Issen prevention;
- Chain Issen target legality;
- style anti-exploit sequences;
- wave/restart state cleanup.

### Layer E — Manual playtests

Required for qualities not fully represented by assertions:

- responsiveness;
- camera comfort;
- target intent;
- telegraph clarity;
- perceived force and rhythm;
- distinction between defensive options;
- whether one strategy invalidates others;
- whether the loop is enjoyable enough to proceed.

### Layer F — Build, performance, and soak

- headless import/start smoke;
- Windows development/release export smoke;
- clean-machine launch;
- repeated encounter/reset soak;
- reference-hardware frame-time capture;
- error/log scan;
- presentation on/off comparison.

## 2. Determinism rules

- Tests use explicit simulation stepping or stable engine stepping where feasible.
- Random behavior uses an injected/recorded seed.
- Gameplay windows use time, not rendered frame counts.
- Test reports record engine version, commit, platform, render rate, physics rate, and seed.
- Timing-sensitive features run at the required render-rate matrix while keeping gameplay configuration fixed.
- Floating-point assertions use documented tolerances; tolerance must not be widened to hide instability.

## 3. Default render/timing matrix

Unless a feature spec requires more:

- 30 FPS render cap;
- 60 FPS render cap;
- 120 FPS render cap or uncapped equivalent on capable hardware;
- 60 Hz gameplay/physics baseline.

A behavior passes when state outcomes and timing windows remain within documented tolerances. Visual smoothness may differ; gameplay legality may not.

## 4. Boundary-first testing

For every timing or range value, test:

- immediately before the allowed boundary;
- exactly at or as close as the harness permits to the boundary;
- immediately after the boundary;
- repeated/held input behavior;
- interruption at each action phase;
- target invalidation during the window;
- pause/hitstop interaction where relevant.

Examples include input buffer expiry, active hit window, dodge invulnerability, Perfect Guard, True Issen, Deflect follow-up, Chain Issen, and cancel windows.

## 5. Combat invariants

The suite must eventually enforce these invariants:

1. One attack instance damages a standard hurtbox at most once unless explicitly multi-hit.
2. An action always reaches a valid terminal/next state after completion, interruption, target death, or scene reset.
3. Raw input is consumed by the input subsystem and not independently re-polled by combat actions.
4. Presentation disabled does not change hit legality or damage outcome.
5. Production code does not depend on `res://spikes/`.
6. Invalid action data fails early with an actionable error.
7. Dead/disabled targets cannot remain selected or receive ordinary damage.
8. True Issen cannot start from prohibited attack states.
9. Chain Issen cannot revisit or select illegal targets unless its action explicitly permits it.
10. Restart clears combat state, targets, souls, style, attack instances, enemy tokens, and timers.

## 6. Feature test matrix requirement

Every feature spec includes a table with:

| Case ID | Layer | Setup | Action | Expected result | Automated/manual | Evidence |
|---|---|---|---|---|---|---|

Minimum cases:

- happy path;
- each meaningful boundary;
- invalid input/data;
- interruption;
- cleanup/reset;
- dependency interaction;
- known high-risk regression;
- performance or readability case when relevant.

## 7. Bug-fix policy

A reproducible bug requires:

1. a minimal reproduction or scenario definition;
2. a failing regression test when technically feasible;
3. root-cause explanation;
4. fix;
5. direct regression pass;
6. affected-suite pass;
7. updated evidence.

If a regression cannot be automated, document why and add a stable manual scenario.

## 8. Manual playtest protocol

A manual report records:

- feature and tested commit;
- tester/session;
- hardware, input device, display, and build;
- exact scenario and duration;
- tuning values relevant to the test;
- observations separated from interpretations;
- failures with reproduction steps;
- rating rubric defined by the feature, not ad hoc praise;
- decision and follow-up.

For A/B spikes, randomize or alternate order when practical and test identical scenarios. Do not choose based only on screenshots.

## 9. Camera and targeting tests

Required scenario families:

- one target in front/side/behind;
- two equidistant targets;
- three clustered targets;
- target entering/leaving view;
- occluded target;
- dead/disabled target;
- target crossing player direction rapidly;
- airborne target at minimum/maximum allowed height;
- arena edge and wall;
- keyboard/mouse versus gamepad intent.

Record target scores and camera framing, not only subjective outcome.

## 10. Hit tests

Required scenario families:

- stationary overlap;
- high-speed sweep across a thin hurtbox;
- multiple hurtboxes on one receiver;
- multiple receivers in one swing;
- attacker/target moving in same and opposite directions;
- target entering after active window;
- hitstop during active/recovery;
- new attack instance hitting the same receiver;
- declared multi-hit reset;
- receiver death/disable during query.

## 11. Issen tests

Required scenario families:

- before/inside/after True Issen window;
- neutral versus startup/active/recovery source states;
- attack mashing;
- Perfect Guard before/inside/after window;
- Deflect follow-up before/inside/after follow-up window;
- wrong facing/target;
- two simultaneous incoming threats;
- ineligible attack;
- hitstop input collection;
- Chain Issen with zero, one, many, invalid, dead, occluded-by-rule, and out-of-bounds targets;
- normal enemy versus elite outcome.

## 12. Style tests

Use event-sequence fixtures, including:

- varied competent route;
- repeated single move;
- passive waiting for Issen;
- damage taken;
- inactivity;
- target switching;
- soul absorption risk;
- run reset.

Expected score/rank and explanation must be deterministic.

## 13. Flaky-test policy

A flaky test is a blocking defect in the harness or production behavior.

- Do not simply rerun until green and mark PASS.
- Record the failure frequency and seed.
- Isolate nondeterministic clocks, ordering, physics, or scene cleanup.
- Fix or quarantine only with an issue, owner-visible rationale, and a replacement check.
- A quarantined mandatory acceptance test prevents feature PASS.

## 14. Performance evidence

P0 records reference hardware and the initial measurement method. P6 locks the slice threshold using representative worst-case evidence.

Reports should include:

- build type;
- resolution and renderer;
- hardware/driver/OS;
- average and percentile frame time where available;
- worst observed frame spikes;
- physics time;
- draw/object counts where useful;
- effects on/off comparison;
- scenario and duration.

Do not optimize speculative systems before measurement. Do not call a build performant based on average FPS alone.

## 15. Required local commands

Governance:

```bash
python scripts/validate_project.py --all
```

Full available checks:

```bash
python scripts/run_checks.py --all
```

P0-F04 will add the canonical Godot test command behind `run_checks.py`; agents must use the wrapper rather than inventing inconsistent commands.

## 16. Evidence and PASS

A green terminal without a committed report is not sufficient for a feature PASS. Evidence must identify the tested commit and live under `docs/evidence/`.

If implementation changes after evidence is recorded, the relevant tests and review are stale until rerun against the new commit.
