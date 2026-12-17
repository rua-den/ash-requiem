# Progression curve (M1.5 exit check, flag OFF in shipped code)

Question (`docs/LONG_TERM_ROADMAP.md`, M1.5 exit): how many runs does the skill tree take at the Cinders a run really banks, and does the 30-run curve play well? `docs/SKILL_TREE_PLAN.md` estimates a decent run banks 30 to 60 Cinders, one branch takes 8 to 12 runs and the whole tree about 30.

Verdict in one line: **at the income a run actually banks (13 to 16 Cinders in the Combat Lab, 19 at endless wave 8, 38 at endless wave 14) the tree takes about 3x to 8x longer than the plan says, and when income is raised to the plan's level the Mastery xp gate becomes the next wall.** Both numbers need a decision before the curve can be called good.

## Applied tuning (owner decision 2026-12-17) and re-measurement

The owner chose Cinder x3 plus Mastery thresholds 100 / 300 / 750 (proposal 1 plus the threshold half of proposal 3 below). Implemented as `CinderBanking.CINDERS_PER_SOUL_VALUE = 3` (grunt 3, elite 9, healing untouched; income still reads the base soul value only, never a tree effect) and `SkillTree.mastery_xp_thresholds = [100, 300, 750]`. Tier costs, Cinder cap 200, loss rate, rank multipliers and Mastery xp sources are unchanged. The sections below this one describe the **pre-change** measurement and are kept as the evidence for the decision.

Re-measured with the same harness and seeds (`python scripts/progression_curve.py`, full run, same day, bot floor):

| source | Cinders per run (mean, min to max) | full tree (runs) | full tree, no Mastery gate | runs idle on Mastery | Mastery rank 3 (E/V/P) |
|---|---|---|---|---|---|
| lab/baseline | 42.0 (39 to 48) | 33 (was 93) | 31 | 8 | 30 / 32 / 33 |
| lab/guard | 39.8 (36 to 42) | 39 (was 98) | 33 | 12 | 32 / 39 / 34 |
| plan/flat45 (control) | 45.0 | 33 (was 66) | 29 | 9 | 30 / 32 / 33 |
| endless@w8/baseline | 57.5 (52 to 60) | 104 | 23 | 91 | 19 / 26 / 104 |
| endless@w14/baseline | 114.2 (105 to 118) | 51 | 12 | 45 | 17 / 14 / 51 |

- **Combat Lab now matches the plan**: about 42 Cinders per run, the whole tree in about 33 to 39 runs (plan: about 30), first node after run 1, first Mastery-gated node (tier 4) after run 5 to 11, and at most 8 to 12 runs idle on a Mastery gate. Mastery is no longer a second bottleneck in the Lab.
- **Endless now out-earns the Lab** per run (114 at wave 14 against 42), because income scales with waves survived and Endless has no soul ceiling. It is still bounded by the 50% loss rate and the 200 cap, and a wave 14 run takes about 2 simulated minutes; whether that pays too well is an owner judgement.
- **Pyre is still the slow Style in Endless** (rank 3 at run 51 to 229): Pyre xp only pays for souls that land while an enemy is alive and the bots absorb between fights. Proposal 4 below was not applied.
- A maxed single run (xp cap 120) can now reach Mastery rank 1 on its own (threshold 100), never rank 2.
- Bots are a floor for skill-dependent income (see Limits), so a human probably progresses faster than these numbers.

## How to run

```
python scripts/progression_curve.py --quick      # 3 lab + 2 endless (wave 8) seeds per bot, about 1 minute
python scripts/progression_curve.py              # 8 lab + 4 endless (wave 8 and 14) seeds per bot, about 5 minutes
python scripts/progression_curve.py --reuse      # re-simulate and re-print from the last raw samples, no arena
python scripts/progression_curve.py --bots baseline --curve all --runs 300
```

