# Project Charter — ASH REQUIEM Combat Lab v1

**Goal lock ID:** `AR-CLV1`

**Status:** protected

**Owner:** repository owner

## 1. Product statement

ASH REQUIEM is a dark-fantasy 2.5D stylish action game. The first product milestone is not a full game. It is a narrowly scoped Combat Lab vertical slice that proves the combat identity before story, progression, content production, or commercial expansion begins.

The combat identity combines:

- **Bastion:** readable battlefield positioning, restrained isometric presentation, and immediate control.
- **Devil May Cry:** expressive offense, attack variation, launchers, aerial follow-ups, cancels, and style mastery.
- **Onimusha 3:** precise defensive timing, True Issen, Deflect Issen, Chain Issen, and deliberate soul absorption.

## 2. Immutable v1 goal

Build a **replayable 5–10 minute Windows Combat Lab vertical slice** where one playable character with one weapon fights two normal enemy archetypes and one elite across a three-wave arena encounter.

The slice must prove all of the following:

1. The player can understand and control a 2.5D battlefield with multiple enemies.
2. Ground combat is responsive, readable, and expressive rather than a single repeated attack.
3. A ground launcher can transition reliably into a bounded aerial combo and ground slam.
4. Dodge, guard, Perfect Guard, True Issen, Deflect Issen, and Chain Issen are distinct, intentional decisions.
5. Soul absorption creates a meaningful risk/reward pause instead of passive automatic collection.
6. Style rewards variety, precision, and avoiding damage; repetition is not optimal.
7. Combat behavior is deterministic enough to test and debug.
8. The Windows build meets the accepted performance and stability gate.

The exact wording above is mirrored by the governance validator. Changing it requires an accepted scope ADR and validator update.

## 3. Deliverable boundary

The v1 deliverable contains exactly this production scope unless an accepted ADR narrows it further:

### Player

- one playable character;
- one melee weapon;
- camera-relative locomotion;
- jump only if required by the accepted aerial-combat control design;
- dash/dodge;
- guard and Perfect Guard;
- a compact ground moveset;
- launcher, bounded aerial chain, and slam;
- True Issen, Deflect Issen, and Chain Issen;
- manual soul absorption;
- health, posture-related responses where applicable, and style feedback.

### Enemies

- one basic melee grunt;
- one contrasting normal enemy archetype chosen in P6;
- one elite variant with posture and non-lethal Issen interaction;
- attack telegraphs and bounded coordination suitable for multi-enemy readability.

### Encounter

- one Combat Lab arena;
- three designed waves;
- a restart loop;
- end-of-run results covering style, combo, Issen usage, damage, and clear time.

### Technical target

- Godot `4.7.2-stable` unless superseded through an accepted engine-upgrade ADR;
- GDScript;
- Forward+ renderer;
- Jolt physics;
- Windows-first build;
- 60 Hz gameplay/physics baseline;
- target 60 FPS at the reference test configuration recorded during P0;
- keyboard/mouse and standard gamepad support from the first production controller phase.

## 4. Explicit non-goals before P7 PASS

The following are prohibited scope expansion before the vertical-slice gate passes:

- open world or hub world;
- campaign structure, chapters, dialogue system, quests, cinematics, or lore production;
- loot rarity, randomized equipment, inventory management, crafting, shops, or economy;
- procedural levels, procedural encounters, or roguelite metaprogression;
- multiplayer, co-op, PvP, network code, or replay networking;
- mobile, console certification, or web export work;
- more than one playable character;
- more than one production weapon;
- weapon switching, stance switching, or a DMC-sized move library;
- skill trees, character levels, permanent statistics, or build theorycrafting;
- final art pipeline, final voice acting, final music, localization, or accessibility certification;
- boss production beyond the elite used to prove posture and Issen rules;
- generic engine, reusable combat SDK, marketplace plugin, or framework extraction.

A future idea belongs in `docs/BACKLOG.md`, not in active code.

## 5. Product principles

### 5.1 Combat first

No content system may outrank combat feel, clarity, timing reliability, or player control. A plain grey arena with excellent combat is a success. A beautiful level with weak combat is a failure.

### 5.2 Skill creates expression

The player should improve through timing, positioning, move choice, target choice, and enemy knowledge. Raw statistics must not be needed to make the prototype feel powerful.

### 5.3 Precision without passivity

Issen must be rewarding without turning the optimal strategy into waiting. Offensive play, defensive precision, and spatial control must all remain valid.

### 5.4 Readability before spectacle

Effects, camera motion, hitstop, trails, and sound amplify clear combat. They must not hide target state, enemy telegraphs, player position, or attack timing.

### 5.5 Prove before generalizing

Risky decisions are resolved through disposable spikes and ADRs. Production abstractions are introduced only after a behavior is proven and only as far as the current feature requires.

### 5.6 Evidence over confidence

No feature or phase passes on verbal confidence. Completion is based on acceptance criteria, test results, playtest evidence where required, and review evidence tied to a commit.

## 6. v1 success criteria

P7 may pass only when all phase gates and the final acceptance report confirm:

- a fresh player can complete the three-wave loop without developer intervention;
- the intended basic controls and key combat states are readable in play;
- ground combo, launcher, aerial follow-up, and slam succeed reliably under the defined regression scenario;
- True Issen and Deflect Issen do not trigger accidentally during ordinary attack mashing;
- Issen remains valuable but does not make normal combos pointless;
- target selection is stable in the defined multi-enemy layouts;
- one attack instance cannot damage a normal hurtbox twice unless that move is explicitly multi-hit;
- no reproducible stuck combat state remains;
- required automated tests and manual scenarios pass on the accepted build;
- no unresolved `BLOCKER` or `MAJOR` review findings remain;
- all imported third-party material has verified commercial-compatible provenance;
- the reference Windows build meets the performance gate defined in P0 and refined through evidence, not wishful targets;
- a full run takes approximately 5–10 minutes and supports immediate restart.

## 7. Failure conditions

The project is considered off-track when any of these occur:

- later-phase work starts before dependency gates pass;
- content volume grows while core one-hit feel or targeting remains unproven;
- unlicensed or non-commercial assets enter the repository;
- a combat rule exists only in code and is absent from the feature or gameplay contract;
- a feature is marked PASS without test and review evidence;
- spike code becomes an undeclared production dependency;
- broad refactors repeatedly occur without changing an active acceptance criterion;
- AI sessions cannot identify the current active feature and exact next gate.

When detected, stop feature development, return status to the last honest state, document the drift, and repair governance or implementation before proceeding.

## 8. Scope-change protocol

A protected goal or non-goal changes only through this sequence:

1. Create an ADR using `docs/templates/ADR.md`.
2. State the user problem, evidence, alternatives, tradeoffs, schedule impact, architecture impact, test impact, and rollback plan.
3. List every canonical file and feature affected.
4. Obtain explicit owner acceptance.
5. Update charter, gameplay contract, roadmap, feature catalog, status manifest, validator, and affected specs in one coherent change.
6. Run governance validation and a clean-context review.

An AI agent may propose this change. It may not approve it on the owner's behalf.

## 9. Scope unlock after P7

P7 PASS does not automatically authorize all backlog items. It authorizes a product-direction review. The owner then chooses one next milestone through an ADR, such as:

- broaden combat content;
- add a second weapon;
- build a narrative slice;
- replace placeholders with production art;
- prepare a public demo.

Until that ADR is accepted, the v1 scope remains locked.
