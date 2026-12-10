# Skill Tree Plan (proposal, post-v1)

**Status:** proposal. Needs an owner scope decision before any work starts. `GAMEPLAY_CONTRACT.md` section 7 says the v1 soul system "does not require a full economy, skill tree, or permanent progression system", so this is explicitly outside the Combat Lab v1 charter. Nothing here is scheduled; this plan exists so the decision is cheap to make.

## 1. Goals

- Give runs a reason to be repeated: a persistent, readable sense of growth between runs.
- Express a build identity (offense, defence/Issen, souls/style) without adding moves. Depth stays in relationships between moves, as the contract requires.
- Reuse systems that already exist (soul absorption, style meter, Issen windows, aerial budget, weapon switch). A node changes a number or a rule in those systems' data; it never adds a new mechanic.
- Stay deterministic and testable: every node is data, applied through the same tuning Resources the game already reads.

Non-goals: stat inflation, new weapons or moves, an item economy, networked or account progression.

## 2. Currency: Cinders (earned from souls)

- Souls absorbed manually (`game/souls`, `SoulTuning.grunt_value` 1, `elite_value` 3) already create risk/reward. Each absorbed soul also banks 1 Cinder per soul value in the run's results.
- Cinders are only banked at end of run (win or loss at a reduced rate, e.g. 50%), so uncollected souls and farming are not rewarded: no passive vacuum, no pickup-for-currency outside absorb.
- A hard per-run cap and the style farm-penalty (`farm_step`) apply to Cinder gain, so grinding one weak enemy is worthless.
- Cinders are spent on nodes; they never convert back into healing or in-run power.

## 3. Branches and nodes

Costs are tiers (1 to 3 Cinders-tier, tuned later). Each branch has a capstone that needs 6 nodes in-branch. "Cap" values are binding constraints from section 5.

### Blade (offense)
1. Keen Edge: light hits +3% damage (cap +12% over 4 ranks).
2. Opener Haste: first light startup -1 tick.
3. Launcher Reach: launcher arc +0.2 m.
4. Air Appetite: +1 aerial action budget (only up to the contract-safe limit; juggle decay unchanged).
5. Slam Weight: slam shockwave radius +0.3 m, no damage change.
6. Variety Edge: style variety bonus per distinct move +0.01 (`variety_per_distinct`).
7. Finisher Cut: finisher posture damage +10%.
8. Dash Convert: dash attack hit cancel delay -2 ticks.
9. Rhythm: after 3 distinct lights, next heavy gains +10 posture.
10. Capstone, Ruinous Chain: a full ground-to-air-to-slam route grants a one-time style bonus of fixed value, once per combo.

### Ash (defence and Issen)
1. Steady Guard: guard walk factor +0.05 (`guard_walk_factor`).
2. Thin Margin: perfect guard window +1 tick (cap +2 total; contract keeps it a skill test).
3. Longer Breath: Issen slow-motion +0.1 s real time (not a damage change).
4. Reach of Resolve: `issen_range_m` +0.3 m.
5. Deflect Echo: Deflect Issen follow-up window +3 ticks.
6. Ember Skin: post-hit invulnerability +3 ticks.
7. Dodge Rhythm: dodge window refresh 6 ticks faster.
8. Chip Ward: guard chip damage taken -5% points.
9. Last Stand: below 25% HP, the first perfect guard of an encounter restores 5 HP (once per encounter).
10. Capstone, Unbroken Vow: a True Issen on an elite adds posture damage equal to a Deflect Issen (never bypasses elite rules).

### Ember (souls and style)
1. Open Hand: `absorb_range` +0.2 m.
2. Quicker Rite: `absorb_commit_ticks` -3 (still interruptible, still a commitment).
3. Richer Souls: `heal_per_value` +0.5 (cap `max_heal_per_absorb` unchanged).
4. Greater Hold: `max_souls_per_absorb` +1 (cap 4).
5. Lingering Souls: `lifetime_ticks` +60.
6. Slow Embers: style decay grace +20 ticks (`decay_grace_ticks`).
7. Pressure Reward: `pressure_cap` +0.05.
8. Precision Dividend: precision events (perfect guard, Issen) yield +1 Cinder-tier bonus soul value once per wave.
9. Weapon Rhythm: switching weapons within a combo window counts as a distinct-move for style novelty.
10. Capstone, Pyre Ledger: souls from an Issen kill count as `elite_value` once per wave.

