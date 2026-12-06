# Gated Roadmap — ASH REQUIEM Combat Lab v1

**Status:** protected

The roadmap is sequential. A later phase may be researched only when its current-phase feature explicitly requires it. Production implementation may not begin until the previous phase is `PASS`.

## Phase state model

A phase uses `PLANNED`, `READY`, `IN_PROGRESS`, `REVIEW`, `PASS`, `BLOCKED`, or `DEFERRED`.

A phase can become `PASS` only when:

- all non-deferred features in the phase are `PASS`;
- the phase gate report exists;
- the gate report identifies the exact verified commit;
- required automated checks pass;
- required manual scenarios pass;
- no unresolved `BLOCKER` or `MAJOR` review findings remain;
- `docs/PROJECT_STATUS.json` is updated and validates.

## P0 — Foundation and governance

### Objective

Create a clean, legally safe, testable Godot project and a process that future human and AI contributors cannot casually bypass.

### Features

- `P0-F01` Governance, goal lock, status model, hooks, and CI policy.
- `P0-F02` Clean Godot 4.7.2 project bootstrap.
- `P0-F03` Input, collision-layer, debug, and reference-hardware conventions.
- `P0-F04` Headless test harness and smoke tests.
- `P0-F05` Third-party provenance enforcement.
- `P0-F06` CI and Windows export smoke.

### Entry criteria

- Repository exists and is not a fork.
- Owner accepts the Combat Lab direction.

### Exit gate

- Project opens and imports without errors in the locked engine version.
- Headless project smoke passes.
- Test runner can return pass/fail to the shell.
- Keyboard input has validated bindings and stable device-neutral action names. ADR-0006 deferred controller proof from P0. P2-F01 passed functional keyboard/gamepad parity under ADR-0025. ADR-0026 requires physical Windows keyboard proof in P2-F02 and physical standard-gamepad proof on the packaged P7-F04 candidate before P7 PASS.
- Collision layers are documented and validated.
- A Windows development export launches.
- Hooks and CI run governance validation.
- No untracked third-party asset exists in the repository.

### Prohibited work

No production combat moves, enemies, style scoring, soul economy, story, or final assets.

---

## P1 — Risk spikes and binding decisions

### Objective

Resolve the expensive design and technical uncertainties before production architecture is committed.

### Features

- `P1-F01` Orthographic versus low-FOV perspective camera spike.
- `P1-F02` Manual direction, soft targeting, and hard-lock targeting spike.
- `P1-F03` One-hit-feel and swept-hit-detection spike.
- `P1-F04` True Issen and Deflect Issen input/timing spike.
- `P1-F05` Spike synthesis and binding ADRs.

### Entry criteria

- P0 is `PASS`.
- Primitive player, enemy, and arena assets are available under project ownership.
- Test and evidence capture works.

### Exit gate

Accepted ADRs choose:

- camera projection, pitch, rotation policy, and baseline framing;
- targeting intent model and hard-lock policy;
- authoritative combat clock, active-window mechanism, and swept-hit approach;
- Issen activation rules and initial timing range;
- production versus disposable parts of each spike.

The one-hit spike must prove no duplicate damage in its defined repeated scenario. Issen tests must prove that ordinary attack mashing does not generate unintended Issen.

### Prohibited work

No production combo framework, full moveset, style system, soul economy, or content build-out. Spike code must remain disposable and isolated under `spikes/`.

---

## P2 — Production combat core

### Objective

Build the smallest production architecture that implements the accepted P1 decisions and exposes enough state to test combat deterministically.

### Features

- `P2-F01` Timestamped player input collector and buffer.
- `P2-F02` Player motor and locomotion contract.
- `P2-F03` Production combat camera.
- `P2-F04` Production target selector.
- `P2-F05` `CombatAction` resource and data validation.
- `P2-F06` Action runner, authored transitions, and cancel windows.
- `P2-F07` Animation driver and normalized event windows.
- `P2-F08` Hitbox, hurtbox, hit payload, swept queries, and hit registry.
- `P2-F09` Local hitstop and combat clocks.
- `P2-F10` Combat debug overlay and telemetry.
- `P2-F11` Production-core automated test suite.

### Entry criteria

- P1 is `PASS`.
- Every P1 decision referenced by production code has an accepted ADR.

### Exit gate

- One production attack can be executed repeatedly against a dummy without duplicate-hit, stuck-state, or target-instability failures.
- Production code has no dependency on spike scenes or scripts.
- Combat timing remains materially consistent across the defined render-rate matrix.
- Input buffer, action phase, target, attack-instance ID, active windows, and hit registry are observable in debug mode.
- Core tests pass headlessly.

### Prohibited work

No complete combo, aerial route, Issen chain, soul system, style meter, or second enemy.

---

## P3 — Ground combat slice

### Objective

Prove that the ground game is already enjoyable and reliable before adding vertical complexity.

### Features

- `P3-F01` Light ground chain.
- `P3-F02` Heavy or delayed finisher branch.
- `P3-F03` Dash attack and approach behavior.
- `P3-F04` Dodge and invulnerability rules.
- `P3-F05` Guard and Perfect Guard foundation without Issen follow-up.
- `P3-F06` Basic melee grunt and bounded attack coordination.
- `P3-F07` Three-versus-one targeting and collision reliability.
- `P3-F08` Ground-combat tuning and playtest gate.

### Entry criteria

- P2 is `PASS`.
- Production action and hit systems are frozen except for evidence-driven corrections.

