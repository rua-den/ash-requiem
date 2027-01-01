# Combat Depth R2 — all-five baseline and first prototype trial parameters

Date: 2027-01-02 ICT. OC (Dot) GPT-6.2 Astra Ultra. Build/measure only; not final balance or release approval.

- Approved design SHA256 `63c97fb0f4de9b5d5171d6f98e955d7f9c210a23a41d1fd56e4c8da96d9f14a1`. Plan updated for reviewed contact/fixture boundaries and baseline D5 test: SHA256 `25f330758e1f2cb5685f0d00bb46cfe9e44f4402d8c303d5f9633f7312ff6fc9`.
- Production reference: `fd835d4785e243daeb07d2e44f61a36dd3503dff` tree `4b9ab9299962458b20d502d10ccfe99a77994ba0`. All baseline smokes use this production tree with test-only lane additions. G1 integrated tests-only SHA `34dbab18e025619ae305d53f7243a47f6bd07e62` tree `a885dc556b623c92a962eba180a5b699aff470fe`, validator OK. Baseline receipts copied before worktree cleanup.
- Separate owner-authorized Twin heavy VFX patch source `4c53751d3ebe4c3c9f61cf48aa5ced7dd36c650a`, patch SHA256 `fe7965e3a5d707d5215c17f1829523d0b7f0098f0c3d65c94c5a949412394cf3`, reviewed presentation-only + 2 existing smoke files, adopted in local `67690bfdfcdfc680c1a6c38e3861c39962cd253b` after G1. Lane 9/9 focused; candidate integrated check at final; native render NOT_RUN. No gameplay timing/hitbox/economy change. The frozen RC/W5 remain untouched, no remote push.
- Linux Godot 4.8.stable official 6b1d9928d, Python3.12.16; seed61, isolated Kane/ronin Normal, no Vows and explicit clean weapon power; max cohorts explicit test-only. Frozen geometry = actual receiver reactions but brains frozen; live = native enemy brains/no refill and bounded input, not human play or proof of whole campaign.

## Lane provenance

| Lane | Exact test-only commit | Checks/rows | Outcome |
|---|---|---:|---|
| Precision | 227027bdeac540fb3849c556395036a1bfaa9d81 | 116/21 | exit0 |
| Control | a610fc657a307424587dd2d016b642393f08e214 | 74/18 | exit0 |
| Range | e5902664a8b8f39104332a79251afa8974ba855c | 71/14 | exit0 |
| Cross/boss | e029b7167c834f89f9d6acf263054e805fb71e5b | 327/66 | exit0 |
| Total (separate lane runs, **not full suite**) | 4 distinct exact trees sharing production reference | 588/119 | four passed, validator OK, no SCRIPT ERROR |

Receipts under ignored local `.agent-work/combat-depth-r2/baseline/`; fresh hashes below. Metrics are actual receiver health loss after resistance/status settlement when recorded; direct hit events and net health totals differ legitimately. Report policies/horizons as bounded comparisons, not optimized TTK.

## Decision for all original skills: KEEP

