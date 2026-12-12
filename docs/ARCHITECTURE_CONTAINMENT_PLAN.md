# ASH REQUIEM — Architecture Containment Plan

Status: **REVISED PLAN EXECUTED 2026-12-13** (see Outcome at the end)  
Date: 2026-12-13  
Baseline inspected: `main@7de0a2c424344e3091ac837d59b58c00bc4e6232`  
Planning branch: `refactor/architecture-hardening-v2`

## Purpose

ASH REQUIEM has reached the point where feature growth is faster than the maintenance of module boundaries, test taxonomy, documentation and agent context. The codebase is not considered broken or spaghetti, and the combat core is still protected by substantial deterministic and smoke coverage. The immediate problem is containment: keeping future feature work safe, reviewable and understandable for Codex, Claude Code and human maintainers.

This document is the current decision plan. It does not authorize implementation by itself.

`docs/ARCHITECTURE_HARDENING_V2_PLAN.md` remains the historical record of the earlier extraction work and its parity evidence. This file owns the next decisions after the 2026-12-13 growth review. When the two documents disagree about future work, this document wins; historical evidence in the V2 plan remains valid.

## Review contract

The first pass is review-only. The reviewer must inspect current `main`, challenge this plan and update the plan before any production refactor begins.

The reviewer must:

1. Re-run the architecture inventory against current `HEAD`.
2. Verify the stated hotspots and dependency direction from source, not from this document alone.
3. Check whether the proposed order minimizes behavior risk and cross-agent merge conflicts.
4. Identify missing parity, smoke, visual or fixture coverage.
5. Return one of: `APPROVE`, `APPROVE WITH CHANGES`, or `REJECT`.
6. If changes are needed, edit this plan only during the review pass. Do not change gameplay, presentation, tests, CI or governance files in the same pass.

The reviewer must not start implementation merely because a section is detailed enough to execute.

## Goals

- Preserve combat behavior, timing, hit identity, hitboxes, signal order and replay determinism.
- Reduce the amount of unrelated source an agent must read for one task.
- Reduce ownership overlap in presentation, UI and procedural-content files.
- Make project status, agent rules and CI behavior internally consistent.
- Shorten blocking feedback time without deleting meaningful coverage.
- Establish measurable growth guardrails that are ratchets, not arbitrary rewrite triggers.
- Keep future character, weapon, enemy, menu, tutorial, progression and art work parallelizable.

## Non-goals

- No gameplay redesign or balance pass.
- No hit timing, hitbox, physics cadence or input semantics changes.
- No engine migration.
- No generic framework rewrite.
- No new service locator or broad autoload architecture.
- No speculative enemy base-class hierarchy.
- No splitting `player.gd` merely to reduce line count.
- No asset-style replacement or final-art decision.
- No deletion of tests solely to make CI faster.
- No mixed refactor-and-feature commits.

## Current evidence to re-verify

The 2026-12-13 scan reported the following approximate state:

- `game/`: 167 production GDScript files.
- `tests/`: 170 GDScript files.
- `spikes/`: 10 GDScript files.
- 21 GDScript files larger than 20 KB.
- The largest current hotspots include:
  - `game/characters/models/quaternius_armor/armor_kit.gd`
  - `tests/tools/authoring/weapon_content_authoring.gd`
  - `game/player/player.gd`
  - `game/env/arena_environment.gd`
  - `game/ui/playtest_hud.gd`
  - `game/ui/skill_tree/skill_tree_screen.gd`
- The existing architecture branch was an ancestor of `main`, with no divergence, before this plan was added.
- The current CI workflow installs Godot and runs status validation plus the full unit/smoke runner in one sequential job with a 30-minute timeout.
- The latest observed successful CI run used roughly half of that timeout budget.
- The project currently has one autoload, so global service growth is not yet the primary problem.

These numbers are evidence, not permanent thresholds. The first reviewer must regenerate them and record corrections in the review notes section of this file.

## Current strengths to preserve

- `CombatAction`, `ActionRunner`, hit identity, targeting and presentation boundaries are documented and tested.
- The previous Player extractions have replay, trace, parity-fuzz and focused smoke evidence.
- Presentation is not supposed to decide damage or combat outcomes.
- The codebase already contains an architecture inventory tool: `scripts/inspect_architecture.py`.
- Production code has not collapsed into a large autoload/service-locator graph.
- Enemy presentation extraction has already started.
- The large test suite is a safety asset; the problem is classification and execution structure, not the existence of tests.