## 4. Respec rules

- Free respec between runs, in the hub only; never during an encounter.
- Cinders are fully refunded; respec is instant and has no currency sink (nodes are build choices, not sunk cost).
- A loadout hash (nodes + weapons + character) is stored with each run result so balance data can be grouped by build.
- A "preset" slot per character (3 slots) to avoid re-clicking.

## 5. Anti-power-creep constraints

- Nodes may modify only whitelisted tuning fields (listed in `SkillTree.allowed_targets`), each with a hard cap in data. A validator rejects a tree that exceeds a cap.
- No node adds raw damage above +12% total, no node adds health above +10%, none changes enemy stats.
- No node removes a contract cost: Issen stays risky, absorption stays manual and interruptible, cancels stay authored per action, aerial stays bounded by juggle decay and action limits.
- Issen windows grow by at most 2 ticks in total; waiting must never become optimal (contract section 1).
- Every node must either shift a trade-off or reward skill (precision, variety); pure "more" nodes are rejected in review.
- Training mode and replays ignore the tree unless the recorded loadout hash says otherwise, so determinism fixtures stay valid.

## 6. Data model (Resource-based, no code yet)

- `SkillNode` (Resource): `id`, `branch`, `tier`, `cost`, `requires: Array[StringName]`, `display_name`, `description`, `icon`, `effects: Array[SkillEffect]`.
- `SkillEffect` (Resource): `target` (enum: soul, style, issen, aerial, guard, weapon), `field` (name on the tuning Resource), `op` (add or mul), `value`, `cap`.
- `SkillTree` (Resource): `nodes: Array[SkillNode]`, `validate() -> Array[String]` (cycles, missing requires, cap breaches, unknown fields).
- `SkillProfile` (persisted in `user://skills.cfg`): `cinders`, `unlocked: Array[StringName]`, `presets`.
- `SkillApplier` (pure): `apply(profile, tuning_resources) -> modified duplicates`. Tuning Resources are duplicated, never mutated on disk. Derived stats (`game/stats`) can display "base -> modified".

## 7. UI sketch

- Hub screen with three vertical columns (branches), nodes as dark-fantasy sigils linked by lines; locked, available, owned states.
- Right panel: node text, cost, and a before/after number from the stats sheet.
- Footer: Cinders balance, respec, preset slots. Gamepad focus order follows branch then tier.
- Results screen shows Cinders earned and the soul breakdown that produced them.

## 8. Test strategy

- Data: `SkillTree.validate()` in a unit test (cycles, caps, allowed fields, every effect field exists on its tuning Resource).
- Applier: golden tests, each node applied alone changes exactly its field by exactly its value; full-tree maximum stays within the section 5 budgets.
- Determinism: replay fixtures with an empty profile must be byte-identical to today; one fixture with a fixed profile must replay identically twice.
- Balance guardrails: existing Issen, soul, style and aerial smokes run with the max-tier profile and must still pass.
- Persistence: save, load, respec round trip; corrupted file falls back to an empty profile.

## 9. Phased rollout

1. **S0:** owner scope decision and charter/contract amendment (ADR).
2. **S1:** data model, validator, applier, Cinder banking and persistence, no UI. Behind a flag, empty tree.
3. **S2:** Ember branch (lowest combat risk, touches souls and style only) plus hub UI.
4. **S3:** Ash branch (touches Issen and guard; needs an `ash-review` pass).
5. **S4:** Blade branch (touches aerial and attack timing; full replay regression).
6. **S5:** tuning pass from run-result data, then decide on capstones.

## 10. Open questions for the owner

- Is any progression allowed before the vertical slice ships, or strictly after v1?
- Should loss bank Cinders at all, or only completed encounters?
- Are capstones worth shipping, or do they risk contract-breaking power?
- Per-character trees or one shared tree? (Shared is cheaper; character kits already carry identity.)
- Is respec fully free, or should it cost a small amount of Cinders to give choices weight?
- Should Training mode expose the tree so testers can try builds?
- Do weapons get their own mastery nodes later, or does the tree stay weapon-agnostic?
