# Skill Tree Plan (proposal, post-v1)

**Status:** proposal. Needs an owner scope decision before any work starts. `GAMEPLAY_CONTRACT.md` section 7 says the v1 soul system "does not require a full economy, skill tree, or permanent progression system", so this is explicitly outside the Combat Lab v1 charter. Nothing here is scheduled; this plan exists so the decision is cheap to make. A clickable look-and-feel mockup lives in `docs/wiki/skill_tree_mockup.html` (dummy data, open it in a browser).

## Review 2026-12-11

Critical review against the shipped systems (souls absorption, style rank, weapons katana / twin_blades / gauntlets / gravechain / bow, characters Ser Ashcroft / Kagari / Nokori, Cinders). What changed and why:

1. **Not a tree, and not weapon-aware.** Each branch was a flat list of 10 with one capstone gate, and almost every node tuned katana-flavoured numbers (launcher arc, slam radius, first-light startup). With five weapons, "Blade" would mean "katana". Now each branch is a real graph (root, two forks, a junction that needs both forks, two late nodes, a capstone that needs both) with 9 nodes, and five nodes are weapon-flavoured (twin_blades, bow, gauntlets, gravechain, plus katana as the baseline). The tree stays shared across weapons and characters.
2. **Name collisions.** "Ember" collides with the Ember & Rime gauntlet elements and Nokori's "Ember Reprieve"; "Ash" collides with the game title. Branches are renamed Edge (offense, air, weapons), Vigil (guard, Issen, survival), Pyre (souls, style). "Cinders" stays as the currency, but Nokori's "Cinder Step" ability shares the word: keep the ability name and keep the UI currency icon distinct.
3. **Cinder feedback loop closed.** Pyre nodes make souls richer, and souls also pay Cinders: a snowball. Rule added: Cinders are computed from base soul value only, before any tree effect, and tree effects never touch Cinder gain. "Precision Dividend" (bonus soul value) and the `Pyre Ledger` Cinder implication are removed or limited to healing. Style rank gives a capped end-of-run multiplier (S rank x1.25, A x1.1, otherwise x1) so skill, not grinding, scales income.
4. **Contract budgets were violated by the plan itself.** Deflect Echo was +3 ticks and Thin Margin +2 while the "Issen windows +2 total" rule allowed only 2; the "no pure more nodes" rule was broken by Keen Edge x4 ranks (+12% alone eats the whole damage budget). Now: one shared Issen/guard window budget of +2 ticks (Thin Margin +1, Deflect Echo +1), only two damage nodes (+4% each, total +8% of the +12% cap), all nodes are single rank, and every node carries a one-line guardrail.
5. **Concrete costs and pacing.** "Tiers 1 to 3" was undefined. Costs are 10 / 20 / 35 / 50 / 70 / 120 by tier (one branch 430, whole tree 1290). A decent run banks about 30 to 60 Cinders (grunt value 1, elite value 3, loss at 50%), so the first useful fork is one run away, one branch takes about 8 to 12 runs, the full tree about 30. Tune in S5 from run data.
6. **Character overlap.** Ser Ashcroft's Stilled Breath already triples execution slow-motion, so Longer Breath stacks additively with a cap of +0.5 s total; Kagari's Purifying Parry already heals 10 HP, so Last Stand (+5 HP below 25% HP) is capped at once per wave and stacks to 15 only for her; Nokori's dodge refund and Dodge-window nodes must share the dodge-charge cap. Each character gets no exclusive nodes (kit carries identity), but presets are stored per character.
7. **Smaller fixes.** "Hub" does not exist: the screen goes under the main menu next to Armory and respec is allowed there and from Pause between waves only. "Encounter" is undefined in Endless, so once-per-encounter becomes once per wave. Training mode can toggle the tree on or off for testers but never banks Cinders. Loss banking stays at 50% so a failed run is not zero.

## 1. Goals

- Give runs a reason to be repeated: a persistent, readable sense of growth between runs.
- Express a build identity (offense, defence/Issen, souls/style) without adding moves. Depth stays in relationships between moves, as the contract requires.
- Reuse systems that already exist (soul absorption, style meter, Issen windows, aerial budget, weapon switch). A node changes a number or a rule in those systems' data; it never adds a new mechanic.
- Stay deterministic and testable: every node is data, applied through the same tuning Resources the game already reads.

Non-goals: stat inflation, new weapons or moves, an item economy, networked or account progression.

## 2. Currency: Cinders (earned from souls)