| Weapon / skill | Baseline observations (not universal superiority) | Decision |
|---|---|---|
| Vesper Riposte | Actual context vs one grunt 45 hit, early ready 0; live PG/Deflect/True separately exercised (True 60 and no damage taken in one case). Two actors context 90 total, max concurrent cue1 (not simultaneous attack proof). Live Varkhan natural answer 45 base/61.875 test-only max. | KEEP; precision timing remains opportunity cost. No claim Riposte OP. |
| Vesper Single Point | 50 HP vs ordinary dash20 at 3.8m; both whiff10m, cooldown retry denied; hit vs whiff swap 31/36 ticks. | KEEP; narrow long opening vs short/zero-lunge alternate. |
| Moon Armor Break | elite HP37.5/70 posture/59 occupied vs max charge HP56.25/55 posture/145 occupied. Live Bragor actual seam 3→2 plates, HP0 difference; no skip. | KEEP; distinct proactive posture. |
| Moon Quake | three elite 31.25 each front and surround, light reaches less; no promised break on raised shield. | KEEP; 360 close control, future alternate focused front. |
| Twin Pass | 2 real cut windows, 1 actual shatter, net42 HP; live elite bounded no_skill/context/ready HP181.75/90/42, damage taken72/18/18. Live Kagari actual phase1 skill36→49.5 max. | KEEP; mobility/element combo, not dominant by damage/time. |
| Ash-Frost Ring | 2 actual targets, both burn/chill, net65 HP; live flank no_skill/context/ready HP120/110/110, damage60/0/0. | KEEP; close group elemental pressure. |
| Mars Hook Pull | real grunt yank and elite anchor, 16 HP; 0.65m near case still actually anchors (existing resource contact reach, not proved regression). Zip switch request with 10t left waited for legal. | KEEP; single isolation, no gratuitous range nerf. |
| Chain Cyclone | 3 geometry hits/90; live peel no_skill/context/ready HP116/120/120, damage75/35/35. | KEEP; 360 peel, not free group alignment. |
| Jupiter Scatter | 5 arrows disperse fan, overlap one nearby 60 HP, real late arrow after switch; live no_skill/context/ready single opportunity 8/36/12 HP, equal20 incoming. | KEEP; fan coverage and close overlap present, not reason to buff/nerf. |
| Piercing Arrow | 4 receivers ×55 vs normal arrow1×8, wall prevents contact, off-axis whiff; limited line niche. | KEEP; alternate is parallel two single trajectories. |

Cross: all six direction pairs native landed/whiff in both cohorts; standard max .68 cooldown, Twin .85; ordinary first direct hit ×1.10, skill plus ×1.25×1.10 where earned; Twin residual status unaffected by raw weapon damage multiplier. Late Scatter no-power: five arrows in flight at swap39, actual bow hit12 at41 with Mars active; max fixture six arrows long-placement whiffs, not dropped attribution. Boss Varkhan, Kagari, Bragor six bounded live openings, never refill or claim full win. No native rendered/human/physical proof. This evidence supports differentiated roles; it **does not** establish a balance defect or global DPS optimum. Do not retune any of the ten just to fill scope. T5 data tuning decision explicitly KEEP, so original resources remain identical. The sole concretely reproduced input defect is D5 below.

### Confirmed D5 defect to fix in T7

Physical B→TAB same tick (also TAB→B same tick) on katana→gauntlets, twin→chain, chain→bow casts incoming B in base even though captured intent old. Outgoing cooling/incoming ready produces old cooldown denial then swap/no cast; opposite silently loses press (both cohorts). Record actual legacy behavior, not desired. D5 approved requires **zero same-tick old-intent casts after accepted switch; a fresh press on next tick casts correct incoming**. No mutation of old/new cooldown for discarded input. Preserve raw baseline. T7 strengthens `r2_baseline_cross_smoke._chord` expectation for same-tick vs next tick, not other rows/metrics.
No other production issue implied by these bounded results.

## G2 trial data receipt — all five alternatives, no permanent unlock/power

These are **initial test-only iteration controls**, not owner-final balance. Commit these data in the authored Resources, then measure intended niche vs original before any further narrow adjustment. Action times in seconds (simulation at 60Hz); cooldown/timing ticks as stated. Keep startup/active/recovery commitment, `hit_cancel_delay=0.1`, `whiff_cancelable=false`, grounded, no invulnerability, no extra guard/swap/cancel, one existing opener followup in legal late recovery. Reuse exact comparator queue pattern constrained by new total duration; first queue ≥0.1 into recovery and last < action end. No bonus plus or automatic progression. T6–8 establish Training strict RAM, no-power and actual geometry before lanes.

