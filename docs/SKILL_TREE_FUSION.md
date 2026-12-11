# Skill tree fusion — Vow & Temper (design proposal, post-v1)

**Status:** proposal for owner review, builds on [SKILL_TREE_PLAN.md](SKILL_TREE_PLAN.md) (branches Edge / Vigil / Pyre, Cinders, anti-power-creep rules stay). Nothing here is scheduled. It answers: how do the three inspirations (charter: Bastion, Devil May Cry, Onimusha 3) shape progression, not just combat?

## What each game contributes

| Game | Progression idea worth taking | What we refuse |
| --- | --- | --- |
| **Onimusha 3** | Souls are the economy and the upgrade fuel, and you must commit to absorb them. Growth is tied to the risky act. | Orb colours as many currencies; level-gated weapon power. |
| **Devil May Cry** | Styles: you commit to a playstyle identity (Swordmaster, Trickster, Royalguard...) and master it by using it. Style rank scores skill. | Buying new moves (our rule: nodes change numbers and rules, never add moves); Red Orb grinding. |
| **Bastion** | Binary upgrade choices at the forge (two options per level, never both), two-slot loadouts (spirits), and optional Idols: voluntary handicaps for more reward. | Linear level-ups with no choice; hidden difficulty. |

## The mechanic: Vow & Temper

Four parts, each small, together a build identity without stat inflation.

1. **Souls fuel it (Onimusha).** Unchanged from the plan: only manually absorbed souls bank Cinders; tree effects never touch Cinder income.
2. **Styles are slots, not a shopping list (DMC).** The three branches are Styles. The player equips **two of three** at a time (Bastion's two spirit slots). Only nodes of equipped Styles are active. You own the whole tree eventually, but a run is always a choice, which caps total power by design and replaces most of the extra budget rules. Swap Styles at the main menu or in Pause between waves.
3. **Mastery by use (DMC).** Each Style has a Mastery meter filled by doing that Style's thing in a run (Edge: variety/aerial, Vigil: perfect guards and Issen, Pyre: absorbs under pressure). Mastery rank 1–3 per Style unlocks tier 4/5/6 nodes for it, so deep nodes require demonstrated skill, not only Cinders. Cinders buy nodes, Mastery gates the depth.
4. **Temper forks (Bastion).** At tiers 2, 3 and 4 a node has an A and a B variant; pick one (respec free). Example: Edge T3 Launcher Reach A: arc +0.2 m, or B: launcher startup −2 ticks. Same budget cost either way, different style of play.
5. **Vows (Bastion Idols), optional.** Before a run, take up to 3 Vows: enemies +15% speed, souls fade 50% faster, no soul healing, elite from wave 1, guard chip +50%. Each Vow raises the end-of-run Cinder multiplier by a flat step (cap x1.5 total), is shown on the results screen, and is stored in the loadout hash. Vows are the only way to earn faster, and they never make the game easier.

## Why this fits our rules

- No new moves and no Cinder snowball (the plan's constraints hold).
- Two-of-three slotting bounds the stacked bonus, so a single Style can use stronger nodes than the flat plan allowed.
- Skill-gated depth (Mastery) rewards the Issen/guard precision the charter is built around.
- Vows give the experienced player a difficulty and income dial instead of more stats.
- Replay determinism: the loadout hash includes equipped Styles, Temper picks and Vows.

## Cost and plan (agent-assisted)

Data and validator (SkillNode gains `fork` and `style`; new `Vow` resource): 1.5 days. Style slotting and Mastery meters: 2 days. Temper variants for the first branch (Pyre): 1 day. Vow system and results screen: 1.5 days. UI (mockup update, gamepad): 2 days. Roughly 8 days on top of the 6–8 of M1.5, so M1.5 grows to about 10–12 days.

## Open questions

1. Equip two of three Styles, or all three with Mastery-limited depth? (Recommended: two of three.)
2. Are Vows in scope for M1.5 or a later milestone? (Recommended: a later patch; they are independent.)
3. Do Style Mastery ranks persist between runs, or reset each run? (Recommended: persist, capped slowly, so identity grows.)
4. Per-weapon Temper forks only for the five weapons or for all nodes?
