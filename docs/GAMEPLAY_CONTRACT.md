# Gameplay Contract — ASH REQUIEM Combat Lab v1

**Status:** protected design contract

This document defines the combat behavior the prototype must preserve. Exact numeric tuning remains adjustable through evidence; the player-facing relationships below do not change without an accepted ADR.

## 1. Combat promise

ASH REQUIEM should feel like a deliberate collision of three strengths:

- **Bastion:** the player reads and controls a compact battlefield without fighting the camera.
- **Devil May Cry:** the player expresses mastery by choosing, varying, and connecting attacks.
- **Onimusha 3:** the player can replace panic with precision and turn a dangerous enemy attack into a decisive counter.

The game must not collapse into any one of these weaker extremes:

- a passive isometric click-to-damage ARPG;
- an unreadable imitation of full 3D DMC under a distant camera;
- an Issen waiting simulator where offense is suboptimal;
- a VFX-heavy brawler where targeting and timing are hidden.

## 2. Core moment-to-moment loop

1. **Read** enemy spacing, telegraphs, and available targets.
2. **Position** with movement and dodge to create a favorable angle.
3. **Commit** to a ground attack, launcher route, or defensive read.
4. **Adapt** through target choice, cancel rules, dodge, guard, or an allowed precision response.
5. **Resolve** with knockback, juggle, slam, Issen, posture break, or disengagement.
6. **Exploit** the opening to absorb souls, continue pressure, or reposition.
7. **Express** mastery by varying actions and avoiding damage.

Every major system must strengthen at least one step in this loop. A feature that does not is outside the prototype goal.

## 3. Spatial combat contract

- Movement is camera-relative and immediately understandable on keyboard and gamepad.
- The camera favors battlefield clarity over cinematic framing.
- The player can identify their own ground position and an airborne target's height.
- The camera does not rotate unpredictably during ordinary combat.
- Target assistance helps execute intent; it does not choose strategy for the player.
- Multi-enemy encounters must avoid simultaneous unreadable attacks through telegraphs, spacing, and bounded coordination.
- Off-screen threats require an indicator, audio cue, camera framing response, or encounter rule that keeps them fair.
- Collision, target magnetism, and attack displacement must not drag the player through walls or into invalid space.

The final camera and targeting models are unresolved until `P1-F01`, `P1-F02`, and the resulting ADRs pass.

## 4. Offensive-expression contract

The v1 moveset remains intentionally small. Depth comes from relationships between moves, not from move count.

Required offensive roles:

- quick ground opener;
- ground continuation and finisher;
- deliberate heavy or delayed branch;
- dash attack that converts movement into engagement;
- launcher;
- bounded air continuation;
- air finisher or displacement option;
- ground slam;
- Issen actions as precision responses, not ordinary combo buttons.

Rules:

- Repeating one attack is functional but not optimal for style or control.
- Each move has a readable startup, active period, recovery, movement profile, hit reaction, and allowed follow-ups.
- Attack steering is limited and explicit. It may correct intention but may not rotate through implausible angles after commitment.
- Cancels are authored per action. There is no universal “cancel anything into anything.”
- The player receives clear feedback for queued, accepted, rejected, and late inputs through behavior and debug instrumentation.
- Input buffering improves responsiveness without causing delayed surprise attacks.
- Air combat is bounded by juggle decay, gravity, action limits, target state, or equivalent accepted rules.
- Normal enemies may be launched when eligible. Elite and boss-like targets use posture or specific vulnerability rules.

### Weapon Active Skills

Each weapon adds two skills, on `;` and `P` (right stick left and right; a mostly vertical push stays camera zoom). Switching weapon switches the pair.

| Weapon | Skill A (cooldown) | Skill B (cooldown) |
| --- | --- | --- |
| Vesper | Riposte, 8 s: 0.5 s stance. A blockable strike from the front does nothing (no damage, no chip) and is answered by a slash (45 damage, 50 posture) | Single Point, 10 s: 3 m lunging thrust, narrow line, 50 damage |
| Moon | Armor Break, 9 s: slow punch, 30 damage, 70 posture, a heavy hit | Quake, 14 s: 3 m wave, 25 damage, 0.9 s stun |
| Twin blades | Twin Pass, 8 s: 3 m dash, two cuts, fire then ice, so the second shatters | Ash-Frost Ring, 12 s: 2.2 m circle, 35 damage, burn and chill |
| Mars | Hook Pull, 7 s: grapple out to 6 m, 30 posture | Chain Cyclone, 14 s: 360 degrees, 4 m, 30 damage, knockback |
| Jupiter | Scatter Arrows, 9 s: 5 arrows, 12 degrees apart, 12 damage each | Piercing Arrow, 12 s: one arrow through 4 enemies, 55 damage |