## Risk summary

| Area | Priority | Main risk |
| --- | --- | --- |
| Governance and agent context | P0 | Agents follow contradictory source-of-truth and push/lane rules |
| Project status validation | P0 | Invalid or misleading planning state passes validation |
| CI and test taxonomy | P0 | Feedback time and flaky visual checks grow with every feature |
| Procedural armor and environment | P1 | High-conflict monoliths with many unrelated reasons to change |
| UI controllers and widgets | P1 | Layout, rendering and domain/controller behavior change together |
| Player boundary cleanup | P1 | Extracted modules still reach through untyped owner state |
| Authoring tools | P2 | Large files are difficult to extend but have lower runtime blast radius |
| Enemy architecture | P2 | Premature abstraction could be riskier than current duplication |
| Combat core | Protect | No evidence that a rewrite is justified |

# Execution plan

## Stage 0 — Independent review and refreshed baseline

This stage changes this document only.

### Required inspection

Run at minimum:

```bash
python scripts/inspect_architecture.py --ref HEAD --summary
python scripts/validate_project.py
python scripts/run_smokes.py
```

Also inspect:

- `AGENTS.md`
- `CLAUDE.md`
- `docs/PROJECT_CHARTER.md`
- `docs/ARCHITECTURE.md`
- `docs/PROJECT_STATUS.json`
- `scripts/validate_project.py`
- `scripts/run_smokes.py`
- `.github/workflows/ci.yml`
- the hotspot files named above
- the current public and compatibility surface of `game/player/player.gd`
- the owner access performed by `game/player/player_weapons.gd`

### Review output

The reviewer adds a section under **Review notes** containing:

- corrected inventory numbers;
- any missing hotspot;
- dependency or ownership mistakes in this plan;
- proposed changes to stage order;
- tests that are missing for a planned seam;
- an explicit verdict.

### Exit criteria

- The plan has an explicit verdict.
- Every correction is reflected in the plan, not only in chat.
- No implementation file changed in the review commit.

## Stage 1 — Restore one reliable source of truth

This is the first implementation stage because agent mistakes caused by contradictory instructions have a larger blast radius than any one oversized script.

### Files in scope

- `AGENTS.md`
- `CLAUDE.md`
- `docs/PROJECT_STATUS.json`
- `scripts/validate_project.py`
- documentation directly required to define precedence

### Known inconsistencies to resolve

1. `AGENTS.md` currently says direct pushes to `main` are fine and also says nobody pushes and the owner pushes.
2. `AGENTS.md` describes up to four parallel lanes while `scripts/validate_project.py` enforces a cap of three.
3. `docs/PROJECT_STATUS.json` names `P3-F08` as active while that feature is `PLANNED`.
4. Many features and phases are marked `IN_PROGRESS`, but the active-feature model does not represent that state coherently.
5. The charter/non-goal wording no longer describes all owner-approved work that already exists, including progression, tutorial and substantial presentation tooling.

### Required decisions

The reviewer must choose and document one status model:

- **Single active phase model:** `active_features` must belong to `active_phase`, and only those features may be `IN_PROGRESS`; or
- **Cross-phase lane model:** active work may span phases, and the validator must stop requiring all active features to share one phase prefix.

Do not retain a hybrid where the JSON implies one model and the validator enforces another.

The reviewer must also choose one publishing rule:

- agents may push under defined conditions; or
- agents never push and only the owner publishes.

There must be one rule, not two context-dependent statements without an explicit discriminator.

### Acceptance criteria

- A fresh Claude or Codex session can identify the canonical documents and branch/push rule without interpreting a contradiction.
- The lane cap is identical in prose and validator behavior.
- An active feature with an invalid state fails validation.
- The selected active-work model is enforced by tests or fixtures for the validator.
- Existing owner-approved systems are not accidentally declared forbidden by stale non-goal language.
- No gameplay or presentation source changes.

## Stage 2 — Add architecture growth ratchets

The purpose is to detect harmful growth early, not to punish existing hotspots or force line-count refactors.

### Proposed mechanism

Extend `scripts/inspect_architecture.py` or add one small companion checker. Store a reviewed baseline/allowlist in a compact machine-readable file. CI should compare the current tree with that baseline and report deltas.

### Initial policy for review

