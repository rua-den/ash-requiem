# Skill tree balance (flag OFF in shipped code)

Question: does a bought tree make the game trivial? Targets from the owner: MID about +10-15% kill speed, MAX about +25-35%, never above +50%, and a grunt wave must not become trivial (damage taken may not fall by more than about 30%).

## How to measure ("spawn 10 creeps, one swing, you know")

```
python scripts/skill_tree_balance.py --quick      # katana only, about 2 minutes, prints the ratio tables
python scripts/skill_tree_balance.py              # full matrix: 4 profiles x 5 weapons x 5 scenarios, about 30 minutes
python scripts/skill_tree_balance.py --reuse      # re-print the last raw results
```

- Harness: `tests/tools/balance/skill_tree_balance.gd`; runner and ratio tables: `scripts/skill_tree_balance.py`; raw lines and `summary.md` land in `.agent-work/balance/`.
- Each run is a child `godot --headless --fixed-fps 60` process on the real arena (real player, grunts, elite, souls, style meter, director with 2 attack tokens) with one fixed seed and a scripted bot. The same run twice gives identical numbers. The flag is switched on only inside the harness (`SkillTreeFlags.enabled` plus `SkillRuntime.profile`), never in shipped code.
- Profiles: EMPTY; MID = tiers 1-3 of every Style, fork A (360 of 1290 Cinders, 28%; `MID4` adds tier 4, 510 Cinders, available with `--profiles`); MAX_A / MAX_B = every node, fork A / fork B, full Mastery.
- Weapons: katana, twin blades, gauntlets, chain whip, bow (the bot holds the stick toward the target, so bow aim works).
- Bot: walks to the nearest enemy, mashes light every 6 ticks (so faster startup / recovery really shows), launcher with air follow-ups, slam, one held heavy per cycle; dodges once per telegraph when an enemy enters its Issen cue; taps absorb when nobody is close. Variants rotate the spawn ring and shift the bot's cycle.
- Scenarios:
  - `dummy`: one grunt with 1e6 health that never attacks, hit for 1500 ticks. The cleanest read of the build's damage rate; the headline "kill speed" below.
  - `passive10`: 10 grunts that never attack (offence in a crowd).
  - `grunts10`: 10 grunts with full AI. `elite6`: 1 elite + 6 grunts. These show damage taken, souls, heal and style, but are chaotic: one tick of difference reorders the brawl, so expect roughly +-10% noise per weapon (8 variants each, median ticks).
  - `windows`: single grunt, guard or dodge pressed 0..34 ticks before the strike; counts the ticks that give a perfect guard, guard, dodge, Issen.
- Kill speed = EMPTY ticks / profile ticks (dummy: damage per tick). Damage taken, souls, heal, style are ratios of sums over all weapons.

## Results (2026-12-12, current `skill_tree.tres`)

Across the five weapons, vs EMPTY. Kill speed shows the geometric mean and the min..max over weapons.

| scenario | profile | kill speed | per weapon | dmg taken | souls | heal | style peak |
|---|---|---|---|---|---|---|---|
| dummy | MID | +8% | -1%..+19% | n/a | n/a | n/a | +14% |
| dummy | MAX_A | +8% | -1%..+19% | n/a | n/a | n/a | +24% |
| dummy | MAX_B | +10% | +4%..+32% | n/a | n/a | n/a | +5% |
| passive10 | MID | +8% | -2%..+18% | -25% (3 dmg avg) | 0% | -8% | +3% |
| passive10 | MAX_A | +8% | -2%..+18% | -25% (3 dmg avg) | 0% | +3% | +9% |
| passive10 | MAX_B | +1% | -14%..+21% | -50% (3 dmg avg) | -3% | +4% | +1% |
| grunts10 | MID | +3% | -12%..+16% | +2% | -1% | -5% | -6% |
| grunts10 | MAX_A | +6% | -3%..+26% | -9% | 0% | +20% | +3% |
| grunts10 | MAX_B | +1% | -7%..+14% | +19% | -1% | +16% | -4% |
| elite6 | MID | +4% | -3%..+7% | +7% | -4% | +2% | +1% |
| elite6 | MAX_A | +9% | -4%..+18% | -20% | -1% | +19% | +9% |
| elite6 | MAX_B | -3% | -10%..+6% | +5% | +3% | +33% | +4% |

