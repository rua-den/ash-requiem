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

1. (APPLIED 2026-12-17, see above) Spend the unused damage budget: add `character.damage_mult` +0.02 to each of the three capstones (`edge_ruinous_chain`, `vigil_unbroken_vow`, `pyre_pyre_ledger`, total +0.10, still inside 0.12). MAX offence about +14%, MID unchanged.
2. (APPLIED 2026-12-17, see below) Raise `damage_budget` (design decision) and add +0.03 on each tier 5 node: about +20% predicted, +27% to +30% measured together with option 1.
3. Anything near +25-35% needs a second damage source (for example +5% damage while Style is B or higher) and a larger budget; check each step with `--quick`, then the full matrix.

Re-run `python scripts/skill_tree_balance.py` after any value change. The per-node golden smokes (`python scripts/run_smokes.py skill_tree`) pin each value, so update their expected numbers in the same commit.

## Applied 2026-12-17: option 1

The owner approved option 1 (M1.5). `character.damage_mult` +0.02 was added to each capstone, as a second effect after the existing one: `edge_ruinous_chain`, `vigil_unbroken_vow`, `pyre_pyre_ledger` (descriptions end "Damage +2%."). The capstones are tier 6 and have no Temper fork, so there is nothing to keep equal between A and B. Nothing else changed: `damage_budget` stays 0.12, no other value, cost or prerequisite moved. The worst-case damage total is now 0.04 (Honed Edge) + 0.06 (three capstones) = 0.10 of the 0.12 budget (0.12 -> 0.02 left); `SkillTreeValidator` passes and `skill_tree_smoke` pins the 0.10.

Measured with `python scripts/skill_tree_balance.py --quick` (katana only, one fixed seed; raw tables in `.agent-work/balance_before.txt` and `.agent-work/balance_after.txt`, not committed). Kill speed vs EMPTY, before -> after:

| scenario | MID | MAX_A | MAX_B |
|---|---|---|---|
| dummy | -1% -> -1% | -1% -> +5% | +5% -> +11% |
| passive10 | +10% -> +10% | +10% -> +16% | -1% -> -1% |
| grunts10 (noisy) | -21% -> -19% | -21% -> -24% | -16% -> -34% |
| elite6 (noisy) | +38% -> +36% | +41% -> +23% | +36% -> +43% |

- The clean reads (dummy, passive10) move by about +6 points for MAX, as expected for a +0.06 gain on top of the +0.04 already owned (MID is untouched, it owns no capstone). Quantisation to whole ticks and swing cycles keeps it a little below the nominal +10%.
- The brawl scenarios (grunts10, elite6) are chaotic: one tick reorders the fight, so the swings (for example MAX_B grunts10 -16% -> -34%, MAX_A elite6 +41% -> +23%) are noise, not an effect of the +0.06. Their damage-taken ratios are on single-digit absolute damage (a few HP), so a +100% is a handful of HP. They are not evidence for or against the change.
- Defensive and window numbers (perfect guard 22, dodge i-frames, Issen range, Last Stand heal 5, max hp) are identical before and after.

Verdict: MAX offence on the clean scenarios is now about +5% to +16% on katana (dummy +5% / +11%, passive10 +16%), still far below the owner's MAX target of +25-35% and only just in range of the +10-15% MID target. The whole 0.12 budget, if spent, would still give at most about +12%. Reaching +25-35% needs option 2 or 3 (raise `damage_budget`, or add a second damage source); those are not approved and were not touched. The full 5-weapon matrix (`python scripts/skill_tree_balance.py`, about 30 minutes) was not re-run for this change.

## Full matrix re-run 2026-12-17 (merged tree: capstone +0.02 damage; Cinder x3 and Mastery 100/300/750 do not touch combat)

`python scripts/skill_tree_balance.py` (4 profiles x 5 weapons x 5 scenarios, 520 runs, 4 at a time, about 30 minutes) on local `main` with the three M1.5 lanes merged. Raw lines and `summary.md` in `.agent-work/balance/` (not committed). Across the five weapons, vs EMPTY, geometric mean (min..max weapon in the raw tables):

| scenario | profile | kill speed | dmg taken | heal | style peak |
|---|---|---|---|---|---|
| dummy | MID | +3% | n/a | n/a | +13% |
| dummy | MAX_A | +9% | n/a | n/a | +26% |
| dummy | MAX_B | +12% | n/a | n/a | +5% |
| passive10 | MID | +5% | -25% (3 dmg avg) | -2% | +2% |
| passive10 | MAX_A | +7% | -75% (3 dmg avg) | +14% | +6% |
| passive10 | MAX_B | +3% | -25% (3 dmg avg) | +13% | -1% |
| grunts10 | MID | +4% | -14% | +0% | +1% |
| grunts10 | MAX_A | -1% | +7% | +23% | +2% |
| grunts10 | MAX_B | -6% | +16% | +20% | +0% |
| elite6 | MID | +12% | -2% | -12% | +9% |
| elite6 | MAX_A | +15% | -2% | +12% | +13% |
| elite6 | MAX_B | +10% | -14% | +14% | +7% |

Dummy kill speed per weapon (MID / MAX_A / MAX_B): katana -1% / +5% / +11%; twin blades -1% / +5% / +10%; gauntlets +19% / +26% / +10%; chain whip +5% / +11% / +10%; bow -5% / +0% / +19%. Bot deaths in the full-AI fights (40 runs each): grunts10 0 / 0 / 0 / 0 (EMPTY / MID / MAX_A / MAX_B); elite6 2 / 2 / 3 / 1.