The exact numbers may be adjusted by the reviewer, but the first proposal is:

- New production GDScript above 500 physical lines or 20 KB: warning and architecture review.
- New production GDScript above 700 physical lines or 30 KB: fail unless explicitly allowlisted with a reason and owner.
- Existing allowlisted hotspots: no growth above the larger of 10 percent or 100 physical lines without updating the architecture note.
- Production source depending on `tests/` or `spikes/`: fail.
- New autoload: fail unless an ADR explains lifecycle, ownership and why dependency injection is insufficient.
- New untyped owner back-reference or dynamic state reach-through in production: report and require explicit review.
- Growth in compatibility proxies: report as migration debt.
- Report runtime/dynamic call sites separately from static dependencies.
- Report the largest growth deltas, not only the largest files.

### Important constraints

- Existing large files are grandfathered initially; they are not automatic failures.
- A small file with bad ownership is not considered healthy merely because it passes a size limit.
- Generated imports, third-party assets and evidence archives must not distort production thresholds.
- Tests, authoring tools, runtime code and spikes need separate categories and limits.

### Acceptance criteria

- The checker produces stable output on the same commit.
- A fixture proves each blocking rule.
- Existing `main` passes through a documented baseline/allowlist rather than through disabled checks.
- CI output names the file, metric, delta and remediation path.
- No production behavior changes.

## Stage 3 — Split test execution by purpose

The suite is large enough that one sequential job is becoming a scaling problem. Keep the coverage; separate the feedback paths.

### Target taxonomy

1. **Static and governance — blocking, fastest**
   - project/status validation;
   - architecture ratchet;
   - license/policy checks that do not need Godot.

2. **Core deterministic — blocking**
   - action runner;
   - input and motor contracts;
   - hit identity and receiver behavior;
   - targeting;
   - guard, dodge and Issen;
   - replay/parity traces required for combat correctness.

3. **Domain smoke — blocking, parallel shards**
   - Player and weapons;
   - enemies and arena;
   - UI and progression;
   - tutorial and flow.

4. **Visual, pose and capture — non-blocking on ordinary code PRs unless touched**
   - rig pose and hand placement;
   - render/capture checks;
   - screenshot or presentation regressions;
   - renderer-sensitive FPS checks.

The full suite remains available for scheduled/nightly runs and release gates.

### Implementation constraints

- Do not classify a deterministic gameplay assertion as visual merely because it launches a scene.
- Do not make a known visual failure disappear by moving it to non-blocking; track it explicitly.
- Prefer a manifest or metadata-based grouping over duplicated hard-coded lists in workflow YAML.
- Cache or reuse the Godot download only after confirming cache correctness.
- Preserve one command that runs the entire local suite.

### Acceptance criteria

- Pull-request blocking jobs run in parallel where safe.
- A failure clearly identifies its taxonomy and shard.
- The full suite still runs from one documented local command.
- Visual checks have an explicit trigger policy and do not silently stop running.
- Measured blocking feedback time improves without reducing deterministic coverage.

## Stage 4 — Decompose presentation hotspots by stable responsibility

Each subsection is an independent slice. Do not combine them into one large refactor PR.

### Stage 4A — Procedural armor

Current hotspot:

- `game/characters/models/quaternius_armor/armor_kit.gd`

Current responsibilities appear to include catalog/variant selection, bone mapping, material construction, procedural geometry, attachment, body masking, fit/cache behavior and visual adjustments.

Proposed destination, subject to reviewer correction:

```text
game/characters/models/quaternius_armor/
├── armor_kit.gd                 # thin compatibility facade/orchestrator
├── armor_catalog.gd             # definitions and variant lookup
├── armor_material_factory.gd    # material/shader setup
├── armor_geometry.gd            # shared geometry helpers
├── armor_body_mask.gd           # body visibility/masking rules
└── armor_piece_builders/        # piece-specific construction
```

Requirements:

- Preserve the public `armor_kit.gd` entry points during migration.
- Preserve resource paths, scene node names and deterministic output where tests depend on them.
- Move one responsibility per commit.
- Do not redesign the armor look during structural extraction.
- Add a focused fixture for any seam that current smoke coverage does not isolate.

Acceptance:

- Existing armor, readability, character-select and capture checks remain equivalent.
- No consumer needs to know which builder owns a piece.
- `armor_kit.gd` becomes orchestration rather than a second copy of moved logic.

### Stage 4B — Arena environment