- Harness: `tests/tools/balance/progression_curve.gd`; runner and tables: `scripts/progression_curve.py`. Raw lines (`samples.jsonl`, `curves.jsonl`) and `summary.md` land in `.agent-work/progression/`. `GODOT_BIN` overrides the Godot path.
- Phase 1, `phase=sample`: one child `godot --headless --fixed-fps 60` per run on the **real arena** (real player, enemies, souls, style meter, `MasteryTracker`, `RunSettlement`). Combat Lab plays the authored encounter to its end (`game/playtest/encounter/combat_lab.tres`); endless plays the wave formula (`game/playtest/arena_waves.gd:29-44`) to a wave cap, then the bot "dies" there (see Limits). The tree flag is switched on inside the harness only, with an empty profile saved to a temp `user://iso_progression_curve_profile.cfg`; the real `user://skills.cfg` is never read or written. Each run records what the arena settled: base soul value, win or loss, best style rank, Cinders, Mastery xp per Style.
- Phase 2, `phase=sim`: no arena. A simulated career of up to 400 runs. Each run feeds one measured sample (cycled in seed order) through the real `MasteryTracker.settle` on a real `SkillProfile` (so `CinderBanking.bank` and `add_mastery_xp` are the shipped code), then a greedy player buys with `SkillProfile.unlock`: the cheapest legal node first (ties: lower tier, then id), fork A on every forked node, requirements and Mastery rank enforced by `SkillProfile.why_not`. Costs, requirements, tiers, Mastery thresholds and the buyable set are read from `SkillTree.shared()` at run time; nothing is hard-coded, so the other lane's capstone edits show up on the next run. Nodes `SkillRuntime.is_buyable_kind` rejects (pending data) are reported and left out.
- Strategies: `cheapest` (all Styles at once) and `focus_<style>` (a player who commits to one Style and saves Cinders for its next node instead of spending on the others). "One branch" below means the focus strategy; `cheapest` shows the order the three Styles finish when nobody commits. The ungated columns rerun the career with full Mastery from run 1, so the gap to the gated number is the cost of Mastery gating.
- Two bots (same bot as `skill_tree_balance.gd`: walks to the nearest enemy, mashes light, launcher, slam, held heavy, katana only): `baseline` dodges once per telegraph (can land Issens), absorbs only when nobody is close; `guard` holds guard just before a strike (lands perfect guards) and also absorbs with an enemy within 1.5 m.
- Control `plan/flat45`: the plan's midpoint of 45 Cinders per run with the measured lab Mastery xp, so only the Cinder rate differs from `lab/baseline`.
- Determinism: same seeds, same numbers. `--quick` run three times gave byte-identical `samples.jsonl` and table output. One non-tick-driven input had to be neutralised to get there: the default fighter's passive extends the Issen slow-mo by wall-clock milliseconds (`game/characters/kits/ronin_kit.gd:16,22`), which changed tick counts run to run, so the harness switches that kit's `_process` off. Presentation only, no game code touched.

## Per-run income (measured, 2026-12-17)

Cinders = `CinderBanking.bank(base soul value, won, rank)`: loss pays 50%, rank A x1.1, S and SS x1.25, run cap 200 (`game/progression/skill_tree/cinder_banking.gd:6-10`). Souls are worth 1 (grunt, caster) and 3 (elite) (`game/souls/soul_tuning.gd:6-7`). Mastery xp is per Style per run, capped at 120 (`game/progression/skill_tree/mastery_tracker.gd:14`).