Rules:

- A skill is an ordinary authored action: one attack instance, its own startup, active and recovery, ground only, no steering once cast, and no dodge or guard cancel on a whiff. Hits go through the same receivers as attacks, so armor, wards and shields answer them.
- The cooldown starts at the cast and runs in simulation ticks, also while the weapon is stowed. Death and restart clear it. A press during cooldown is refused; it is never queued to fire later.
- A cast turns to the locked target, else the held direction, else the nearest enemy the skill can reach.
- Skills cost no Demon Energy; the Ultimate stays on Demon Energy. Their hits fill style and Demon Energy like other attacks.
- Progression may shorten cooldowns, raise the weapon's damage (every hit of that weapon, not the Ultimate), gate Skill B and grant a "+" version (25% more damage and posture, plus reach, an extra arrow or one more pierce).
- The riposte stance turns only blockable strikes from the front within its window; anything else lands as usual. It is not a Perfect Guard and does not stagger the attacker by itself.

Numbers live in `game/weapons/<id>/skills/skill_set.tres` (bow flight in `bow_tuning.tres`) and are tunable.

## 5. Defensive-expression contract

The defensive layer contains distinct risk levels:

### Dodge

- Primarily changes position and avoids damage.
- Has authored invulnerability or collision behavior proven by tests.
- Cannot cancel every attack at every time without cost.
- A late or badly directed dodge must remain punishable.

### Guard

- Reduces or prevents damage according to the accepted guard model.
- May incur guard recovery, posture cost, pushback, or another clear cost.
- Is safer than precision defense but yields less reward.

### Perfect Guard

- Requires a timing window relative to an incoming eligible hit.
- Produces an unmistakable success response.
- Creates a bounded follow-up opportunity.
- Timing is measured in simulation time, not rendered frame count.

### True Issen

- Is initiated with dodge from an allowed neutral-like state during an eligible incoming attack window (owner, 2027-01-01).
- Does not hijack ordinary combo inputs during active attacks unless a specific future action explicitly allows an Issen cancel.
- Has the highest timing risk and reward.
- Cannot be generated by simply mashing dodge through all states.

### Deflect Issen

- Follows a successful Perfect Guard and a deliberate attack input within a bounded follow-up window.
- Is more accessible than True Issen but provides a lower or differently allocated reward.

### Chain Issen

- Begins only after a valid initial Issen.
- Selects only eligible follow-up targets.
- Requires intentional follow-up timing or another accepted skill test.
- Does not teleport through invalid geometry or silently select off-screen unfair targets.
- Ends cleanly when no eligible target exists or timing fails.

The exact timing windows are chosen through `P1-F04` evidence and an ADR. They are data, not hard-coded assumptions.

## 6. Issen effect by enemy class

- **Basic enemy:** a successful valid Issen may kill immediately.
- **Normal durable enemy:** Issen may deal extreme damage or force a decisive state according to its definition.
- **Elite:** Issen damages posture, causes a major stagger, or opens a high-value punish; it does not bypass the entire encounter by default.
- **Future boss:** outside v1 production scope; any placeholder follows elite rules.

This preserves Onimusha's decisiveness without making the rest of the combat system irrelevant.

## 7. Soul contract

- Souls are earned through combat outcomes, with precision actions allowed to improve yield or absorption opportunity.
- Absorption is **manual**, visible, and interruptible or strategically costly.
- The player must decide when it is safe to absorb.
- Absorption does not become background vacuum collection.
- Soul behavior must not obscure enemies or make the camera unreadable.
- The v1 soul system proves combat risk/reward only; it does not require a full economy, skill tree, or permanent progression system.

The exact temporary benefit or resource sink is selected in `P5` and kept minimal.