Current hotspot:

- `game/env/arena_environment.gd`

Proposed destination:

```text
game/env/
├── arena_environment.gd         # thin orchestration and compatibility surface
├── arena_environment_profile.gd # typed configuration or Resource
├── arena_lighting_builder.gd
├── arena_architecture_builder.gd
├── arena_dressing_builder.gd
└── arena_weather_builder.gd
```

Requirements:

- Preserve deterministic seeds and generation order.
- Preserve node paths used by camera, gameplay and tests.
- Separate configuration from construction before introducing new environment features.
- Do not tune lighting, fog, geometry or performance in the extraction commits.

Acceptance:

- Arena look/capture checks are equivalent within documented renderer tolerance.
- Gameplay collision and navigation-relevant output are unchanged.
- A future weather or dressing task can avoid reading lighting and architecture builders.

### Stage 4C — UI scene/controller boundaries

Current hotspots:

- `game/ui/playtest_hud.gd`
- `game/ui/skill_tree/skill_tree_screen.gd`

Direction:

- Move stable layout to `.tscn` scenes.
- Give reusable widgets their own scene/script pair.
- Keep screen controllers responsible for data binding, navigation and signals.
- Keep progression/domain code independent of concrete node-tree layout.

Requirements:

- Preserve input navigation, focus behavior, pause semantics and public signals.
- Extract one widget or panel at a time.
- Avoid a generic UI framework.

Acceptance:

- Existing HUD, pause, redraw, skill-tree and progression smokes pass.
- Layout-only changes no longer require editing domain/controller logic.
- Domain tests can exercise progression without constructing the full screen.

### Stage 4D — Weapon authoring tool

Current hotspot:

- `tests/tools/authoring/weapon_content_authoring.gd`

Direction:

- Split shared authoring helpers from weapon-specific generation.
- Keep generated content deterministic.
- Treat this as lower priority than runtime presentation because its blast radius is primarily tooling.

Acceptance:

- Generated output and resource paths remain equivalent.
- Adding one weapon does not require editing unrelated weapon builders.

## Stage 5 — Close Player boundaries without another state-machine split

The previous hardening work already extracted targeting, dodge economy, guard, Chain Issen bookkeeping and weapon control. The remaining `player.gd` behavior is heavily tick-ordered and shares dodge, guard, Issen, hitstun, zip and runner state.

### Decision

Do not split the remaining state machine merely to reduce file size. The next Player work is boundary cleanup.

### Work items

1. Inventory all compatibility properties and their callers.
2. Migrate tests and production callers away from proxies that no longer serve a real compatibility need.
3. Replace or narrow the untyped owner reach-through used by `player_weapons.gd`.
4. Prefer a small explicit context, typed owner reference where valid, immutable snapshots and/or `Callable` hooks over arbitrary private-field access.
5. Keep state ownership singular; do not mirror mutable state in both Player and a module.
6. Preserve the exact tick positions of input consumption, switch buffering, charge stepping, signal emission and action-runner interaction.

The reviewer must choose the smallest safe host contract. GDScript does not require an elaborate interface layer; a minimal concrete type or explicit callback bundle may be safer than a generic abstraction.

### Required evidence

At minimum, use the existing relevant evidence from the V2 work and re-pin it to current `main`:

- parity fuzz on the documented seeds;
- targeting and aim traces;
- guard/dodge/Issen traces;
- weapon-switch and charge smokes;
- deterministic replay comparison;
- focused compatibility tests for every removed proxy.

### Acceptance criteria

- No increase in dynamic private-field reach-through.
- Removed proxies have no remaining caller.
- Signal order, tick order and replay output remain equivalent.
- `player.gd` remains the clear composition root and state-machine owner.
- No new global service or duplicate mutable state.

## Stage 6 — Enemy refactor only on evidence

Do not start with a generic enemy framework.

Enemy work becomes active only when at least one trigger is observed:

- a feature requires the same coordinated edit in grunt, elite and caster;
- lifecycle, pooling reset or token-release behavior is duplicated and drifting;
- a file grows substantially after another content wave;
- presentation logic again moves back into decision/motor code;
- a failing test exposes inconsistent shared semantics.

When triggered:

- extract only the proven common seam;
- preserve pool reset and attack-token release order;
- keep tuning typed only where semantics are already shared;
- avoid inheritance introduced solely to remove similar-looking lines.

