# P5 — Precision defense, posture and souls: phase-gate report (started 2026-12-18)

**Verdict: PASS, by owner decision (2026-12-23).** The owner accepted the automated and bot results as enough to close this phase, as for P3. That decision is the acceptance; it does not turn the open rows below into proof. The gate table and the hand-check list keep their original states.

**Not checked by hand at acceptance:**

- How True and Deflect Issen compare in feel and risk. Owner logs hold 1 Deflect and no Chain Issen.
- A full run of untimed mashing, a run that only waits for Issen, and an offence-only run (P5-F07); only scripts did these.
- Absorbing souls while under attack: no owner absorb was ever interrupted.
- The elite fought with Issen only and with normal offence only.
- No pass line was ever set for blind Dodge or Guard input; the measured rates stand as they are.

**Evidence verdict before the decision: REVIEW (compiled 2026-12-18).** Rules and windows are heavily unit-tested; the accidental-trigger balance gate (P5-F07) and any "feels right" proof need the owner. Not a PASS. Full suite 99/99 on 2026-12-18 (`python scripts/run_smokes.py --jobs 4`); Windows build on Godot 4.8 exported and launched (`build/AshRequiem-0.8.3-win64.zip`, 211 MB exe, headless launch exit 0).

Revision: `main` `b211a5d`.

## Exit-gate checklist (docs/ROADMAP.md)

| Gate item | State | Basis |
|---|---|---|
| True and Deflect Issen distinguishable in input, risk, reward | PARTIAL | `issen_smoke` asserts different kinds, damage and events (true on a cue, deflect only after a Perfect Guard, true works on an unblockable); owner logs have 11 True and 1 Deflect. No human comparison note. |
| Attack mashing does not trigger Issen in prohibited states | PASS (automated), balance gate open | `issen_smoke` as before; `issen_mash_*_smoke` soak real grunts, elite and caster with all five weapons: no input and attack-only mashing give 0 True/Deflect/counter/Chain. Blind Dodge and Guard input does trigger (table below); no pass line is documented. |
| Chain Issen never picks illegal / out-of-bounds targets | PASS (automated) | `chain_issen_targeting_smoke` (occluder, off-screen, camera shake; stubs), `issen_chain_arena_smoke` (real perimeter and corners, camera, grunts and elite: cap, repeat, dead, despawned, passed strike, out of range, window early/late, off-screen). No human chain yet. |
| Elite posture makes Issen a punish | PASS (automated) | `elite_smoke`: posture per hit type, decay, broken state, 2x damage while broken, execution 150 on a broken elite, Perfect Guard +25, Issen damage applied once. |
| Manual absorption costs exposure | PASS (automated) | `souls_smoke`: no vacuum without press, rooted start-up, hit interrupts and drops souls back with no reward, capped heal, flight time by distance, cleanup. |
| Standard offence stays necessary and effective | NOT PROVEN | needs the P5-F07 multi-strategy playtest. |

## Per-feature evidence