- Souls absorbed manually (`game/souls`, `SoulTuning.grunt_value` 1, `elite_value` 3) already create risk/reward. Each absorbed soul banks 3 Cinders per **base** soul value in the run's results (changed from 1 on 2026-12-17 after the progression curve measurement, ADR-0027 point 7; grunt 3, elite 9). Tree effects never change this number. Mastery rank 1, 2, 3 needs 100, 300, 750 xp (was 200, 600, 1500); the per-run xp and Cinder cap figures elsewhere in this plan predate the change.
- Cinders are only banked at end of run (win, or loss at a reduced rate of 50%), so uncollected souls and farming are not rewarded: no passive vacuum, no pickup-for-currency outside absorb.
- A hard per-run cap and the style farm-penalty (`farm_step`) apply to Cinder gain, so grinding one weak enemy is worthless. End-of-run style rank multiplies the banked total (S x1.25, A x1.1, otherwise x1).
- Cinders are spent on nodes; they never convert back into healing or in-run power. Training mode banks nothing.

## 3. Branches and nodes

Shared tree, weapon-agnostic by default; weapon-flavoured nodes only change that weapon's data and are inert when it is not equipped. Costs in Cinders: T1 10, T2 20, T3 35, T4 50, T5 70, T6 120. A node needs **all** its prerequisites. Every node is a single rank. Field names are targets to confirm against each tuning Resource in S1.

### Edge (offense, air, weapons)
1. T1 Honed Edge (root): all damage +4% (implemented as the character damage multiplier). Guardrail: damage budget 4 of 12.
2. T2 Opener Haste (needs 1): first light of a chain starts 1 tick sooner.
3. T2 Steady Draw (needs 1), bow: full-draw hold window +3 ticks. Guardrail: no damage change.
4. T3 Twin Cadence (needs 2), twin_blades: third light of a chain gains +0.1 m reach.
5. T3 Launcher Reach (needs 3), katana: launcher arc +0.2 m.
6. T4 Variety Edge (needs 4 and 5): style variety bonus per distinct move +0.01 (`variety_per_distinct`).
7. T5 Air Appetite (needs 6): +1 aerial action budget, inside the contract limit; juggle decay unchanged.
8. T5 Charged Fist (needs 6), gauntlets: charge level 2 is reached 4 ticks sooner; max level unchanged.
9. T6 Ruinous Chain (capstone, needs 7 and 8): a full ground, air, slam route grants a one-time fixed style bonus, once per combo.

### Vigil (guard, Issen, survival)
1. T1 Steady Guard (root): guard walk factor +0.05 (`guard_walk_factor`).
2. T2 Thin Margin (needs 1): perfect guard window +1 tick. Guardrail: window budget 1 of 2.
3. T2 Ember Skin (needs 1): post-hit invulnerability +2 ticks.
4. T3 Reach of Resolve (needs 2): `issen_range_m` +0.3 m.
5. T3 Chip Ward (needs 3): guard chip damage taken -5 percentage points.
6. T4 Longer Breath (needs 4 and 5): Issen slow-motion +0.1 s real time, cap +0.5 s together with Ser Ashcroft's passive.
7. T5 Deflect Echo (needs 6): Deflect Issen follow-up window +1 tick. Guardrail: window budget 2 of 2.
8. T5 Last Stand (needs 6): below 25% HP, the first perfect guard of a wave restores 5 HP.
9. T6 Unbroken Vow (capstone, needs 7 and 8): a True Issen on an elite adds posture damage equal to a Deflect Issen; never bypasses elite rules.

### Pyre (souls, style)
1. T1 Open Hand (root): absorbed souls fly faster, `soul_flight_speed` +1.5 m/s (cap 15). Absorb itself stays unlimited in every mode.
2. T2 Quicker Rite (needs 1): `absorb_commit_ticks` -3 (still interruptible, still a commitment).
3. T2 Grave Harvest (needs 1), gravechain: souls from enemies killed after a chain pull live +60 ticks longer.
4. T3 Richer Souls (needs 2): `heal_per_value` +0.5 (cap `max_heal_per_absorb` unchanged).
5. T3 Slow Embers (needs 3): style decay grace +20 ticks (`decay_grace_ticks`).
6. T4 Greater Hold (needs 4 and 5): A `max_heal_per_absorb` +2 (cap 20), B `max_live_souls` +2 (cap 16).
7. T5 Weapon Rhythm (needs 6): switching weapons inside a combo window counts as a distinct move for style novelty.
8. T5 Pressure Reward (needs 6): `pressure_cap` +0.05.
9. T6 Pyre Ledger (capstone, needs 7 and 8): souls from an Issen kill heal as `elite_value` once per wave. Heal only, no Cinder effect.

## 4. Respec rules

