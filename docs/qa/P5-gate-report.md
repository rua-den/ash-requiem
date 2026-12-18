# P5 — Precision defense, posture and souls: phase-gate report (started 2026-12-18)

**Verdict: REVIEW (evidence compiled 2026-12-18, owner steps pending).** Rules and windows are heavily unit-tested; the accidental-trigger balance gate (P5-F07) and any "feels right" proof need the owner. Not a PASS. Full suite 99/99 on 2026-12-18 (`python scripts/run_smokes.py --jobs 4`); Windows build on Godot 4.8 exported and launched (`build/AshRequiem-0.8.3-win64.zip`, 211 MB exe, headless launch exit 0).

Revision: `main` `b211a5d`.

## Exit-gate checklist (docs/ROADMAP.md)

| Gate item | State | Basis |
|---|---|---|
| True and Deflect Issen distinguishable in input, risk, reward | PARTIAL | `issen_smoke` asserts different kinds, damage and events (true on a cue, deflect only after a Perfect Guard, true works on an unblockable); owner logs have 11 True and 1 Deflect. No human comparison note. |
| Attack mashing does not trigger Issen in prohibited states | PASS (automated), balance gate open | `issen_smoke`: mash press is a normal dodge, locked out after early dodge, no Issen for a locked-out threat, not ready out of range, no Issen while dead. No random-mash soak over a whole encounter. |
| Chain Issen never picks illegal / out-of-bounds targets | PARTIAL | `chain_issen_smoke` covers window, repeat-target rule, cap, deadline boundaries, reset. Target legality (wall, bounds, off-screen, occlusion) is **not** asserted there; bounds are covered by `arena_bounds_smoke` and `move_blocked_smoke` only for ordinary movement. |
| Elite posture makes Issen a punish | PASS (automated) | `elite_smoke`: posture per hit type, decay, broken state, 2x damage while broken, execution 150 on a broken elite, Perfect Guard +25, Issen damage applied once. |
| Manual absorption costs exposure | PASS (automated) | `souls_smoke`: no vacuum without press, rooted start-up, hit interrupts and drops souls back with no reward, capped heal, flight time by distance, cleanup. |
| Standard offence stays necessary and effective | NOT PROVEN | needs the P5-F07 multi-strategy playtest. |

## Per-feature evidence

| Feature | Automated smokes (assertions read) | Owner sessions (logs) | Not covered / needs owner |
|---|---|---|---|
| P5-F01 precision-window data | `issen_smoke` (cue flag `in_cue`, `get_threat`, window boundaries via locked-out and early cases), `defense_timing_smoke` (Perfect Guard / dodge window boundaries), `elite_smoke` (sweep unblockable, in_cue observed, telegraph windups 0.8/0.35/1.1), `caster_smoke` (`get_threat` and `in_cue` for bolts) | indirectly via the Issen events below | no standalone data-validation test of every attack definition; debug visualisation of windows not checked |
| P5-F02 True Issen | `issen_smoke` (damage, player ends behind enemy, slow-mo engaged and restored, mash and early cases, unblockable), `issen_real_smoke` (real grunt reaches cue then True Issen kills; elite wave) | 11 True Issen across 12 sessions (6 on grunts, 5 on elites); 0 failed attempts are logged, so success rate is unknown | multiple simultaneous incoming attacks, wrong direction/target cases, render-rate matrix; human "intentional, difficult, decisive" judgement |
| P5-F03 Deflect Issen | `issen_smoke` ("deflect ready" after `perfect_guard`, deflect damage, slow-mo restored) | **1 Deflect** and 2 Perfect Guard outcomes total (all 2026-12-16); none in the 12-17 sessions | early/late follow-up and guard-held/released variants; target invalidation; owner has barely exercised it |
| P5-F04 Chain Issen | `chain_issen_smoke` (chain opens at 1, repeat target ineligible, cap, deadline, restart, reset) | `max_issen_chain` is 0 in every session: **never chained by a human** | wall/bounds, off-screen, occluded and dead/ineligible target rules (the ROADMAP gate item) have no test; no owner chain |
| P5-F05 elite posture | `elite_smoke` (see gate table), `tutorial_elite_layout_smoke`, `encounter_smoke` (wave 3 spawns one elite) | elites met in 9 of 12 sessions; 5 Issen on elites | repeated-break/recovery cycle by hand; whether Issen "deletes the encounter" is a feel call |
| P5-F06 souls and absorb | `souls_smoke` (all assertions above), `hud_hints_smoke` (absorb prompt/progress), `jump_smoke` (no jump while absorbing) | `absorb_souls` pressed 94 times; the log does not record soul pickups or absorb outcomes, so success and interruption counts are unknown | unsafe absorb punished by real enemies; scene-reset cleanup beyond the soul-node check |
| P5-F07 balance gate | partial inputs only | none | accidental-trigger suite over a full encounter, offence-vs-defence comparison, passive-waiting test, tuning notes, multi-strategy playtest. **Cannot be closed from automated tests.** |

## Owner manual steps still needed (P5)

- [ ] Mash Light/Heavy/Dodge/Guard for a full Combat Lab run without ever timing anything; record any Issen or Perfect Guard that fired (expected: none).
- [ ] Play one run without ever attacking first (wait for Issen only) and one with offence only; record clear time, damage taken, rank for each. Closes passive-waiting and offence-vs-defence.
- [ ] Land a Chain Issen next to a wall and with a target off screen; record the target chosen and where you ended up. Land one Deflect and one True Issen and note which felt riskier.
- [ ] Absorb souls once safely and once while a grunt is attacking; record the hit taken, souls lost, HP healed.
- [ ] Fight the elite twice: with Issen only and with normal offence only; record time to break and whether the fight felt deleted.

## State bookkeeping

No state change (validator rejects `REVIEW`; scripts are outside this lane). P5-F07 stays `PLANNED`; the other P5 features stay `IN_PROGRESS`.