## Stage 7 — Documentation closeout

After each accepted slice:

- update `game/README.md` only where ownership or extension paths changed;
- update `docs/ARCHITECTURE.md` only for durable architectural rules;
- record test commands and evidence in the relevant plan/handoff, not as duplicated prose in many files;
- remove completed compatibility notes when the compatibility surface is actually gone.

# Cross-cutting implementation rules

## Slice size

- One responsibility per commit.
- One hotspot family per PR unless the owner explicitly requests otherwise.
- No opportunistic formatting of unrelated files.
- No feature, tuning or visual polish mixed with structural movement.

## Branching

- Rebase or merge current `main` into the refactor branch before each slice according to the final governance rule.
- Use a fresh lane branch for parallel work.
- Never merge a stale architecture branch over newer feature work.
- The orchestrator resolves ownership before spawning parallel agents.

## Behavior preservation

The following are locked unless a separate owner-approved feature changes them:

- physics tick rate and ordering;
- combat timing;
- hitbox and hurtbox meaning;
- hit identity;
- signal order where consumers observe it;
- input edge consumption;
- pooling reset semantics;
- deterministic seeds and replay normalization rules;
- resource paths and scene node paths used as public integration surfaces.

## Rollback

Every extraction commit must be independently revertible. A failed slice is reverted rather than repaired through unrelated follow-up refactors.

## Agent handoff

Every implementation handoff states:

- exact baseline SHA;
- files changed;
- responsibility moved;
- API kept or removed;
- tests run and results;
- known risk or unresolved question;
- next allowed slice.

# Proposed implementation order

After approval:

1. Stage 1 — source-of-truth and semantic status validation.
2. Stage 2 — architecture measurement and ratchet.
3. Stage 3 — CI/test taxonomy and parallel blocking lanes.
4. Stage 4A — procedural armor.
5. Stage 4B — arena environment.
6. Stage 4C — HUD and skill-tree UI boundaries.
7. Stage 5 — Player host contract and compatibility cleanup.
8. Stage 4D — weapon authoring tool.
9. Stage 6 — enemy work only if a trigger exists.
10. Stage 7 — documentation closeout continuously after each slice.

Stages 2 and 3 may be planned in parallel after Stage 1, but their implementation branches must own disjoint files. Runtime hotspot work should not begin until the refreshed baseline and CI grouping are agreed, so failures can be attributed correctly.

# Stop conditions

Pause the current slice and report instead of expanding scope when:

- baseline and candidate fail different tests before the intended change is applied;
- a proposed seam requires changing combat timing or hit semantics;
- a compatibility proxy has unknown external callers;
- a scene or resource path is treated as public but lacks a migration plan;
- visual equivalence cannot be evaluated in the current renderer environment;
- the branch contains unrelated feature commits;
- the extraction requires duplicate mutable state to stay compatible;
- the plan and current source disagree materially.

# Definition of done

This containment program is complete when:

- governance and validator rules agree;
- architecture growth is measured and ratcheted in CI;
- blocking CI is classified and parallelized without losing deterministic coverage;
- armor and environment orchestration files no longer own unrelated construction details;
- UI layout/widgets are separated from screen/domain control at the identified hotspots;
- Player modules use an explicit narrow host contract and obsolete proxies are removed;
- future feature agents can locate ownership and targeted tests without reading unrelated large modules;
- full replay/smoke/release evidence remains green;
- no behavior or visual redesign was smuggled into structural commits.

# Reviewer questions

The reviewer must answer these explicitly:

1. Are the inventory numbers and hotspot ranking still correct on current `main`?
2. Is governance/status inconsistency truly the highest-priority risk?
3. Should the project use a single-active-phase or cross-phase-lane status model?
4. Are the proposed architecture thresholds useful, too strict or too weak?
5. Can the CI suite be split by the proposed taxonomy without hiding deterministic failures?
6. Is armor before environment the correct runtime extraction order?
7. Which UI widget is the safest first extraction?
8. What is the smallest safe host contract for `player_weapons.gd`?
9. Is any further `player.gd` extraction justified by a real ownership seam?
10. Does current enemy duplication meet any Stage 6 trigger?
11. Which proposed acceptance criterion lacks an executable test today?
12. What part of this plan should be removed because it is speculative?

# Suggested Claude review prompt

