# Chapter III: Morthis, the city of the dead (R01)

Authority: [ADR-0029](../../adr/0029-morthis-chapter-and-companion.md). Flag: `CampaignBook.MORTHIS_OPEN`.
This file is the contract between the lanes. Change it only through the orchestrator.

## 1. What the chapter asks

**When you refuse to let someone fall, who is it for?** Kagari froze a garden so that nobody would fall. Morthis keeps the unclaimed dead standing. Kane still obeys "hold your position" and cuts what stands in front of him without looking.

At first Kane cuts and Kagari says look. At the end Kane stops, and she lets go.

**Proposals, not canon** (the owner may change them): the fallen arch killed the two people Kagari held; "Kane" comes from the batch letters K-ANE; the puppet with plate 0730 is the comrade from shot I03; Morthis lives and digs the graves.

## 2. Rules

Ticks are 60 per second of simulation time. Numbers are starting values and live in tuning resources.

### 2.1 Threads
- A strung puppet's health stops at 1. A lethal **cutting hit** ends it by the normal death path, with its soul. A lethal hit of any other kind makes it **slack**: it falls, cannot attack, and stands again after 150 ticks with 60% health.
- Cutting hits: every Issen kind, heavy hits, launcher, air finisher, slam. Light hits, burn and shatter never cut.
- A slack puppet ignores light hits; any cutting hit ends it.
- **Holder (H):** a caster that holds the strings of the puppets in its group. While it stands the strings are taut: a cutting hit makes a standing puppet fall but ends it only where it lies. Issen and Kagari's zone still cut at once. While it stands, slack puppets rise after 90 ticks instead of 150. When it dies, its remaining puppets lie down for good and give no soul. The choice: souls and style one by one, or the quick way through the holder.
- Inside Kagari's zone strings are loose: a cutting hit ends a puppet at **any** health.
- On screen: a thin thread rises from the body and fades; slack = the thread hangs and a knot blinks in the last 45 ticks; ended = the thread snaps and the weapon drops.

### 2.2 Kagari's command
- One button: the existing `character_ability` action (U, pad Y), read as an input edge from the collector. Kane has no ability, so it is free in the campaign.
- **First press, STILL:** zone on the selected enemy, else 3 m ahead of Kane. Radius 5 m, warning 24 ticks, active 180, recharge 1500 from the crack. Ordinary enemies are held with their own `stagger(seconds)`: this cancels their attack. Elites get a 0.2 slow and are never staggered by it. Morthis ignores it. Enemy shots stop at the rim and are removed at the crack. Kane is never affected.
- **Second press while active, PULL:** she whips the selected enemy within 9 m of her toward the zone's centre, once per zone, through `grapple_response`. Elites, airborne bodies and a foe inside its attack cue are refused, with a visible sign.
- **She deals no health damage and gives Kane no credit.** She is not in `arena.grunts`, has no collision or hurtbox, and cannot be targeted.
- She is stepped by the route, uses no RNG and never writes `Engine.time_scale`.

### 2.3 Offering souls
- Tap absorb = heal, as today. **Hold** past the wind-up for 18 more ticks while rooted = the souls go to Kagari: each soul value takes 300 ticks off her recharge and heals nothing. A hit loses the offer and leaves the souls on the ground. If she is ready, holding heals.
- `offer_ticks` is 0 in the shared tuning, which must behave exactly as before.

## 3. The map

Stage 5, one map, at most 115 m, floors from +6 m down to 0 m. Down stairs under a bridge, a sunken street of tombs, a bridge with a well beside it, a lower street, the bell court. Look: B03A. Pale ivory light through dust, ash-coloured stone, red creeper leaves, no poison green.

