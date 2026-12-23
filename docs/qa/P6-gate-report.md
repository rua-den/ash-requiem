# P6 — Style, feedback, second enemy and performance: phase-gate report (started 2026-12-18)

**Verdict: PASS, by owner decision (2026-12-23).** The owner accepted the automated and bot results as enough to close this phase, as for P3. That decision is the acceptance; it does not turn the open rows below into proof. The gate table and the hand-check list keep their original states.

**Not checked by hand at acceptance:**

- A scored 3-Wave Challenge played by a person: rank, time and rewards come from the bot.
- Farming one move against varied play, by hand.
- Readability of telegraphs and the locked target with Effects High.
- What the caster adds to a fight, in the owner's words.
- Frame time on the packaged exe or any reference machine. GPU 25 ms at 1080p with Effects High is still unexplained.
- The written tuning notes of P6-F06. The numbers are accepted as they are, not tuned from play.

**Evidence verdict before the decision: REVIEW (compiled 2026-12-18).** Rules and settings are covered by smokes; the full-combat tuning notes (P6-F06), the reference-hardware performance gate and any readability-with-effects judgement are not done. Not a PASS. Full suite 99/99 on 2026-12-18 (`python scripts/run_smokes.py --jobs 4`); Windows build on Godot 4.8 exported and launched (`build/AshRequiem-0.8.3-win64.zip`, 211 MB exe, headless launch exit 0).

Revision: `main` `b211a5d`.

## Exit-gate checklist (docs/ROADMAP.md)

| Gate item | State | Basis |
|---|---|---|
| Repeated safe actions cannot optimally sustain high style | PARTIAL (measured) | `style_farming_smoke` (2026-12-23): one move and chains of up to 5 moves stay at rank A or lower for 20 minutes on fresh targets (see below). Longer fixed rotations are not treated as repetition; no human session yet. |
| Issen contributes strongly without rewarding passive waiting | PARTIAL (scripted) | `style_farming_smoke`: 3 min of only waiting peaks at rank C (Perfect Guard every 3 s), D (True Issen every 5 s) or B (True Issen plus its kill), against SS for varied play in 36 s. No human session compares the two. |
| Effects preserve telegraph and target readability | NOT PROVEN | `readability_smoke` (telegraph "!" vs lock ring vs HP bar, damage-number separation, guard pose) and `enemy_fx_smoke` run with effects on; no eyes-on review with effects High. |
| Second enemy creates a new spatial decision | PARTIAL | `caster_smoke` (behaviour), `caster_mixed_pressure_smoke` (mixed group, numbers below). No role-comparison review; the owner logs contain **no caster events**, so owner exposure is unproven. |
| Reference build meets frame-time and stability gate | NOT PROVEN | Owner Editor sessions: 60 FPS median in the 2026-12-17 Lab runs, 41 FPS median and GPU 22 ms in the Endless session, hitches of 55 to 120 ms in several 2026-12-16 sessions (`worst_frame_ms`). No accepted reference-hardware benchmark and no packaged-exe run on 4.8. |
| Full regression green with presentation enabled and disabled | PARTIAL | Suite 99/99 (effects Normal). `feedback_smoke` covers effects Low/High scaling; there is no suite pass with all presentation switched off. |

## Per-feature evidence