```text
Review docs/ARCHITECTURE_CONTAINMENT_PLAN.md against the current ASH REQUIEM main branch.
This is a review-only pass: do not implement production, test, CI or governance changes.
Re-run the architecture inventory, inspect the named hotspots and current agent/status/CI rules,
challenge the stage order and thresholds, identify missing evidence, then update only the plan's
Review notes section with corrections and an APPROVE / APPROVE WITH CHANGES / REJECT verdict.
Use current source as truth; do not trust the plan's measurements without verification.
```

# Review notes

## Review 2026-12-13 (orchestrator + independent advisor), baseline `main@38b523a`

**Verdict: APPROVE WITH CHANGES.** The goals, non-goals, behaviour locks, stop conditions and slice rules above stay. The plan measured the wrong thing: file size. The metric that matters for extension is **how many files outside an entity's own folder must change to add one character, weapon, skill or animation**. Where this note and the stages above disagree, the **Revised plan** below wins.

### Corrected inventory

- `game/` 28.8k GDScript LOC, `tests/` 27.2k (about 7k of that is tooling in `tests/tools`), `spikes/` 3.6k.
- `run_smokes.py` runs 85 jobs (test_runner plus 84 `*_smoke.gd`), sequentially.
- `run_smokes.py` launches Godot without `--fixed-fps`. Every job shares one `user://`, and `IsolatedUserConfig` does not redirect `skills.cfg`. Parallel runs are unsafe until both are fixed.
- Smoke helpers are re-declared per file (`_check` in 92 files, `_frames` 57, `_key` 38, `_tap` 18). They come in several variants, so this is consolidation work, not pure de-duplication.
- `AshElite extends AshGrunt`, so the duplication between those two is overrides, not copies. The real copies are between grunt and caster:
  - `_face`, `_move_clamped` and `_tick_death` are the same apart from const vs `tuning.` values.
  - `_separation` differs on purpose: grunt filters `is AshGrunt` plus DEAD, caster filters `AshTargetCandidate.alive`. Do not merge it.
- `player.gd` has 15 compatibility proxy vars, and some of them still have test callers.
- `player_weapons.gd` touches about 15 Player privates.
- Governance contradictions are confirmed:
  - `AGENTS.md:29` ("direct pushes are fine") conflicts with `AGENTS.md:37` ("nobody pushes").
  - `validate_project.py` sets `LANE_CAP = 3`, while AGENTS.md says 4.
  - `active_features` names `P3-F08`, which is `PLANNED`.

### Extension cost today

| Entity | Pattern present | Edits outside its own folder to add one |
| --- | --- | --- |
| Character | `CharacterDef` + `CharacterKit` + `CharacterRegistry.DEFS` | 1 registry line. A new **body family** also needs `skin_registry.gd` (`is SuperheroCharacterModel` branches) |
| Weapon | `WeaponDef`, `WeaponRig`, `WeaponRegistry` | Registry plus about 10 hard-codes: `guard_poses.gd:9-15`, `guard_presenter.gd:111,154` (`is BowRig`/`is WhipRig`), `skeletal_animator.gd:199` (`== &"bow"`), `superhero_animator.gd:38` (`LIGHTS_BY_WEAPON`), `EnemyStatus.PROFILES` rows, `preview_kit.gd:18` |
| Skill (stat) | `SkillNode` + `SkillEffect` resolved by `SkillApplier` | none, which is good |
| Skill (behaviour) | none | direct edits in Player, aerial, soul director and others (8 files read `SkillRuntime`/`SkillTreeFlags`) |
| Animation | animator per body family | the animator script, because the weapon→clip maps live in code |

### Rejected or deferred from the original stages

- Armor tables to `.tres` (Stage 4A as data): **rejected**.
  - The `PIECES` rows are positional arrays tied to `_build_piece`, so they would become untyped and lose their comments.
  - The repo already treats code as the source for generated content (weapon `.tres` files come from `weapon_content_authoring.gd`).
- UI layout to `.tscn` (Stage 4C): **rejected for now**. Smokes construct the screens with `.new()` and call their privates, and agents edit `.tscn` less reliably. Repeated layout code goes into `AshUiTheme` builders when someone touches it.
- Architecture ratchet (Stage 2) and CI taxonomy (Stage 3): **deferred**. Parallelising the runner comes first; CI shards only if one job still exceeds about 15 minutes.
- Player host context and proxy cleanup (Stage 5): **deferred**. It is the highest risk to hit identity and does not help extension.
- A standalone lane for dynamic calls: **dropped**. Type them when a file is touched anyway.