| Feature | Automated smokes (assertions read) | Owner sessions (logs) | Not covered / needs owner |
|---|---|---|---|
| P5-F01 precision-window data | `issen_smoke` (cue flag `in_cue`, `get_threat`, window boundaries via locked-out and early cases), `defense_timing_smoke` (Perfect Guard / dodge window boundaries), `elite_smoke` (sweep unblockable, in_cue observed, telegraph windups 0.8/0.35/1.1), `caster_smoke` (`get_threat` and `in_cue` for bolts) | indirectly via the Issen events below | no standalone data-validation test of every attack definition; debug visualisation of windows not checked |
| P5-F02 True Issen | `issen_smoke` (damage, player ends behind enemy, slow-mo engaged and restored, mash and early cases, unblockable), `issen_real_smoke` (real grunt reaches cue then True Issen kills; elite wave) | 11 True Issen across 12 sessions (6 on grunts, 5 on elites); 0 failed attempts are logged, so success rate is unknown | multiple simultaneous incoming attacks, wrong direction/target cases, render-rate matrix; human "intentional, difficult, decisive" judgement |
| P5-F03 Deflect Issen | `issen_smoke`, `deflect_owner_lifecycle_smoke` (owner life, recycle, hit receipts), `issen_deflect_sequence_smoke` (keys only against a real grunt strike: guard released/held, last and first-late tick of the 21-tick window, early attack, plain guard, hit in between, two deflects chaining, all five weapons) | **1 Deflect** and 2 Perfect Guard outcomes total (all 2026-12-16); none in the 12-17 sessions | how it feels, and True against Deflect risk; owner has barely exercised it |
| P5-F04 Chain Issen | `chain_issen_smoke`, `chain_issen_targeting_smoke`, `issen_chain_arena_smoke` | `max_issen_chain` is 0 in every session: **never chained by a human** | a human chain; whether the 42-tick window and the camera response feel right |
| P5-F05 elite posture | `elite_smoke` (see gate table), `tutorial_elite_layout_smoke`, `encounter_smoke` (wave 3 spawns one elite) | elites met in 9 of 12 sessions; 5 Issen on elites | repeated-break/recovery cycle by hand; whether Issen "deletes the encounter" is a feel call |
| P5-F06 souls and absorb | `souls_smoke` (all assertions above), `hud_hints_smoke` (absorb prompt/progress), `jump_smoke` (no jump while absorbing) | `absorb_souls` pressed 94 times; the log does not record soul pickups or absorb outcomes, so success and interruption counts are unknown | unsafe absorb punished by real enemies; scene-reset cleanup beyond the soul-node check |
| P5-F07 balance gate | `p5_precision_balance_smoke` (policy matrix, elite and caster), `issen_mash_*_smoke` (timing-blind input, one file per weapon plus a Dodge-cadence sweep) | none | pass thresholds, offence-vs-defence judgement, tuning notes, multi-strategy playtest. **Cannot be closed from automated tests.** |

## Automation added 2026-12-22 (table re-measured 2026-12-23 with the Dodge rhythm rule)

### Timing-blind input, measured

Dodge rhythm rule (`player_dodge_economy.gd`): a Dodge press cannot True Issen when 2 or more earlier presses inside the last 90 ticks went unanswered by an Issen. The dodge itself is unchanged, the press that lands an Issen is forgiven, hits do not clear the history, and reset/respawn does.

Each cell is 20 s of simulation against two grunts, one elite and one caster. The player is healed and dead enemies are replaced. `attack_mash` and `all_mash` use input seeds 11/29/47, `guard_attack_mash` 11/29, the `dodge_N` sweep 11/29, the rest seed 11. "Cues" counts enemy cue windows opening inside the weapon's Issen range. Rates are per cue; the samples are small (3 to 34 cues).

| Input | katana | gauntlets | twin blades | chain whip | bow |
|---|---|---|---|---|---|
| no input | 0 | 0 | 0 | 0 | 0 |
| attack mash (Light, Heavy, walking) | 0 | 0 | 0 | 0 | 0 |
| all mash: True | 0/20 | 0/20 | 0/10 | 0/17 | 1/26 (4%) |
| all mash: Deflect or counter | 0/20 | 1/20 | 0/10 | 0/17 | 0/26 |
| Dodge every 24 ticks: True | 0/10 | 0/10 | 0/10 | 0/10 | 0/10 |
| Guard held with re-raises + attack mash: Deflect or counter | 3/20 (15%) | 6/17 (35%) | 4/16 (25%) | 5/20 (25%) | 9/17 (53%) |

Katana Dodge-cadence sweep, True Issen per cue: every 12 ticks 0/21, 18 ticks 0/21, 24 ticks 0/10, 32 ticks 0/20, 40 ticks 0/19, 60 ticks 2/15 (13%). Chain links: 0 in every cell.