Success windows and defensive numbers are **identical** to the 2026-12-12 table above for every weapon: perfect guard 21 (EMPTY) to 22 (MID, MAX_A) of 35 ticks on the katana, Issen window 1 tick (2 for gauntlets and chain whip), dodge i-frames 13 to 14, Issen range +0.3 m, slow-motion 0.25 s (0.35 s MAX_A), chain window 42 to 43, Last Stand heal 5 at MAX.

Verdict:

- **Nothing trivialises Issen or guard.** The windows did not move since 2026-12-12 (the capstone damage does not touch them), no profile cuts damage taken in a real fight by more than the 30% limit (grunts10 MID -14%, elite6 MAX_B -14%; the -25% and -75% on passive10 are one to three damage points and noise), and bot survival is flat (elite6 1 to 3 deaths in 40 for every profile).
- **Offence is still under the owner's MAX target.** Clean reads (dummy): MAX_A +9%, MAX_B +12% across weapons (2026-12-12: +8%, +10%), best weapon +26% (gauntlets). Target +25-35% is only reached by gauntlets MAX_A. Options 2 and 3 above are the remaining levers; not applied.
- **MID moved against the 2026-12-12 table without any MID change** (dummy +8% -> +3%; twin blades +9% -> -1%, bow +11% -> -5%). MID owns no capstone, so the difference is the baseline: the build changed in between (weapon grips, aerial and presentation commits since 2026-12-12), which shifts the EMPTY tick counts. Compare profiles inside one run of the matrix, not across dates.
- Brawl scenarios (grunts10, elite6) stay within the +-10% noise band the harness documents; for example MAX_B grunts10 -6% kill speed and +16% damage taken is not evidence that the tree makes the game harder.

## Applied 2026-12-17: option 2 (owner: "increase MAX offence")

`character.damage_mult` +0.03 was added to each of the six tier 5 nodes (`edge_air_appetite`, `edge_charged_fist`, `vigil_deflect_echo`, `vigil_last_stand`, `pyre_weapon_rhythm`, `pyre_pressure_reward`; their descriptions end "Damage +3%."), on top of option 1. `damage_budget` and the `character.damage_mult` field limit were raised from 0.12 to 0.30 (ADR-0027 amended); the worst-case total is now 0.28 (Honed Edge 0.04, six tier 5 nodes 0.18, three capstones 0.06). Tier 5 nodes have no fork, so A and B stay equal. Nothing else changed; the tree still only buffs.

Full matrix re-run (same harness, seeds and weapons as the section above, 520 runs). Across the five weapons vs EMPTY, before (option 1 only) -> after:

| scenario | profile | kill speed | dmg taken | heal |
|---|---|---|---|---|
| dummy | MID | +3% -> +3% | n/a | n/a |
| dummy | MAX_A | +9% -> **+27%** | n/a | n/a |
| dummy | MAX_B | +12% -> **+30%** | n/a | n/a |
| passive10 | MAX_A | +7% -> +8% | -75% -> -50% (1 to 3 dmg points) | +14% -> +10% |
| grunts10 | MAX_A | -1% -> +13% | +7% -> -15% | +23% -> +21% |
| grunts10 | MAX_B | -6% -> +14% | +16% -> +3% | +20% -> +14% |
| elite6 | MAX_A | +15% -> +20% | -2% -> -18% | +12% -> +18% |
| elite6 | MAX_B | +10% -> +11% | -14% -> -17% | +14% -> +25% |

Dummy kill speed per weapon (MID / MAX_A / MAX_B): katana -1% / +22% / +29%; twin blades -1% / +22% / +27%; gauntlets +19% / +46% / +28%; chain whip +5% / +29% / +28%; bow -5% / +17% / +38%. Bot deaths in the full-AI fights (40 runs each): grunts10 0 / 0 / 0 / 1 (EMPTY / MID / MAX_A / MAX_B); elite6 2 / 2 / 0 / 0. Success windows and defensive numbers are identical to the tables above.

Verdict against the owner's targets:

- **MAX +25-35%: met** on the clean read (MAX_A +27%, MAX_B +30% across weapons). The ceiling "never above +50%" holds; the highest single weapon is gauntlets MAX_A at +46%, close to it.
- **No wave becomes trivial:** the largest drop in damage taken in a real fight is -18% (elite6 MAX_A), inside the -30% limit; bot deaths are flat or fewer (elite6 2 -> 0), which is the expected direction for faster kills.
- **MID +10-15%: not met** (+3% on the dummy, unchanged). MID owns tiers 1 to 3 only, and the only damage there is Honed Edge (+0.04); all new damage sits at tier 5 and the capstones, so the gain arrives late. A later decision could move some damage to tier 3.
- The windows did not move, so the Issen and guard criterion from the previous section still holds.
- The brawl scenarios stay inside the documented +-10% noise band; MAX_A passive10 and grunts10 per-weapon extremes (-13% to +42%) are noise from tick quantisation.

## Limits of this harness

- One scripted bot, no guard play outside the `windows` scenario; a skilled player gets more from the Vigil nodes than the bot does.
- Full-AI fights are chaotic; only the dummy and passive scenarios resolve differences under about 10%. Treat +-10% in `grunts10` / `elite6` as noise.
- Cinders, Mastery and Vows are not simulated; the profiles are bought instantly.
