# ADR-0027: Skill tree as post-v1 supplementary progression

**Status:** ACCEPTED (2026-12-11, owner). Nothing reaches players until `SkillTreeFlags.enabled` is switched on.
**Date:** 2026-12-11
**Related:** [SKILL_TREE_PLAN.md](../SKILL_TREE_PLAN.md), [SKILL_TREE_FUSION.md](../SKILL_TREE_FUSION.md), `BL-004` in [BACKLOG.md](../BACKLOG.md).

## Context

`GAMEPLAY_CONTRACT.md` section 7 ends with: "The v1 soul system proves combat risk/reward only; it does not require a full economy, skill tree, or permanent progression system." The charter and `AGENTS.md` list loot/progression as a non-goal until the slice is done, and `BL-004` gates a skill tree on "combat identity proven; progression ADR".

The owner asked for a skill tree built as data and tested behind a flag. The Vow & Temper design (Edge / Vigil / Pyre Styles, Cinders, persistent Mastery, Temper A/B forks, Vows) was chosen on 2026-12-11.

## Decision

Add a skill tree as a **supplementary stat layer** that ships after v1 acceptance:

1. It never adds moves, weapons or mechanics. A node changes a number in an existing tuning Resource (or, later, a rule behind an existing system). Current characters keep their kits.
2. All three Styles are active together. Mastery per Style (rank 1 to 3, persisted between runs) gates tiers 4 to 6. Every tier 2 to 4 node has an equal-cost Temper A/B fork with free respec.
3. Hard budgets, enforced by `SkillTreeValidator` in data: total damage at most +12% (the tree used +4% to +8%), shared Issen and guard window budget +2 ticks, health at most +10% (8 HP), no enemy stat changes, every effect capped. **Amended 2026-12-17 (owner, "increase MAX offence", see [skill_tree_balance.md](../skill_tree_balance.md)):** the damage budget is +30% (`SkillTree.damage_budget`, `field_limits["character.damage_mult"]`); the tree uses +28% (Honed Edge 4%, six tier 5 nodes 3% each, three capstones 2% each). Measured MAX kill speed is about +27% to +30%, inside the owner's +25 to +35% target and below the +50% ceiling. The window and health budgets are unchanged.
4. Cinders are computed from base soul value only (50% on a loss, style rank S x1.25, A x1.1, Vow multiplier capped x1.5, per-run cap). Tree effects never touch income.
5. Vows are optional handicaps (max 3 per run, flat Cinder steps) and may only make a run harder.
6. Training mode and replays ignore the tree unless the recorded loadout hash says otherwise, so determinism fixtures stay valid.
7. Confirmed numbers (owner, 2026-12-11): the Cinder cap is 200 per run (`CinderBanking.RUN_CAP`); Style Mastery rank 1, 2, 3 needs 200, 600 and 1500 xp (`SkillTree.mastery_xp_thresholds`). **Amended 2026-12-17 (owner, M1.5 pacing, see [progression_curve.md](../progression_curve.md)):** each point of base soul value banks 3 Cinders (`CinderBanking.CINDERS_PER_SOUL_VALUE`; grunt 3, elite 9; healing and the "tree effects never touch income" rule are unchanged) and the Mastery thresholds are 100, 300 and 750 xp. The cap of 200 per run is unchanged.
8. Everything is behind `SkillTreeFlags.enabled` (default false). Phase S1 ships data, validator, applier, profile, banking and smokes with no UI and no gameplay caller. Phase S2 adds the skill tree screen (main menu, only while the flag is on) and `SkillRuntime`; only Pyre nodes are buyable and applied, nodes with `pending_field` stay excluded.

## Contract amendment needed (not applied by this ADR)

`GAMEPLAY_CONTRACT.md` section 7, last bullet, must be replaced when this ADR is accepted, for example:

> The v1 slice proves combat risk/reward only. After v1 acceptance a supplementary skill tree may adjust tuning numbers within the budgets of ADR-0027; it never adds moves, never changes Cinder income through tree effects, and never makes waiting or absorbing safer.

The charter non-goal wording and `BL-004` ("progression ADR") need the matching edit. This ADR does not edit either text.

## Consequences

- Positive: a reason to repeat runs, build identity without new moves, data-driven and validator-guarded.
- Cost: every balance number exists twice (A and B), and the budgets must hold with all three Styles maxed. Roughly 10 to 12 days for the full milestone (S1 done in this change).
- Risk: nodes whose target field does not exist yet are kept in data as `pending_field` and excluded from the applied budget until a feature adds the field.
- Rejected: two-of-three Style slotting (owner decision), Cinder gain from tree effects, linear stat ranks.

## Rollout

S1 data layer (this change) then S2 Pyre UI, S3 Vigil (needs `ash-review`), S4 Edge (full replay regression), S5 tuning pass. This ADR is accepted, so S2 onwards may proceed.