Larger sample of the same sweep (katana, 32 seeds per cadence), True Issen per cue:

| Cadence (ticks) | 12 | 18 | 24 | 32 | 40 | 60 |
|---|---|---|---|---|---|---|
| before the rule | 4/318 (1.3%) | 19/303 (6.3%) | 46/273 (16.8%) | 92/238 (38.7%) | 49/265 (18.5%) | 49/286 (17.1%) |
| with the rule | 0/324 | 0/323 | 0/323 | 9/287 (3.1%) | 8/284 (2.8%) | 49/286 (17.1%) |

The remaining hits at 32 and 40 are at most the first two presses of a rhythm. A 60-tick rhythm is outside the 90-tick window on purpose: catching it would also refuse a player who dodges twice, a second apart, and then times the third.

No document sets a pass line for the blind Dodge or Guard rows. The contract's words are "Cannot be generated by simply mashing attack through all states", which holds.

### Open design questions (nothing changed)

1. Answered 2026-12-23 by the Dodge rhythm rule above. Left open: a 60-tick rhythm still lands about 1 cue in 6, and a deliberate third Dodge within 90 ticks of two dodges that landed nothing is a plain dodge. Both need a hand playtest.
2. Tapping Guard while mashing attack turns almost every accidental Perfect Guard into a Deflect (bow: 9 of 10). Should the follow-up need something a mash cannot supply?
3. In a corner, the 11 m centre limit stops True Issen on top of the target (same position). If the player already stands past 11 m and strikes outward, the player does not move and ends facing away from the target.
4. The chain window counts physics ticks while Issen slow-motion also slows enemy wind-ups, so a follow-up attacker has to be almost at its cue already. Intended?

## Owner logs, 2026-12-23 14:38 and 14:40 (Campaign, Kane, katana)

| | 14:38 | 14:40 |
|---|---|---|
| True Issen / refused by dodge rhythm | 1 / 1 | 2 / 0 |
| Deflect, Chain, Perfect Guard | 0 | 0 |
| Dodge pressed / denied for no charge | 139 / 25 | 123 / 18 |
| Souls absorbed / lost, HP healed | 21 / 0, 129 | 11 / 0, 69 |

No absorb was interrupted, so absorbing under attack is still unproven. Two runs by one person do not close P5-F07.

## Owner logs, 2026-12-23 16:46 and 16:48 (practice Lab, Kane, chain whip and twin blades)

Both logs are `session_kind: combat_lab`: the menu's ENTER LAB, which has no waves, rewards or records. The scored run is Pause, then 3-Wave Challenge. A third log (16:45) is a 3 s tutorial start.

- True Issen: 0 and 1. No refusal, Deflect or Chain.
- Souls collected: 5 of 19 and 11 of 14; the rest timed out after 8 s. Refused absorb presses: 3 and 7 while busy, 3 and 2 while already absorbing. No absorb was lost to a hit.

## Hand checks not done at acceptance (P5)

No longer required to close the phase. Left unticked because nobody ran them.

- [ ] Mash Light/Heavy/Dodge/Guard for a full Combat Lab run without ever timing anything; record any Issen or Perfect Guard that fired (expected: none).
- [ ] Play one run without ever attacking first (wait for Issen only) and one with offence only; record clear time, damage taken, rank for each. Closes passive-waiting and offence-vs-defence.
- [ ] Land a Chain Issen next to a wall and with a target off screen; record the target chosen and where you ended up. Land one Deflect and one True Issen and note which felt riskier.
- [ ] Absorb souls once safely and once while a grunt is attacking; record the hit taken, souls lost, HP healed.
- [ ] Fight the elite twice: with Issen only and with normal offence only; record time to break and whether the fight felt deleted.

## State bookkeeping

2026-12-23: P5 and all its features are `PASS` in `PROJECT_STATUS.json` by the owner's decision above.