| source | runs | wins | base soul value | Cinders mean | min / median / max | Edge xp | Vigil xp | Pyre xp |
|---|---|---|---|---|---|---|---|---|
| lab/baseline | 8 | 8 | 12.9 | 14.0 | 13 / 14 / 16 | 25.4 | 23.5 | 22.9 |
| lab/guard | 8 | 8 | 12.5 | 13.2 | 12 / 13 / 14 | 23.8 | 19.4 | 22.1 |
| endless@w8/baseline | 4 | 0 | 31.8 | 19.0 | 17 / 20 / 20 | 41.5 | 29.0 | 7.2 |
| endless@w8/guard | 4 | 0 | 24.2 | 12.2 | 8 / 15 / 16 | 35.2 | 15.0 | 3.2 |
| endless@w14/baseline | 4 | 0 | 63.0 | 37.8 | 35 / 39 / 39 | 45.8 | 56.0 | 15.0 |
| endless@w14/guard | 4 | 0 | 28.2 | 14.8 | 8 / 15 / 26 | 36.2 | 15.0 | 5.5 |
| plan/flat45 (control) | 8 | 8 | 12.9 | 45.0 | 45 / 45 / 45 | 25.4 | 23.5 | 22.9 |

Why the Combat Lab income is so low: the encounter has 11 grunt-value enemies and one elite (3 + 6 + 3 spawns in `combat_lab.tres`), so the most base soul value one clear can ever hold is 11 x 1 + 3 = 14. The run ends the instant the last enemy dies (`game/playtest/playtest_arena.gd:404-405`), so that last soul is never absorbed: the bot banks 12 to 13 base, and a rank S win tops out at 16 Cinders (observed max 16). **A perfect Combat Lab run cannot reach the plan's 30 to 60**; skill only moves it between about 12 and 16.

Endless: base value per wave is 1, 2, 4, 4, 5, 6, 5, 5, 6 ... (elite every third wave, `arena_waves.gd:37-42`), cumulative 32 by wave 8 and 70 by wave 15. Endless only ends in a defeat, so it always banks at the 50% loss rate. The plan's 30 to 60 corresponds to surviving to about wave 14 through 20 in endless, not to the Combat Lab. The baseline bot reaches wave 14 in about 2 simulated minutes (rank S/SS most runs); the guard bot, which stops attacking while guarding, dies by itself (6 of 8 endless runs ended in death at waves 6 to 12, so its endless income is a real loss-rate income).

## Milestones (run after which the thing is owned)

Greedy buyer, fork A. `first fork` = first tier 2 node (20 Cinders), `first T4` = first Mastery-gated node (rank 1 = 200 xp plus 50 Cinders). Full tree = all 27 buyable nodes, 1290 Cinders (430 per Style). `no gate` = same career with full Mastery from run 1. `>400` = not reached in 400 runs.

| source | strategy | first node | first fork | first T4 | Edge done | Vigil done | Pyre done | full tree | full tree, no Mastery gate | Mastery rank 3 (E/V/P) |
|---|---|---|---|---|---|---|---|---|---|---|
| lab/baseline | cheapest | 1 | 4 | 30 | 75 | 93 | 84 | 93 | 93 | 59/64/66 |
| lab/baseline | focus (best Style) | 1 | 3 | 13 | 65 (Edge) | 70 (Vigil) | 70 (Pyre) | 93 | 93 | 59/64/66 |
| lab/guard | cheapest | 1 | 4 | 31 | 80 | 98 | 89 | 98 | 98 | 64/78/68 |
| lab/guard | focus (best Style) | 1 | 3 | 13 | 69 (Edge) | 80 (Vigil) | 75 (Pyre) | 98 | 98 | 64/78/68 |
| endless@w8/baseline | cheapest | 1 | 3 | 22 | 48 | 55 | 208 | 208 | 68 | 37/52/208 |
| endless@w14/baseline | cheapest | 1 | 2 | 11 | 33 | 27 | 100 | 100 | 35 | 33/27/100 |
| endless@w14/guard | cheapest | 1 | 4 | 28 | 62 | 100 | 273 | 273 | 88 | 42/100/273 |
| plan/flat45 (control) | cheapest | 1 | 2 | 10 | 59 | 64 | 66 | 66 | 29 | 59/64/66 |

The full per-strategy table (every Style focus, every source) is in `.agent-work/progression/summary.md` after a run.