| Feature | Automated smokes (assertions read) | Owner sessions (logs) | Not covered / needs owner |
|---|---|---|---|
| P6-F01 style model | `style_smoke`: config tables, per-event weights, kill/Issen/precision bonus, rank thresholds and names, variety/pressure/novelty, combo window, explain text names factors | style rank is only visible via Results (rank A and B in the two 2026-12-17 Lab wins, from `docs/STATUS.md`); the JSONL has no style events | deterministic replay of an event sequence is only in `tests/integration/deterministic_smoke`; not re-run here. Replay baseline hash not re-run on 4.8 |
| P6-F02 decay and anti-exploit | `style_smoke` (decay grace, idle bottom-out, inactivity drops rank, damage penalty and reset, novelty repeat penalty) | none | repeated-move script against top rank, passive-Issen waiting underperforms, farming protection |
| P6-F03 presentation | `feedback_smoke` (rumble per event, off, persistence, flash scaling by effects level), `audio_smoke` (streams, buses, stems, voice pool and rate limit), `trail_order_smoke`, `enemy_fx_smoke` (sparks, pooled reuse, death ash), `afterimage_smoke`, `readability_smoke` damage numbers | none measured | mechanics-with-effects-off run, licensing check beyond `asset_manifest.csv`, felt force/clarity by owner, real rumble on a pad (deferred) |
| P6-F04 second enemy | `caster_smoke` (above); `encounter_smoke` asserts the Lab spawns 29 grunts, 9 casters, 2 elites (was 9 / 2 / 1 until the 2026-12-23 lengthening) | no caster events logged | role-comparison review, mixed-group review, off-screen behaviour (no off-screen rule test exists, carried from P3) |
| P6-F05 readability, performance, options | `options_smoke` (shake, effects, damage numbers, rumble persist; shake 0 keeps camera still), `display_smoke` (persistence, resolution, render scale, max FPS), `show_fps_smoke`, `perf_enemy_pool_smoke` (no allocation on spawn, node count flat over 12 cycles, median spawn < 5 ms), `hud_redraw_smoke`, `hud_hints_smoke` | 12 sessions of FPS samples (see gate table); no reference-hardware capture | accepted frame-time budget and worst-case mixed encounter capture on the 4.8 build; 100% render-scale sharpness after the 4.8 change is unconfirmed by eye (STATUS) |
| P6-F06 tuning gate | all of the above | none | frozen tuning set, written combat playtest script, notes for ground/air/precision/souls/style/mixed/performance/reset. **Cannot be closed from automated tests.** |

## Automation added 2026-12-23 (no game code changed)

### Style farming (`style_farming_smoke`)

**Later change:** the chain memory is five steps since `a31a3f0`; this section was measured with four. See "Five-move loop rule" below.

Loop rule (numbers in `StyleConfig`): a scoring action (one per attack however many enemies or hit windows it has; kills and precision events excluded) is predictable when it repeats the previous one, or when the step from the previous action to it is among the last 4 steps between different actions. With 5 of the last 6 predictable, play is a loop (one move, or a chain of up to 4 moves): gains are scaled by 0.40 (0.65 before the retune at the end of this report), they stop at 700 points (mid A) and points above that drain at 150 per second. A Perfect Guard or Issen is never scaled or capped and lifts the loop state until the next action. `reset()` and decay back to rank D clear the memory.

Scripted StyleMeter streams, 3 minutes each, one event every 0.5 s:

| Stream | End points before / after | Peak rank before / after |
|---|---|---|
| one move, one target | 139 / 99 | C / D |
| one move, new target every 4 hits | 833 / 551 | A / A |
| varied moves, dodge and kill | 1800 / 1800 | SS / SS (first at 36 s, unchanged) |
| only Perfect Guard every 3 s | 242 / 242 | C / C |
| only True Issen every 5 s | 0 / 0 | D / D |
| True Issen and its kill | 371 / 371 | B / B |

One move, one move with a dodge every fifth action, and chains of 2, 3 and 4 moves, every 8 or 30 ticks on fresh targets for 20 minutes: all end at 700, peak A. Before, one move every 8 ticks reached SS at 75 s. One move with a precision event every tenth action for 20 minutes ends at about 800 to 850 and never reaches S. An SS earned with varied play falls below S within ten seconds of grinding one move.

Real player against passive grunts, 20 s per cell (points, peak), before / after:

| Weapon | Light mash | Heavy mash | Varied script | Varied / best mash |
|---|---|---|---|---|
| katana | 375 B / 300 B | 134 C / 117 C | 447 B / 447 B | 1.19 / 1.49 |
| gauntlets | 506 A / 383 B | 139 C / 112 C | 548 A / 548 A | 1.08 / 1.43 |
| bow | 249 C / 175 C | 146 C / 115 C | 488 B / 488 B | 1.95 / 2.79 |

Cinder banking reads the peak rank (S and SS pay 1.25, A pays 1.1, lower pays 1.0); the economy is not changed. A loop can now bank at most the A rate where a long grind could bank 1.25. A light-only gauntlet run of this length drops from 1.1 to 1.0.

### Caster with grunts (`caster_mixed_pressure_smoke`, 40 s each, player only walks)

| Director setting | Bolts | Grunt strikes | Strike and bolt together (share of threatened time) | Most threats at once | Shots starting off screen |
|---|---|---|---|---|---|
| wave 2 (1 token) | 11 | 4 | 0% | 1 | 0/11 |
| wave 3 (2 tokens) | 16 | 10 | 18% | 2 | 0/16 |