### Exit gate

- A player can fight three grunts for at least five minutes without a reproducible stuck state.
- Target selection remains stable in the catalogued layouts.
- Light chain, branch, dash attack, dodge, guard, and Perfect Guard have distinct purposes.
- Dodge and guard cannot cancel all commitments for free.
- Mash input, alternating input, and interruption regression scenarios pass.
- Playtest evidence says the ground game is worth continuing before aerial combat is added.

### Prohibited work

No launcher, aerial actions, Issen, soul absorption, style ranks, second normal enemy, or elite production.

---

## P4 — Aerial combat slice

### Objective

Add readable, bounded aerial expression without breaking the 2.5D camera, targeting, or enemy-state model.

### Features

- `P4-F01` Launcher and launch eligibility.
- `P4-F02` Aerial continuation actions.
- `P4-F03` Air finisher, ground slam, and landing recovery.
- `P4-F04` Juggle limits, decay, and anti-infinite rules.
- `P4-F05` Camera framing, ground shadow, and target-height readability.
- `P4-F06` Aerial-route reliability and playtest gate.

### Entry criteria

- P3 is `PASS`.
- Ground combat tests remain green.

### Exit gate

- Ground opener → launcher → aerial continuation → slam succeeds 20 consecutive times in the defined scenario.
- Player and target remain readable and within acceptable framing.
- Normal enemies cannot be juggled indefinitely.
- Elite-ineligible launch behavior is deterministic.
- Ground combat regressions remain green.

### Prohibited work

No Issen, souls, style rank, second normal enemy, or final presentation pass.

---

## P5 — Precision defense, posture, and souls

### Objective

Add the Onimusha-inspired identity without making normal offense irrelevant or causing accidental counters.

### Features

- `P5-F01` Enemy attack definitions and precision-window data.
- `P5-F02` True Issen.
- `P5-F03` Perfect Guard follow-up and Deflect Issen.
- `P5-F04` Chain Issen and target legality.
- `P5-F05` Elite posture and Issen interaction.
- `P5-F06` Soul spawn, manual absorption, interruption, and minimal use.
- `P5-F07` Precision-defense balance and accidental-trigger gate.

### Entry criteria

- P4 is `PASS`.
- Issen activation ADR from P1 remains valid or is formally superseded.

### Exit gate

- True and Deflect Issen are distinguishable in input, risk, and reward.
- Ordinary attack mashing does not trigger Issen in prohibited states.
- Chain Issen never selects illegal, occluded-by-rule, or out-of-bounds targets.
- Elite posture ensures Issen creates a punish rather than deleting the encounter.
- Manual absorption creates a measurable exposure or opportunity cost.
- Standard offense remains necessary and effective.

### Prohibited work

No full style system, second normal enemy, content expansion, permanent progression, or final art.

---

## P6 — Style, feedback, second enemy, and performance

### Objective

Reward expressive mastery, add contrasting encounter pressure, and polish feedback without masking mechanical defects.

### Features

- `P6-F01` Style event model and score calculation.
- `P6-F02` Repetition, inactivity, damage, and exploit decay.
- `P6-F03` Hit presentation: VFX, sound, camera impulse, rumble, and trails.
- `P6-F04` Second normal enemy archetype.
- `P6-F05` Readability, performance, and accessibility-minded options for the slice.
- `P6-F06` Full-combat tuning and regression gate.

### Entry criteria

- P5 is `PASS`.
- Mechanical behavior is correct with presentation effects disabled.

### Exit gate

- Repeated safe actions cannot optimally sustain high style.
- Issen contributes strongly without rewarding passive waiting.
- Effects preserve telegraph and target readability.
- The second enemy creates a new spatial decision rather than duplicating the grunt.
- The accepted reference build meets its frame-time and stability gate.
- Full regression suite remains green with presentation enabled and disabled.

### Prohibited work

No story campaign, progression system, second weapon, boss production, or final-content expansion.

---

## P7 — Combat Lab vertical slice

### Objective

Assemble, validate, and accept the complete v1 deliverable.

### Features

- `P7-F01` Combat Lab arena and wave director.
- `P7-F02` Three-wave encounter composition.
- `P7-F03` Results screen and immediate restart loop.
- `P7-F04` Windows build, settings, and packaging.
- `P7-F05` Final QA, soak, regression, and performance verification.
- `P7-F06` Owner acceptance and post-v1 scope decision.

### Entry criteria

- P6 is `PASS`.
- Every production feature has current evidence.

### Exit gate

- Complete three-wave run lasts approximately 5–10 minutes.
- A fresh player can complete the loop without developer intervention.
- Results report highest style, max combo, True/Deflect/Chain Issen, damage taken, and clear time.
- Immediate restart works without stale state.
- Windows package launches on the accepted clean test environment.
- No unresolved `BLOCKER` or `MAJOR` findings remain.
- Final provenance scan passes.
- Owner explicitly accepts or rejects `AR-CLV1`.

### After P7

P7 PASS authorizes a direction review, not automatic backlog implementation. The next milestone requires a new accepted ADR.

## Gate failure behavior

When a gate fails:

1. keep the phase in `IN_PROGRESS` or `REVIEW`;
2. classify the failure;
3. return the responsible feature to `FIXING`;
4. add a regression test when technically feasible;
5. fix and rerun all affected tests;
6. issue a new gate report tied to the new commit;
7. never weaken the criterion solely to obtain PASS.