## Revised plan: one extension pattern for every entity

**Def (typed Resource, `.tres`) + Registry (explicit, ordered list) + optional behaviour script.** Characters already follow it; weapons, animation, skills and enemies are brought to the same shape. Constraints:

- Registries stay explicit lists, not directory scans, so order is deterministic and export-safe.
- No `Entity` base class, no event bus, no generic framework.
- A new seam is added only where at least two current callers need it.

| Lane | Goal | Owns (exclusive) | Proof |
| --- | --- | --- | --- |
| **A, test infra** | A safe parallel runner (`--fixed-fps 60`, one `user://` per job, `--jobs N`) and a `SmokeBase` harness. Existing smokes migrate only when touched, plus 2 pilot smokes | `scripts/run_smokes.py`, `tests/playtest/support/**`, `chain_issen_smoke.gd`, `target_lock_smoke.gd`, `.github/workflows/ci.yml` | Full suite: same pass/fail set as the baseline, serial and with `--jobs` |
| **B, weapon + animation data** | Move every weapon hard-code into weapon data: guard pose, rig capability flags, weapon→clip maps (an anim set per body family only if two families need it), posture/status profile. The generator stays the source of truth and emits the new fields | `game/weapons/**`, `game/animation/guard_poses.gd`, `guard_presenter.gd`, `game/characters/models/*_animator.gd`, `game/combat/status/enemy_status.gd`, `game/characters/ui/preview_kit.gd`, `tests/tools/authoring/weapon_content_authoring.gd`, weapon/bow/guard/anim smokes | No weapon id literal or rig-type check outside `game/weapons/`. Hit and replay traces unchanged |
| **C, governance + cruft + BodyDef** | One push rule (the owner pushes). Validator lane cap 4 and a cross-phase lane status model. Archive `spikes/` (git tag) and fold `tests/p0_f03` into `tests/integration`. V2 plan becomes the decision log. HTML mockups move to `docs/wiki/`. A body family declares its own skin hooks so `skin_registry` loses its `is Superhero…` branches | `AGENTS.md`, `docs/**` except this file, `scripts/validate_project.py`, `scripts/inspect_architecture.py`, `spikes/`, `tests/p0_f03/`, `game/characters/skins/**`, `game/characters/models/*_character_model.gd` | Validator fixtures; character/skin smokes |
| **D, enemies** | `GruntTuning` Resource to match caster. A shared `EnemyMotion` component (`_face`, `_move_clamped`, `_tick_death`, hp bar). Both `_separation` filters kept exactly | `game/enemy/**` | enemy_grunt/elite/caster/pool/encounter smokes; enemy parity trace unchanged |
| **E, skill hooks** (after a lane frees a slot) | A `SkillHook` seam, only for behaviour skills that already exist. Called at fixed tick positions, so replay is unchanged | `game/progression/**`, the Player/aerial/soul call sites it replaces | skill_tree smokes; replay/parity traces unchanged |

After the lanes:
1. An integrator merges A–E on one integration branch and runs validate, the full suite and the build, then diffs against the baseline (`.agent-work/refactor/baseline_38b523a.txt`).
2. The orchestrator reviews (`ash-review`), commits to `main`, adds the add-a-weapon/fighter/skill/animation/enemy checklist to `game/README.md`, and removes every worktree and lane branch.

## Outcome 2026-12-13

Lanes A–D merged as `674e34f`..`4cb9c00`.
- **Integration results:**
  - Full suite 86/86 (serial 266s; `--jobs 4` 114s and 153s).
  - Refactor/arena/replay and enemy parity traces byte-identical.
  - Windows build OK.
- **Lane E (SkillHook):** not built. The inventory found no behaviour skill; all skill effects are data resolved once by `SkillApplier`. Revisit with the first real behaviour skill.
- **Still deferred:** Player host context and proxy cleanup (Stage 5), architecture ratchet (Stage 2), CI shards (Stage 3; CI can add `--jobs`), armor builder split (Stage 4A, code-only).
- **Known follow-ups:**
  - `AshGrunt.ATTACK_RANGE`/`YANK_DISTANCE` are still consts, because two smokes read them.
  - `audio_smoke` and `character_smoke` run without `--fixed-fps` (wall-clock) via `WALL_CLOCK_SMOKES`.