Re-measured after Lab casters were put under attack turns (before: wave 2 20 bolts, 8 strikes, 27%, 3 threats, 1/20 off screen; wave 3 20, 14, 42%, 4, 1/20). Questions 2 and 3 below are closed by that change.

Asserted: threats (strikes, aims, live bolts) stay within the token limit, no shot starts off screen, both roles attack, a bolt never resolves twice, nothing is left after the group dies.

### Open design questions (nothing changed)

1. (Settled: the owner chose five moves on 2026-12-23.) A fixed habit of up to 4 moves (for example three Lights and a Heavy, over and over) counts as a loop and stops at A. Confirm that in play.
2. In the Lab, casters do not take a director token (only the campaign does). Is up to 3 or 4 simultaneous threats inside the contract's "bounded coordination"?
3. A shot can start off screen (about 1 in 20 here). The contract asks for an indicator, audio cue, camera response or rule; none is tested.
4. "Regression with presentation disabled" has no global off switch to test against (Effects has Low, Normal, High). Define what "disabled" means.

## Style retune and owner logs, 2026-12-23 afternoon

R-5-06 is fixed: farming protection is keyed by the enemy's `stable_id`, so a pooled enemy no longer inherits the previous life's penalty. `StyleConfig.loop_gain_scale` went from 0.65 to 0.40 in the same change; the tables above were measured with 0.65. Varied / best single button, 20 s per cell (`style_farming_smoke`):

| Weapon | Before | Key fix only | Fix and 0.40 | Light / varied points now |
|---|---|---|---|---|
| katana | 1.49 | 1.23 | 1.69 | 404 B / 680 A |
| gauntlets | 1.43 | 1.10 | 1.51 | 511 A / 769 A |
| bow | 2.79 | 4.12 | 6.08 | 151 C / 916 S |

Light mashing with gauntlets now peaks at A (it was B) and varied bow play at S (it was B), so Lab payouts that read rank can rise. Not tuned: there is no Lab log yet.

Owner logs (Campaign, Kane, katana): time in rank D / C / B was 62 / 64 / 36 s and 104 / 30 / 37 s, peak rank B in both. Replaying both logs through the new numbers gives no lower score, and the loop scale never triggered. Casters now appear in owner logs (one bolt hit in each run). The first run had no hitch; the second had 15, worst 134 ms, cause not investigated.

## Owner logs, 2026-12-23 16:46 and 16:48 (practice Lab, Kane, chain whip and twin blades)

Both logs are `session_kind: combat_lab`: the menu's ENTER LAB, which has no waves, rewards or records. The scored run is Pause, then 3-Wave Challenge. A third log (16:45) is a 3 s tutorial start.

| | 16:46 | 16:48 |
|---|---|---|
| Play | 85 s, 19 kills, 11 weapon switches | 98 s, 14 kills, 8 switches |
| Hits by move | spread; largest move 19 of 185 | `twin_blades_heavy_orbit` 56 of 198 |
| Peak rank (points) | S (1076) | B (439) |
| Damage taken | 84, all caster bolts (6 hits) | 140, all caster bolts (10 hits) |

Varied play ranked higher, as intended, but the second run also took more hits, which cost rank. Two practice runs do not settle the 0.40 scale or the rewards. Casters were 13 of 22 and 10 of 17 spawns in this practice roster, and did all the damage.

## Bot runs of the scored Lab, 2026-12-23 (not human play)

`python scripts/run_lab_bot.py`: 57 full runs, 0 script errors. The bot can be hit and die, reacts to 60% of threats at the same seeded rate in every habit, and has no skills or Vows. Three seeds per cell, bow 1 to 2. Median Style points gained per minute, hit penalties not included:

| Weapon | Varied | Mashing light | Ratio | Share of time at S or SS, penalties removed (varied / mashing) |
|---|---|---|---|---|
| Katana | 1292 | 784 | 1.65 | 59% / 0% |
| Gauntlets | 1467 | 923 | 1.59 | 70% / 2% |
| Chain whip | 1436 | 976 | 1.47 | 72% / 1% |
| Twin blades | 1143 | 890 | 1.29 | 58% / 4% |
| Bow | 1030 | 313 | 3.29 | 34% / 0% |