## The 30-run curve: Combat Lab, baseline bot, cheapest strategy

Income cycles through the 8 measured lab samples in seed order. After run 30 the player has banked about 420 Cinders (33% of the tree's 1290), owns 16 of 27 nodes (6 Edge, 5 Vigil, 5 Pyre) and Mastery rank 2 in every Style.

| run | banked | balance | nodes | Edge / Vigil / Pyre owned | Mastery rank E/V/P | Mastery xp E/V/P | bought |
|---|---|---|---|---|---|---|---|
| 1 | 14 | 4 | 1 | 1/0/0 | 0/0/0 | 34/24/24 | edge_honed_edge |
| 2 | 14 | 8 | 2 | 1/0/1 | 0/0/0 | 72/28/48 | pyre_open_hand |
| 3 | 16 | 14 | 3 | 1/1/1 | 0/0/0 | 88/62/69 | vigil_steady_guard |
| 4 | 13 | 7 | 4 | 2/1/1 | 0/0/0 | 116/72/93 | edge_opener_haste |
| 5 | 14 | 1 | 5 | 3/1/1 | 0/0/0 | 136/106/114 | edge_steady_draw |
| 6 | 13 | 14 | 5 | 3/1/1 | 0/0/0 | 162/130/135 |  |
| 7 | 14 | 8 | 6 | 3/1/2 | 0/0/0 | 178/164/159 | pyre_grave_harvest |
| 8 | 14 | 2 | 7 | 3/1/3 | 1/0/0 | 203/188/183 | pyre_quicker_rite |
| 9 | 14 | 16 | 7 | 3/1/3 | 1/1/1 | 237/212/207 |  |
| 10 | 14 | 10 | 8 | 3/2/3 | 1/1/1 | 275/216/231 | vigil_ember_skin |
| 11 | 16 | 6 | 9 | 3/3/3 | 1/1/1 | 291/250/252 | vigil_thin_margin |
| 12 | 13 | 19 | 9 | 3/3/3 | 1/1/1 | 319/260/276 |  |
| 13 | 14 | 33 | 9 | 3/3/3 | 1/1/1 | 339/294/297 |  |
| 14 | 13 | 11 | 10 | 4/3/3 | 1/1/1 | 365/318/318 | edge_launcher_reach |
| 15 | 14 | 25 | 10 | 4/3/3 | 1/1/1 | 381/352/342 |  |
| 16 | 14 | 4 | 11 | 5/3/3 | 1/1/1 | 406/376/366 | edge_twin_cadence |
| 17 | 14 | 18 | 11 | 5/3/3 | 1/1/1 | 440/400/390 |  |
| 18 | 14 | 32 | 11 | 5/3/3 | 1/1/1 | 478/404/414 |  |
| 19 | 16 | 13 | 12 | 5/3/4 | 1/1/1 | 494/438/435 | pyre_richer_souls |
| 20 | 13 | 26 | 12 | 5/3/4 | 1/1/1 | 522/448/459 |  |
| 21 | 14 | 5 | 13 | 5/3/5 | 1/1/1 | 542/482/480 | pyre_slow_embers |
| 22 | 13 | 18 | 13 | 5/3/5 | 1/1/1 | 568/506/501 |  |
| 23 | 14 | 32 | 13 | 5/3/5 | 1/1/1 | 584/540/525 |  |
| 24 | 14 | 11 | 14 | 5/4/5 | 2/1/1 | 609/564/549 | vigil_chip_ward |
| 25 | 14 | 25 | 14 | 5/4/5 | 2/1/1 | 643/588/573 |  |
| 26 | 14 | 4 | 15 | 5/5/5 | 2/1/1 | 681/592/597 | vigil_reach_of_resolve |
| 27 | 16 | 20 | 15 | 5/5/5 | 2/2/2 | 697/626/618 |  |
| 28 | 13 | 33 | 15 | 5/5/5 | 2/2/2 | 725/636/642 |  |
| 29 | 14 | 47 | 15 | 5/5/5 | 2/2/2 | 745/670/663 |  |
| 30 | 13 | 10 | 16 | 6/5/5 | 2/2/2 | 771/694/684 | edge_variety_edge |

Checkpoints of the other curves (same greedy buyer; balance idle = unspent Cinders):

| source | run 5 | run 10 | run 20 | run 30 |
|---|---|---|---|---|
| endless@w14/baseline | 10 nodes, balance 5, Mastery 1/1/0 | 15 nodes, balance 16 | 21 nodes, balance 35 | 23 nodes, balance 221, Pyre rank 1 only (Pyre xp 445) |
| plan/flat45 | 11 nodes, balance 5 | 16 nodes, balance 40 | 18 nodes, balance 390 | 24 nodes, balance 420, rank 2/2/2 |

## Verdict against the plan

| plan estimate | measured (Combat Lab, baseline) | measured (endless wave 14, baseline) | verdict |
|---|---|---|---|
| decent run banks 30 to 60 Cinders | 13 to 16 (ceiling about 16 to 17) | 35 to 39 | Lab income is 2x to 4x below the plan. The plan's range is only reached by surviving endless to wave 14 or beyond. |
| first useful fork is one run away | first node (tier 1, 10 Cinders) after run 1; first fork (tier 2, 20) after run 3 to 4 | run 1 to 2 | Fine. The first purchase lands immediately. The first Mastery-gated node (tier 4) arrives at run 13 (focused) to 30 (spread). |
| one branch 8 to 12 runs | 65 to 84 (focus), 75 to 93 (spread) | 27 to 33 for Edge and Vigil, 100 for Pyre | About 6x to 8x slower in the Lab. Cinders alone would be 430 / 14 = 31 runs; the Mastery rank 3 gate (run 59 to 66) is what pushes one branch to 65+. |
| full tree about 30 runs | 93 (98 for the guard bot) | 100 (35 if Mastery did not gate) | About 3x slower in the Lab; at a Lab run of 5 to 10 minutes (the 5 to 10 minute slice in `AGENTS.md`) that is 8 to 15 hours of play. |
| Mastery gates tier 4 to 6 (rank 1/2/3 = 200/600/1500 xp) | Mastery is not the wall: 0 stalled runs, Cinders bind | Mastery is the wall: 77 of 100 runs have affordable nodes locked behind rank; Pyre rank 3 only at run 100 | Whichever scarce thing is fixed first, the other becomes the bottleneck (see control). |

Control: with the plan's own 45 Cinders per run and the same measured Mastery xp, the full tree still takes 66 runs, not 30. The ungated run takes 29, matching the plan, so the plan's pacing silently assumed about 50 xp per Style per run (1500 / 30) against the measured 23 to 25 in the Lab. In that control 53 of 66 runs hold affordable but rank-locked nodes and up to 475 Cinders sit idle (run 25). Income and Mastery rate have to be tuned together.

Findings:

1. **Income too slow in the Combat Lab** (ceiling about 16 to 17 per run, typical 14). The first 30 runs buy about 1/3 of the tree. A new player sees one node per 1 to 2 runs early on and then one node per 2 to 3 runs (6 nodes in runs 14 to 30). This is a grind curve, not "a reason to play again".
2. **Mastery gating stalls tiers 4 to 6 as soon as income is fixed.** Rank 3 needs 1500 xp; the bot earns 23 to 25 per Style per Lab run (cap 120). Pyre is the worst: in endless the bot earns only 7 to 15 Pyre xp per run (Pyre pays only for souls absorbed with an enemy alive, `mastery_tracker.gd:113-120`, and the bot absorbs when nobody is close), so Pyre rank 3 comes at run 100 to 208.
3. **No Style is left without a path.** Under `cheapest` the three Styles finish within about 20 runs of each other in the Lab; no Style is starved by the greedy order (finish runs 75 / 93 / 84 for the baseline bot). (A Style whose capstone is still pending data would show up in `not buyable`; today all 27 nodes are buyable.)
4. The Cinder cap (200 per run) is never relevant: the highest single run was 39.

## Proposed tuning (NOT applied; each needs an owner decision)

Both axes must move together. Candidate pairs, with the effect predicted from this data (estimates, not re-simulated unless marked):

1. **Income, option A: a separate Cinder value per enemy kind** (a new field next to `grunt_value` / `elite_value`; it does not exist today). Grunt 3, elite 9 leaves healing untouched (`heal_per_value` reads the soul value) and keeps "Cinders come from base soul value only". Lab base about 39, so a rank A win banks about 43 (the plan's 30 to 60). `plan/flat45` is the simulated stand-in: full tree 29 runs if Mastery did not gate.
2. **Income, option B: cut tier costs to about a third** (10/20/35/50/70/120 to about 3/7/12/17/23/40, total about 430). Same effect on the full tree (about 31 Lab runs, Cinders-only) with no change to souls; costs live in `SkillTree.tier_costs` and per node `cost`, and the golden smokes pin them.
3. **Mastery thresholds** 200/600/1500 to about 100/300/750 (`SkillTree.mastery_xp_thresholds`), or raise the xp rates (the per-run cap of 120 is untouched). At the measured 23 to 25 xp per Style per Lab run rank 3 would land at about run 30 to 33 instead of 59 to 66 (estimate: 750 / 24; re-run `--reuse` after editing the tree to confirm). A human who lands perfect guards and Issens reaches Vigil's cap of 120 (12 perfect guards x 5 + 8 Issen strikes x 4 + 5 Issen kills x 6 = 122, `mastery_tracker.gd:25-31`) and so earns much more than this bot; the thresholds should be tuned on human xp, which the bot cannot give.
4. **Pyre xp** pays only with an enemy alive when the soul lands; consider also paying absorbs inside a pressure window after a kill so a bot or player that absorbs between waves is not locked out. Optional.
5. Re-run `python scripts/progression_curve.py` after any change; then re-run `python scripts/skill_tree_balance.py --quick` because a capstone edit can move the guard and Issen windows.

## "No stat path trivialises Issen or guard"

This harness does not measure that half of the exit criterion; it is covered by `docs/skill_tree_balance.md` (2026-12-12): across profiles the perfect-guard window moves 21 to 22 ticks of 35 and the Issen window stays 1 tick, and no profile cuts damage taken by more than about 20% (limit 30%). Because another lane is editing capstone data, that matrix must be re-run on the merged tree before the criterion is signed off.

## Limits (read before trusting the numbers)

- The bots are a floor for skill-dependent income. They never switch weapons (Edge variety xp pays a first use of each weapon), never use Vows, rarely absorb under pressure (Pyre xp) and the baseline bot never guards (Vigil xp only from Issens). A human can earn more Mastery xp and a better rank (so up to about 25% more Cinders) than these numbers; the harness cannot say how much. Treat the Lab and endless income as lower and upper-middle bounds, not as the player average.
- 8 lab and 4 endless seeds per bot and cap: small samples, but the Lab spread is tight (13 to 16 Cinders).
- The endless "death" is forced at the wave cap, with the bot at full health: that is the 50% loss rate applied to a run the player chose to stop, a slight upper bound on what a dying player banks at that wave. The `guard` bot died by itself in 6 of 8 endless runs.
- The Combat Lab is always won by both bots (16 of 16), so the loss path is only exercised through endless.
- Greedy "cheapest legal node first" ignores what a player would pick for usefulness; fork A everywhere. Presets, refunds and respec are not simulated (respec is free and refunds in full, so it does not change the curve).
- The arena logger still writes its usual `playtest_logs/session_*.jsonl` under the user's AppData for every sample run, exactly like `skill_tree_balance.py`; nothing under `docs/playtests` or `user://skills.cfg` is touched.
