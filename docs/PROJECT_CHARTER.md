# Project Charter — ASH REQUIEM Combat Lab v1

**Goal lock ID:** `AR-CLV1`  
**Status:** protected  
**Owner:** repository owner

## Product statement

ASH REQUIEM is a dark-fantasy 2.5D stylish-action game. The first milestone is not a full game; it is a narrow Combat Lab vertical slice that proves the combat identity before story, progression, content production, or commercial expansion.

The combat identity combines:

- **Bastion:** readable battlefield positioning, restrained isometric presentation, and immediate control.
- **Devil May Cry:** expressive offense, attack variation, launchers, aerial follow-ups, authored cancels, and style mastery.
- **Onimusha 3:** precise defensive timing, True Issen, Deflect Issen, Chain Issen, and deliberate soul absorption.

## Exact machine-locked v1 goal

The following statement is mirrored exactly by `scripts/governance_config.py` and `docs/PROJECT_STATUS.json`:

> Build a replayable 5–10 minute Windows Combat Lab vertical slice where one playable character with one weapon fights two normal enemy archetypes and one elite across a three-wave arena encounter, proving readable 2.5D spatial combat, expressive ground/aerial offense, precision Issen defense, risky manual soul absorption, style mastery, and deterministic behavior.

Changing this statement requires a new owner-accepted scope ADR, synchronized charter/status/validator updates, tests, and clean-context review.

## Deliverable boundary

### Player

- one playable character;
- one production melee weapon;
- camera-relative locomotion;
- dash/dodge;
- guard and Perfect Guard;
- a compact ground moveset;
- launcher, bounded aerial chain, and slam;
- True Issen, Deflect Issen, and Chain Issen;
- manual soul absorption;
- health, posture-related reactions where applicable, and style feedback.

### Enemies

- one basic melee grunt;
- one contrasting normal archetype chosen in P6;
- one elite variant with posture and non-lethal Issen interaction;
- readable telegraphs and bounded multi-enemy coordination.

### Encounter

- one Combat Lab arena;
- three authored waves;
- an immediate restart loop;
- end-of-run results covering style, combo, Issen use, damage, and clear time.

### Technical target

- Godot `4.7.2-stable` unless superseded by an accepted engine ADR;
- GDScript;
- Forward+ renderer;
- Jolt physics;
- Windows-first;
- 60 Hz gameplay/physics baseline;
- target 60 FPS on the reference configuration recorded in P0;
- keyboard/mouse and standard gamepad support from the first production-controller phase.

## Explicit non-goals before P7 PASS

- open world, hub world, campaign, quests, dialogue, cinematics, or lore production (exception by the owner: the Veyr chapter, and the Garden up to the Kagari stage, [ADR-0028](adr/0028-campaign-to-the-kagari-stage.md));
- loot rarity, inventory, crafting, shops, economy, permanent progression, or skill trees;
- procedural runs or roguelite metaprogression;
- multiplayer, network code, replay networking, co-op, or PvP;
- mobile, web, console certification, or speculative ports;
- more than one playable character or one production weapon;
- weapon/style switching or a DMC-sized move library;
- boss production beyond the elite proof case;
- final art, voice acting, final music, localization, or certification work;
- generic engine, reusable combat SDK, marketplace plugin, or framework extraction.

Future ideas belong in `docs/BACKLOG.md` until an owner-accepted post-P7 milestone ADR unlocks them.

## Product principles

1. **Combat first:** a grey arena with excellent combat succeeds; a beautiful level with weak combat fails.
2. **Skill creates expression:** mastery comes from timing, positioning, move and target choice, and enemy knowledge—not stat inflation.
3. **Precision without passivity:** Issen is rewarding but must not make waiting the optimal strategy.
4. **Readability before spectacle:** feedback amplifies clear mechanics; it may not hide telegraphs, targets, or timing.
5. **Prove before generalizing:** risky decisions use disposable spikes; production abstractions exist only for current accepted needs.
6. **Evidence over confidence:** no feature or phase passes without its complete gate, tests, review, and current evidence.

## v1 success criteria

P7 may pass only when:

- a fresh player can complete the three-wave loop without developer intervention;
- ground combo, launcher, aerial continuation, and slam are reliable in the accepted scenario;
- target selection is stable in defined multi-enemy layouts;
- True and Deflect Issen do not trigger accidentally during ordinary attack mashing;
- Issen remains valuable without making normal offense pointless;
- manual soul absorption creates measurable exposure or opportunity cost;
- one attack instance cannot damage a normal hurtbox twice unless explicitly multi-hit;
- no reproducible stuck combat state remains;
- required automated tests and manual scenarios pass on the accepted build;
- no unresolved `BLOCKER` or `MAJOR` remains;
- provenance is complete and commercially compatible;
- the reference Windows build meets the evidence-defined performance/stability gate;
- a full run lasts approximately 5–10 minutes and supports immediate clean restart.

## Failure and recovery

The project is off-track when later-phase work starts early, scope leaks from backlog, evidence is stale, unknown-license material enters, spike code becomes production dependency, or agents cannot identify the active feature and next legal gate.

When detected: stop implementation, restore the last honest status, remove or backlog unauthorized work, refresh evidence, write an ADR when required, and resume only after governance passes.

## Scope-change protocol

A protected goal or non-goal changes only through:

1. a new ADR with evidence, alternatives, tradeoffs, dependency/test impact, migration, and rollback;
2. explicit owner acceptance recorded before the protected change is applied;
3. synchronized updates to every affected canonical document, status, gate, and validator rule;
4. governance tests and clean-context review.

An AI may draft and recommend an ADR. It may not approve one on the owner’s behalf.