Findings, none acted on:
- The loop rule remembers four transitions, so a repeated five-move chain is never a loop. Mashing light with twin blades (a five-move chain) peaked at S in 2 of 3 runs, for about 1% of the time.
- Winning pays about 40 to 51 Cinders whatever the habit; the rank bonus uses the peak rank. Edge Mastery does separate habits with katana (36 against 6).
- Mashing heavy with the chain whip (the grapple) died in wave 1 after about 20 s in 3 of 3 runs.
- Varied gauntlets lost 3 of 3 in wave 3, mashing won 2 of 3. Too few runs to call.

Wins, hits taken and time at S or SS vary a lot between seeds; gained per minute mostly within 10%.

## Five-move loop rule, 2026-12-23 evening (bot, not human play)

`loop_transition_memory` went from 4 to 5 in `a31a3f0`, by owner decision. 60 scored Lab runs per rule on the same code (`446b27c`, Linux, seeds 1 to 3, only that number changed): 0 script errors. Fights are the same under both rules; only the score differs. Median over three seeds, four moves then five:

| Weapon | Habit | % of scoring events looped | Style gained per minute | Peak rank per seed |
|---|---|---|---|---|
| Katana | varied | 0 / 0 | 1292 / 1292 | SS A S / same |
| Katana | normal | 28.6 / 45.5 | 816 / 764 | A A A / same |
| Katana | mash light | 33.6 / 72.5 | 784 / 544 | A A B / A B C |
| Gauntlets | varied | 0 / 0 | 1467 / 1467 | SS SS SS / same |
| Gauntlets | normal | 19.9 / 24.3 | 1250 / 1241 | S A S / same |
| Gauntlets | mash light | 79.6 / 80.4 | 923 / 923 | A A A / same |
| Twin blades | varied | 0 / 0 | 1143 / 1143 | A S S / same |
| Twin blades | normal | 9.9 / 23.9 | 965 / 946 | S S A / S A A |
| Twin blades | mash light | 33.5 / 46.6 | 890 / 792 | S S A / A A A |
| Chain whip | varied | 0 / 1.0 | 1470 / 1460 | SS SS A / same |
| Chain whip | normal | 31.8 / 45.0 | 1019 / 870 | A A B / same |
| Chain whip | mash light | 43.1 / 82.2 | 976 / 704 | A A A / A B A |
| Bow | varied | 15.8 / 20.8 | 971 / 971 | A S A / same |
| Bow | normal | 65.3 / 67.2 | 579 / 574 | B B B / same |
| Bow | mash light | 79.2 / 79.2 | 352 / 352 | C B C / same |

- Mashing heavy is unchanged with every weapon.
- Varied over the best single button: katana 1.65 to 2.37, chain whip 1.51 to 2.07, twin blades 1.29 to 1.44, gauntlets 1.59 and bow 2.76 unchanged.
- Varied bow play is flagged in about a fifth of its events (it was a sixth), with no visible cost in points. Cause not investigated.
- Chain whip heavy mashing after the grapple fix: lives 51 to 112 s and still loses 3 of 3 (about 20 s before).

**The smoke's "varied" script changed with the rule, and had to.** Its katana script tapped the launcher, which never lifted anyone: the recorded moves were the same five ground attacks over and over, with no launcher, air or Slam hit. Under the new rule that is a loop, so its ratio fell to 1.06 against the required 1.4. The script now holds the launcher and really lands the launcher, air attacks and Slam: ratio 2.38 (gauntlets 1.66, bow 4.40, bow not asserted). No threshold was changed. Under the old rule the new script also gives 2.38, so it hides no drop for real varied play.

## Hand checks not done at acceptance (P6)

No longer required to close the phase. Left unticked because nobody ran them.

- [ ] Run Combat Lab three times on the 4.8 packaged exe; record rank, clear time, damage taken, FPS (Show FPS on) and any hitch. Repeat once with Effects Low and once High.
- [ ] Try to farm rank: repeat one safe move for a full wave, then play varied; record the rank reached each way (expected: varied wins).
- [ ] Fight the caster alone, then with grunts and the elite; write one line on the decision it forces (positioning, timing) that the grunt does not.
- [ ] With effects High, check you can still read telegraphs and the locked target; note any moment you could not.
- [ ] Write the P6-F06 tuning notes (one paragraph per pillar: ground, air, precision, souls, style, mixed enemy, performance, reset) and freeze the numbers.

## State bookkeeping

2026-12-23: P6 and all its features are `PASS` in `PROJECT_STATUS.json` by the owner's decision above.