Markers (`point(id)`), all on the floor: `map_entry`, `M5_ENTRY`, `M5_WELL`, `M5_COURT`, each group ID (its entry line), each actor `Morthis.<group>.NN`, `10z_center`, `10z_string_1..4` (where strung soldiers stand in the boss fight), `two_at_well`, `plate_688`, `plate_702`, `small_bell`, `last_plate` (beside the boss's end), `well`, `kagari_start`, `arrow_from`.
`area(id)` for each group. The boss floor is at least 18 x 18 m. Path `"road"` runs from `map_entry` to `10z_center`; `"well"` to the optional group.

| Group | Enemies | The question |
|---|---|---|
| 10a | puppet, then 2 puppets | which hit ends it? |
| 10b | puppet + living grunt, then 2 puppets | who deserves the heavy? |
| 10c | holder + 2 puppets | cut them one by one, or reach the holder? |
| W (optional) | living grunt + caster | cut the two at the well, or walk past? |
| 10d | caster + lancer puppet, then lancer puppet | where does the zone go? |
| 10e | shield + holder + puppet | whom does she pull? |
| 10f | holder + lancer puppet + puppet, then Chainbearer + puppet | everything |
| 10z | Morthis | see 4 |

**The two at the well:** two strung soldiers from both armies lean on each other and never attack. "Cut their string" is an interaction that starts group W. If W is cleared they are absent from the boss's first strings; if not, two more puppets join. Nothing else changes and nothing is labelled good or bad.

## 4. Morthis

Human elite rig stretched tall, bell mask, long hands with threads. Subdued, never killed. Health 720, one gate at 360, where three souls he kept come loose (to heal, or to give to Kagari). The bot wins in a median 71 s; under the 75 s first planned, and kept, because more health only added deaths.

- **Strings protect him:** while any puppet he raised still stands or is slack, hits on him do nothing and say so. When the last is cut he drops to his knees for 240 ticks and can be hurt.
- Attacks: **finger lines** (54-tick tell, three lanes on the floor, 14), **toll** (60-tick tell, ring of 4 m, 18; every slack puppet rises), and from phase 2 **tug** (45-tick tell, one string goes taut and its puppet is flung along a drawn lane, 16; a True Issen on it cuts it).
- Phase 1: 2 strings (4 if the two at the well were left). Phase 2: 3 strings, one of them plate 0730, whose string cannot be cut from below: the next line explains it.
- **The last knot:** at 0 health one string holds, high above 0730. The player marks it with Kagari's button. For the first time she does not shoot. The fight pauses its attacks but not the player for 180 ticks, her line plays, then she shoots by herself. The hesitation always ends and can never cause a loss. Then the player makes the closing blow on the bell.
- Every attack must have an answer by walking, by dodging and by guarding. Target 75 to 120 s for the bot.

Puppets the boss raises are not in the encounter table. They carry the meta `morthis_summon`; the field answers their deaths itself, with no save and no soul.

## 5. Interfaces, frozen

- `game/campaign/morthis/foes/puppet_grunt.tscn`, `puppet_lancer.tscn`, `holder.tscn`. Puppets: `func set_holder(h: Node)`, `func is_slack() -> bool`, `func let_go()` (lies down for good, no soul), `var still_query: Callable` (`(Vector3) -> bool`), signals `went_slack(body)`, `rose(body)`, `cut(body)`.
- `game/campaign/morthis/boss/morthis.tscn`, class `AshMorthis`: `setup(player, director, id, delay, center)`, `begin()`, `extra_strings: int`, `string_spots: Array[Vector3]`, signals `wants_string(at: Vector3, kind: String, tag: String)`, `phase_changed(phase: int)`, `last_knot(at: Vector3)`, `subdued(body)`; `func string_raised(body: Node)`, `func knot_cut()`.
- `game/campaign/morthis/companion/companion.tscn`, class `AshCompanionKagari`: `static func spawn(arena, at) -> AshCompanionKagari`, `step(delta)`, `command() -> String` (outcome: `still`, `pull`, `not_ready`, `refused`), `holds(at: Vector3) -> bool`, `recharge_ratio() -> float`, `offer(value: int)`, `shoot_at(at: Vector3)` with signal `arrow_landed(at)`, `var hushed: bool` (no command), `clear()`.
- `game/campaign/subtitles.gd`, class `AshCampaignSubtitles`: `say(speaker: String, text: String, seconds := 3.0)`, a queue with one line at a time, `clear()`.
- `game/campaign/morthis/terrain/layout.gd`: the same calls as the Garden layout. `art/morthis_art.gd`: `static func dress(layout, stage)`.
- `game/campaign/morthis/logic/run.gd` and `morthis_chapter.gd` exist.

## 6. Final English lines

One speaker at a time, about 3 s each. Never start a line during a boss tell.

**Far gate (10a).** An arrow flies at Kane and stops at her rim. KAGARI: "You can still move in my time. So move." After the first fall: KANE: "I cut him down." KAGARI: "Someone is holding him up."

**Stair, after 10a.** KAGARI: "When the water fell, the arch fell too." / KANE: "I know." / KAGARI: "You did not ask me before you broke it." / KANE: "No." / KAGARI: "The dead go down to Morthis. So do I." / KANE: "I need his seal." / KAGARI: "Then we share a road. Nothing more."

**Street of tombs (10b).** KANE: "They are in the way." / KAGARI: "So was I." After the first cut: KAGARI: "There. He was tired."

**10c.** KAGARI: "That one is holding the others."

**The two at the well.** Near: KAGARI: "They are holding each other up." After W: KAGARI: "They fell the same way. Together." Walked past: KAGARI: "You looked, at least."

**10d.** KAGARI: "Show me where. I will hold them."

**After 10e.** KAGARI: "There are two heartbeats in you." / KANE: "One was given to me." / KAGARI: "And mine?" / KANE: "Part of the same gift."

**Finds.** Plate: "K-ANE-0688. The strap was cut, not broken." Plate: "K-ANE-0702. Someone polished it." KAGARI: "The same letters as your name." KANE: "They are the batch. I kept them." Small bell: "One stroke for each body. It is worn smooth." If no plate was read by M5_COURT: KAGARI: "What is written on your plate?" KANE: "K-ANE-0731. I kept the letters."

**Bell court.** MORTHIS: "Softly. Some of them have only just stood up." / KANE: "That plate. K-ANE-0730." / KANE: "He stood on my left."

**Phase 1.** MORTHIS: "You cut them down. Who comes back for them?" If the two were left: KAGARI: "Those two again."
**Phase 2.** MORTHIS: "Girl from the garden. You held two." / MORTHIS: "I hold everyone they left behind." First hit on 0730: KANE: "Not him. Cut the string."
**Last knot.** MORTHIS: "Your two came to me. Ask, and they will stand." / KAGARI: "Would they know me?" / MORTHIS: "No. They would only stand." On the player's mark: KAGARI: "Mine are on that string." Then: KAGARI: "Then let them fall."

**Ending (plates B03A, B03C).** "SEAL III" / "The dead lie down". MORTHIS: "No one came for them. I could not leave them lying." / KANE: "I came late." / MORTHIS: "Take the seal. I have graves to dig." Plate: KAGARI: "That is a number, not a name." / KANE: "He never got to choose one." / KAGARI: "And you?" / KANE: "Someone should answer to it." Well: KAGARI: "Something is beating down there." / KANE: "Not a heart. A hammer." / KANE: "His plate and my sword bear the same mark." / KAGARI: "Then I want to know who made it." / KANE: "You said the road ended here." / KAGARI: "Mine did. I am choosing another."

**Defeat tips.** "Cut the string, not the soldier." / "Hold them with Kagari, then use the heavy."

### Added to earlier chapters, text only
- Veyr start: KANE: "K-ANE-0731. Only the letters are worth keeping." / TUR: "Eight hold the seals. Behind them stands a throne." / KANE: "I only want the war to stop." / TUR: "Then someone must sit there and say so."
- Varkhan's gate: VARKHAN: "That armour was ordered to hold. Why do you walk?" Yielding: VARKHAN: "Seven more will ask what you want. Have an answer."
- Garden, the hanging arrow: KANE: "It never landed. Someone would not let it." Fountain steps: KANE: "Even the water is afraid to fall."
- Rebirth, first line becomes "The garden moves again. So does the arch."

## 7. Lanes and proof

| Lane | Owns |
|---|---|
| M1 route | `morthis/route`, `morthis/ending`, `campaign/subtitles.gd`, main menu, results, Garden and Veyr lines |
| M2 place | `morthis/terrain`, `morthis/art` |
| M3 companion | `morthis/companion`, `game/souls` (offer only) |
| M4 foes | `morthis/foes`, then `morthis/boss` |

- Nobody edits `grunt.gd`, `caster.gd`, `elite.gd`, `enemy_status.gd`, `player.gd`, the pool, the director or `playtest_arena.gd` without asking.
- Morthis smokes: at most 60 s summed on Linux.
- Final gate: the bot clears the chapter from the menu to the ending on 3 seeds without teleports; runs with and without commands differ; holder-first and nearest-first differ. If either pair is the same, the rule adds no depth and the chapter stays closed.
- Bot numbers are never human play.