Per weapon, kill speed on the dummy (MID / MAX_A / MAX_B): katana -1% / -1% / +5%; twin blades +9% / +9% / +6%; gauntlets +19% / +19% / +4%; chain whip +5% / +5% / +4%; bow +11% / +11% / +32% (steady draw fork B shortens the mid charge).

Deaths of the bot in the full-AI fights (40 runs each): grunts10 EMPTY 0, MID 1, MAX_A 0, MAX_B 0; elite6 EMPTY 3, MID 3, MAX_A 1, MAX_B 2.

Success windows (ticks out of 0..34 that succeed) and defensive numbers, katana (the other weapons differ only by their own guard / Issen base values):

| profile | perfect guard | guard | dodge | Issen | perfect-guard ticks | dodge i-frames | post-hit i-frames | Issen range | Issen slow-mo | chain Issen window | Last Stand heal |
|---|---|---|---|---|---|---|---|---|---|---|---|
| EMPTY | 21 | 12 | 2 | 1 | 20 | 13 | 24 | 3.5 m | 0.25 s | 42 | 0 |
| MID | 22 | 11 | 2 | 1 | 21 | 13 | 26 | 3.8 m | 0.25 s | 42 | 0 |
| MAX_A | 22 | 11 | 2 | 1 | 21 | 13 | 26 | 3.8 m | 0.35 s | 43 | 5 |
| MAX_B | 21 | 12 | 2 | 1 | 20 | 14 | 24 | 3.5 m | 0.25 s | 43 | 5 |

## Verdict

- Nothing exceeds a target, so no value in `skill_tree.tres` was changed. The tree is already modest and only ever buffs.
- Offence: MID is about +8% damage rate (target +10-15%, slightly under), MAX is about +8% to +10% (target +25-35%, far under, and well below the +50% ceiling). MID and MAX_A are identical on offence because every Edge/Pyre/Vigil node above tier 3 is utility (variety, air budget, charge speed on two weapons, route bonus, Issen/Pyre rules), not damage. The only flat damage is `edge_honed_edge` (+4%), plus 1-tick opener and launcher timings.
- Defence: the largest drop in damage taken is -20% (elite6 MAX_A) and the numbers of the other fights move both ways inside the noise, so no profile trivialises a grunt wave (limit -30%). The Vigil gains are small and concrete: perfect guard window +1 tick (20 -> 21, about +5%), Issen range +0.3 m, post-hit i-frames +2 ticks, Last Stand heal 5. MAX_A improves bot survival in the elite fight (1 death in 40 against 3 in 40).
- Souls: MAX heal is about +20% (more per absorb), souls absorbed unchanged.
- Style: peak score +3% to +24% depending on the fight; no runaway.
- Feel: a bought tree is a nudge, never a power curve. "Strong too fast" is not a risk. The opposite risk is that MAX feels unrewarding on offence.

## If the owner wants MAX closer to +25-35% (NOT applied; the instruction was to only reduce)

Only buffs would move MAX up, so these are proposals for a later decision. Note the tree already carries hard budgets (`damage_budget` 0.12 total `character.damage_mult`, `window_budget` 2 ticks, `health_budget` 8; enforced by `SkillTreeValidator` and the tree smoke), and only 0.04 of the 0.12 damage budget is used today.

1. Spend the unused damage budget: add `character.damage_mult` +0.02 to each of the three capstones (`edge_ruinous_chain`, `vigil_unbroken_vow`, `pyre_pyre_ledger`, total +0.10, still inside 0.12). MAX offence about +14%, MID unchanged.
2. Raise `damage_budget` (design decision) and add +0.03 on each tier 5 node: about +20%.
3. Anything near +25-35% needs a second damage source (for example +5% damage while Style is B or higher) and a larger budget; check each step with `--quick`, then the full matrix.

Re-run `python scripts/skill_tree_balance.py` after any value change. The per-node golden smokes (`python scripts/run_smokes.py skill_tree`) pin each value, so update their expected numbers in the same commit.

## Limits of this harness

- One scripted bot, no guard play outside the `windows` scenario; a skilled player gets more from the Vigil nodes than the bot does.
- Full-AI fights are chaotic; only the dummy and passive scenarios resolve differences under about 10%. Treat +-10% in `grunts10` / `elite6` as noise.
- Cinders, Mastery and Vows are not simulated; the profiles are bought instantly.