- Free respec between runs (main-menu screen, or Pause between waves); never during an encounter.
- Cinders are fully refunded; respec is instant and has no currency sink (nodes are build choices, not sunk cost).
- A loadout hash (nodes + weapons + character) is stored with each run result so balance data can be grouped by build.
- A "preset" slot per character (3 slots) to avoid re-clicking.

## 5. Anti-power-creep constraints

- Nodes may modify only whitelisted tuning fields (listed in `SkillTree.allowed_targets`), each with a hard cap in data. A validator rejects a tree that exceeds a cap.
- No node adds raw damage above +30% total (raised from +12% on 2026-12-17, ADR-0027 point 3; the tree uses +28%, damage nodes are `edge_honed_edge`, the six tier 5 nodes and the three capstones), no node adds health above +10%, none changes enemy stats.
- No node removes a contract cost: Issen stays risky, absorption stays manual and interruptible, cancels stay authored per action, aerial stays bounded by juggle decay and action limits.
- Perfect guard plus Issen/Deflect windows grow by at most 2 ticks in total; waiting must never become optimal (contract section 1).
- The tree only buffs, never nerfs: every effect moves its field in the player-benefit direction (validator `LOWER_IS_BETTER` lists the fields where smaller is better), so owning a node can never leave the player worse off than not owning it. Nodes never introduce a finite limit on something that is unlimited today.
- Cinder gain is independent of tree effects (no income snowball).
- Every node must either shift a trade-off or reward skill (precision, variety); pure "more" nodes are rejected in review.
- Training mode and replays ignore the tree unless the recorded loadout hash says otherwise, so determinism fixtures stay valid.

## 6. Data model (Resource-based, no code yet)

- `SkillNode` (Resource): `id`, `branch`, `tier`, `cost`, `requires: Array[StringName]` (all required), `weapon: StringName` (optional), `display_name`, `description`, `icon`, `effects: Array[SkillEffect]`.
- `SkillEffect` (Resource): `target` (enum: soul, style, issen, aerial, guard, weapon), `field` (name on the tuning Resource), `op` (add or mul), `value`, `cap`.
- `SkillTree` (Resource): `nodes: Array[SkillNode]`, `validate() -> Array[String]` (cycles, missing requires, cap breaches, unknown fields).
- `SkillProfile` (persisted in `user://skills.cfg`): `cinders`, `unlocked: Array[StringName]`, `presets`.
- `SkillApplier` (pure): `apply(profile, tuning_resources) -> modified duplicates`. Tuning Resources are duplicated, never mutated on disk. Derived stats (`game/stats`) can display "base -> modified".

## 7. UI sketch

- Screen under the main menu (next to Armory) with three columns (branches), nodes as dark-fantasy sigils linked by lines; locked, available, owned states. See `docs/wiki/skill_tree_mockup.html`.
- Right panel: node text, cost, prerequisites, and a before/after number from the stats sheet.
- Footer: Cinders balance, respec, preset slots. Gamepad focus order follows branch then tier.
- Results screen shows Cinders earned, the soul breakdown and the style multiplier that produced them.

## 8. Test strategy

- Data: `SkillTree.validate()` in a unit test (cycles, caps, allowed fields, every effect field exists on its tuning Resource, shared window budget).
- Applier: golden tests, each node applied alone changes exactly its field by exactly its value; full-tree maximum stays within the section 5 budgets.
- Determinism: replay fixtures with an empty profile must be byte-identical to today; one fixture with a fixed profile must replay identically twice.
- Balance guardrails: existing Issen, soul, style and aerial smokes run with the max-tier profile and must still pass; a Cinder test proves income is identical with and without the tree.
- Persistence: save, load, respec round trip; corrupted file falls back to an empty profile.

## 9. Phased rollout

1. **S0:** owner scope decision and charter/contract amendment (ADR).
2. **S1:** data model, validator, applier, Cinder banking and persistence, no UI. Behind a flag, empty tree.
3. **S2:** Pyre branch (lowest combat risk, touches souls and style only) plus the screen.
4. **S3:** Vigil branch (touches Issen and guard; needs an `ash-review` pass).
5. **S4:** Edge branch (touches aerial, attack timing and per-weapon data; full replay regression).
6. **S5:** tuning pass from run-result data, then decide on capstones.

## 10. Open questions for the owner

- Is any progression allowed before the vertical slice ships, or strictly after v1?
- Are capstones worth shipping, or do they risk contract-breaking power?
- Is respec fully free (recommended), or should it cost a small amount of Cinders?
- Branch names Edge / Vigil / Pyre and the cost curve in section 3: approve or change.
- Do weapons get their own mastery nodes later, or are the five weapon-flavoured nodes enough?