## 8. Style contract

Style measures quality of play, not merely hit count.

Positive contributors may include:

- move variety;
- precision defensive actions;
- successful launcher and aerial routes;
- target transitions;
- risky but successful soul absorption;
- avoiding damage;
- maintaining purposeful pressure.

Negative contributors include:

- repeating the same move beyond its novelty allowance;
- taking damage;
- extended inactivity or passive waiting;
- exploiting a single enemy state indefinitely;
- invalid or whiffed precision attempts when appropriate.

Rules:

- Style cannot be farmed optimally by repeating one safe move.
- Issen grants meaningful style but cannot alone sustain the highest rank through passive waiting.
- The score calculation must be inspectable in debug tools and covered by deterministic tests.
- Style presentation is added after the underlying combat states are stable.

## 9. Enemy contract

Every production enemy must define:

- combat role;
- preferred range and movement behavior;
- attack telegraph;
- attack startup, active, and recovery timing;
- damage and hit reaction rules;
- guard and dodge interaction;
- Perfect Guard eligibility;
- True Issen eligibility and window;
- Chain Issen eligibility;
- launch, juggle, and posture rules;
- coordination cost/token behavior where applicable;
- off-screen behavior;
- test scenario.

For every enemy and boss, show the attack windup through the pose and weapon motion. Keep the timing data for combat, audio and tests. Omit overhead attack symbols, warning flashes and attack-area graphics during windup and execution. Keep actual projectiles, contact feedback, ally commands and environmental hazards visible.

Enemy difficulty comes from readable combinations and decisions, not concealed timing or uncontrolled simultaneous attacks.

## 10. Game-feel contract

Feedback reinforces mechanics in this priority order:

1. state clarity;
2. hit confirmation;
3. force and rhythm;
4. spectacle.

Required categories eventually include:

- animation pose and timing;
- hitstop;
- target reaction;
- impact VFX;
- camera impulse;
- sound;
- controller rumble;
- UI/style feedback.

Constraints:

- Logic must still be correct with presentation feedback disabled.
- Hitstop cannot invalidate input buffering, chain timing, camera operation, or test clocks.
- Camera shake is amplitude- and frequency-bounded.
- Stronger feedback is not a substitute for fixing weak timing, targeting, or animation.
- Placeholder presentation assets must still satisfy licensing policy.

## 11. Timing and determinism rules

- Gameplay windows use seconds or normalized action time, not rendered frame counts.
- Simulation behavior must not materially change between supported render rates.
- Every attack execution has a unique attack-instance ID.
- A hurtbox is hit at most once per attack instance unless the action explicitly declares multi-hit behavior and its reset rule.
- Random behavior used in combat tests must accept a deterministic seed.
- Combat state and important timing windows must be visible in the debug overlay by P2.

## 12. Tuning invariants versus tunable values

### Protected relationships

- True Issen is riskier and more rewarding than Deflect Issen.
- Guard is safer and less rewarding than precision defense.
- Repetition earns less style than varied competent play.
- Elite Issen interaction preserves the relevance of normal offense.
- Manual soul absorption creates exposure or opportunity cost.
- Target assistance supports intent but does not automate encounter choice.

### Tunable through evidence

- exact attack timings;
- input buffer duration;
- dodge invulnerability duration;
- guard costs;
- Issen windows;
- magnetism strength and angle;
- hitstop duration;
- knockback and launch values;
- style coefficients;
- soul absorption duration and yield;
- camera FOV, pitch, distance, and framing thresholds.

Tunable values may change without a scope ADR when they remain inside accepted feature contracts and the change is supported by tests or playtest evidence.

## 13. Conflict-resolution rules

When the inspirations conflict:

- battlefield readability beats cinematic camera behavior;
- player intent beats automatic target selection;
- authored cancel rules beat unrestricted responsiveness;
- active offense and precision defense must coexist; neither may erase the other;
- a smaller reliable moveset beats a larger unstable one;
- evidence from the Combat Lab beats assumptions based on another game's implementation.

## 14. Gameplay change procedure

A change to a protected relationship, required verb, enemy-class rule, or combat pillar requires an ADR. Numeric tuning inside the allowed relationships requires recorded test or playtest evidence but not necessarily an ADR.