| Alternative | Baseline comparator | Trial damage & timing | Geometry/power and special parameters |
|---|---|---|---|
| Epitaph Cut (Katana B) | Single Point 50 / 3m lunge / 600t | 25 HP; 0.18/0.13/0.38; CD600; hitstun0.40, knockback0.8, no launch; current narrow strike not dash | no self movement, arc 3 angles ×3 distances, half-angle18°, radius0.30, min0.7/max1.6, contact0.3; actual wall-clear; seam120t, abs dot≤0.5, +30 bounded posture on same real eligible normal hit, no damage bonus. First valid ordinary nonboss posture-bearing target; LOS bonus-only on ordinary contact, skip broken/airborne/getup without consume. |
| Anvil Gate (Gauntlets B) | Quake 25 / 3m ring / 840t | 20 HP, explicit posture45; 0.40/0.10/0.45; CD840; hitstun .35 vs Quake .9, knockback1.5, no launch | no self movement, radius_m=0, frontal arc half-angle30° five angles × four distances min0.65/max2.5, sphere radius0.4, contact0.3, actual wall-clear. Not direct break of raised Veyr shield; natural exposed posture target payoff. |
| Cross Weave (Twin A) | Pass 18 per beat, 3m dash, CD480 | 18/beat; original .08/.24/.28; windows [0.08,0.17], [0.20,0.32]; CD480; use original hitstun/hitstop/element profiles (actual real hit only), no added knock/launch | stationary, two bands offsets sampled at i=0..8 of segment endpoints (x,z): first (-0.8,0.6)→(0.8,1.6), second (0.8,0.6)→(-0.8,1.6), y=0, radius0.30 each. True separate intersection (0,1.1); first-only/second-only/cross/miss/wall test with tiny hurtbox + real actors. RESET_PER_WINDOW. Trial geometry changes require same cue; never fake. |
| Reave Line (Mars B) | Cyclone 30 / 4m 360° / 840t | 18 HP; .30/.15/.45; CD840; ordinary hitstun .5, knockback 2 for unaligned normal reaction (aligned helper replaces only actual eligible movement), no launch | frontal arc half-angle55°, min0.7/max3.4, 7 angles × 5 distances sphere radius0.45, contact0.3; actual wall-clear. max3 eligible ordinary Grunt/Caster, ≤1.25m bounded lateral toward forward corridor, 12t safe motion; no forced displacement of heavy/boss/airborne, no chain_pulled or extra event, collision/occupancy path checks. |
| Twin Rail (Bow A) | Scatter five 12, CD540 | 2×12 HP, .20/.10/.35; CD540, old fire_time .20, speed34, gravity8, pitch1.5, radius.12, prior hitstun/hitstop, no hop/bash | ±0.80m actual lateral origins, same latched direction, spread0, pierce1, one accepted hit per receiver across this volley; do not recenter blocked rail. Actual ordinary grunt/caster hurtbox radius .5 + arrow .12 leaves small center lane; large body capped once. All regular Scatter/Pierce unaffected. |

No trial tuning of original weapon numbers, Skill Tree, mastery/boss gates, money or save. All other fields inherit compatible original action defaults, explicit new opt-ins only; retain actual authored seven-key payload. If a skill fails role/payoff, data iterate within approved concept with before/after, revert rejected trial; design-altering fallback requires owner.
G2: READY for local Training common framework; no R2 prototype test/result yet. W5 owner RC remains independent.

## Raw receipt integrity (local ignored evidence)

```text
e7478c574ceed6809f5058e1b656439523fcf30c4b478ce7e9ae353200b0ad23  .agent-work/combat-depth-r2/baseline/precision/precision-receipt.log
92b140687485554618f08c8d6c21bd62a2b2da548f350975884713e9be23b1d3  .agent-work/combat-depth-r2/baseline/precision/precision-rows.jsonl
489190b3585f86b76333ce60618916c616e2de9f13429a555a816f5d526348a2  .agent-work/combat-depth-r2/baseline/control/focused.log
9416c3dfec111e8b5728a36d6763f8c2e1ec35cbea46e3b6db98066a5d87d906  .agent-work/combat-depth-r2/baseline/control/control-baseline.jsonl
f672b501002c550e22b31f7bc57cc87d69e9fc6e0bed485ff036d654286e97a5  .agent-work/combat-depth-r2/baseline/range/range-final.log
791f948f6a8646c334da1142c083bd84cb6d99ac8b0723924b68cc8d3d873641  .agent-work/combat-depth-r2/baseline/range/range-baseline.jsonl
c014cff6ec0876ad4a002496971762659116c5dd8468217980beaccf54f85b4d  .agent-work/combat-depth-r2/baseline/cross/cross-receipt.log
22ac2efef6c096963024b99cc28d32ebf784b56cf8c7cb5b467e6c9fa6b18f3d  .agent-work/combat-depth-r2/baseline/cross/cross-rows.jsonl
```
