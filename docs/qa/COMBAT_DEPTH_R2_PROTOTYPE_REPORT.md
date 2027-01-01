# Combat Depth R2 — all-five Training prototype gate

Date: 2027-01-02 ICT. OC Dot: GPT-6.2 Astra Ultra; Dev R/E/Range High, UI/UX Max, independent QA Ultra (exact routing). **Local experimental candidate only**, not RC release/closed beta, not persistent arsenal, not final balance or human approval. D4 is deliberately NOT_IMPLEMENTED. Initial plan was local-only; owner explicitly authorized non-force main publication of verified work at 02:14:23 ICT, after local full/QA. Parent Dot handles push/readback separately; no release or RC artifact replacement.

## Source and baseline provenance

- Remote reference `fd835d4785e243daeb07d2e44f61a36dd3503dff`, tree `4b9ab9299962458b20d502d10ccfe99a77994ba0`; original RC source `dcaed712d20d1fc1148a3e3596a08b7ae7f73539` (previous Linux 307/307, unrelated to R2 gate). RC/W5 remains distinct and untouched.
- Approved design SHA256 `63c97fb0f4de9b5d5171d6f98e955d7f9c210a23a41d1fd56e4c8da96d9f14a1`; executed implementation plan `25f330758e1f2cb5685f0d00bb46cfe9e44f4402d8c303d5f9633f7312ff6fc9`. D1–D3 and D5 delivered; D4 remains a future owner decision, not authorized for implementation now.
- G1 test-only all-five baseline `34dbab18e025619ae305d53f7243a47f6bd07e62` 588 assertions/119 machine-readable rows. G2 measured KEEP for all original ten; all original `skills/skill_set.tres`, boss limits/progression/campaign resources unchanged. Evidence and exact provisional trial table in [COMBAT_DEPTH_R2_BASELINE.md](COMBAT_DEPTH_R2_BASELINE.md). The only reproduced original input bug was D5 same-tick skill/swap wrong input ownership.
- Separate owner-requested Twin heavy VFX `4c53751d3ebe4c3c9f61cf48aa5ced7dd36c650a` adopted after G1 at local `67690bfdfcdfc680c1a6c38e3861c39962cd253b`; independent QA SHIP source, native render NOT_RUN. No combat timing/damage/hitbox change. Patch hash in baseline report.
- G3 `4890e4f9cb2d45da0ec22248b00b3c67fb44ecc3`, framework isolation/selection, D5 and optional real-contact geometry, callback API. T9–12 separate worktrees then OC sequential merge. All role comparisons are bounded native scripted inputs/actual HitReceiver, not human preference, TTK optimum, full boss wins or global balance; frozen geometry does not claim live AI.

## Implemented behavior and role evidence

| New Training sidegrade (replaces only stated slot) | Trial values | Actual measured role / cost, not final balance |
|---|---|---|
| Vesper **Epitaph Cut** B | 25 HP, 600t CD, planted short/narrow, seam 120t +30 posture | Actual positive hit marks one eligible ordinary elite, actual subsequent lateral normal hit 12 HP +38 posture vs unmarked 12 HP +8; one ordinary receipt, no extra HP. Wrong angle, wall, broken/airborne/getup, stale pooled/dead, swap/reset/expiry do not add a bonus; no boss/raised shield seam. Original Single Point reaches 3.8m for 50 HP where Epitaph whiffs. |
| Moon **Anvil Gate** B | 20 HP, 45 posture, 840t CD, frontal ≤2.5 m | Actual exposed shield recovering: 20 HP/45 posture; raised shield real accepted contact pays 0 HP/0 posture. Native Armor Break70 + Anvil45 produces posture break and existing heavy45 HP; legal swap to Vesper. Original Quake hits front and surround, Anvil misses flank/rear. No free break/launch/phase skip. |
| Twin **Cross Weave** A | two 18HP cuts, 480t CD, actual diagonals .30m radii; no cast displacement | Distinct first-only/second-only contacts and respective fire/ice; actual crossing 42 HP net including one shatter, wall0, actual interruption before ice stage. Original Pass chased 3.125m vs Cross0; side pressure both 42 HP and20 incoming, not superior damage. Actual samples are the source of cue. |
| Mars **Reave Line** B | 18 HP/target, 840t CD, front3.4m, at most3 ordinary eligible bodies, ≤1.25m/12t | Real staggered grunt/caster aligned x±1→0 preserving depth, cap3 of4; ordinary Piercing after legal swap actual HP [42,12]→[0,0]. Native live moving grunt aligned, caster out of lane unhit. Real wall/occupied/floor/receiver/death/stale session refusal; no boss/puppet/elite/lancer forced move; no auto aim. Original Cyclone keeps surround peel, Hook single isolation. |
| Jupiter **Twin Rail** A | two 12HP projectiles, 540t CD, ±.8m same locked heading, one receipt per receiver/volley | Actual separated targets each12 HP, center0; Scatter center36/side0. On one live 3-grunt route Rail side12+12/40 incoming, Scatter center60/20 incoming; center-only Rail0/40 vs original Scatter60/0. Actual one/both rail obstruction, wall and late bow-source attribution, one cap on large/boss receiver. Hold casts/release never recenter. |

References are approved DMC / Onimusha 3 / Bastion design principles, not asset copying or additional controls. Original ten remain available: A/B two slots, at most two equipped weapons, original or matching alternate. Prototype entered explicitly from title **SKILL TRAINING · PROTOTYPE**. No migration, persistent equip/unlock, new upgrade prices, A+/B+ inheritance, real save rewards, enemy resistance, boss gate or other player combat expansion. Kane clean no-power, including no automatic + even with dirty profile; explicit *test-only* max damage1.375, cooldown .68 non-Twin/.85 Twin. Other modes old settings/skills/upgrade authority unchanged.

## Verification receipts (lane evidence, separate from final suite)

| Task | Exact local commit | Native scoped receipts |
|---|---|---|
| T6a session | `0aed464a1ce27724cecdcbf8c533f90f306ef928` | genuine admission/stale marker RED; 70/70 native, focused3/3, six seeded files byte-identical |
| T6b title picker | `9eafa055b9cfdc96a93858379b494bdb756cb710` | missing entry RED, actual legacy Tab order regression fixed; 43/43 exact native, focused12/12 |
| T7 catalog/D5 | `5b2c1e74689a6c4cba9718d66f855a4bd10e5821` | 75 checks/12 actual RED; 149/149 native, exact3/3, common-core5/5 prior; landed original Single Point both 50 HP in explicit clean fixture; actual key order, held pad/re-press, denied switch, cooldown/locked B, true loadout replacement |
| T8 geometry/hooks | `c1754bb9653c5a6610e1f96498bac3451ef1597a` | 48 direct, focused2/2, unit14/14; actual hurtbox contact rather than owner/root LOS, floor/raised socket/blocked shape, per-window geometry and legacy default preserved |
| T9 Vesper/Moon | `cdea95d95e8d93f860d5f510eb84febb6355284c` | 280/280, focused1/1, actual flank receipt before expiry, shield and actual live recovery; lifecycle RED/repair |
| T10 Twin | `43b9ecb7d893938f652844e6d87f9fc885e4c0b7` | 93/93, focused1/1, native intersecting/cancel/wall & real bounded contexts |
| T11 Mars | `89f46de2ee536e388c4c4f284b3e59cc815b79d7` | 298/298, focused4/4, actual stale session movement RED/repair and original Pierce follow-up |
| T12 Jupiter | `246cf0d8b4aa7c413d7941952eb816d6f9116ae4` | 172/172, focused5/5, 16 machine rows, offset contact/cap/obstruction/attribution |
| T13 auto binder | `3e076b6da6f61231da2a059743f3282f4d431000`, test-only attribution `1be9fd0` | genuine missing seam/goal RED 0/1/exit1 zero script errors; GREEN 1/1, direct81/81; all five actual selected skill inputs, zero manual callback installation, native lifecycle and real cross-weapon context |
| T13 extra-five boss | `d0603f79d572865a1df55a7aab0e1919dd693fd2` | direct480/480, 34 frozen scenarios (base and explicit max), three bounded live recovery openings, native phase/cast cap, no forced movement/boss seam/launch |
| T13 mode | `cc6ff9fafea85869aeb89882d0838768b21e3f85` | 188/188 native, exact focused1/1, separate cold process 10/10 (PID47 after warm PID33), actual title choices/kill/absorb/live death/retry/exit, all ordinary modes, real Story Continue, memory-only rematch, authored F6, NG+ save fixture |
| T13 cues/UI | `db6460f53ee1adb136d1132b0620df5048d93d66` | genuine structural RED, GREEN cue63/63 and actual modal60/60, focused6/6; true melee samples/active windows, actual seam/blocked rail, old body clips/legacy title and cues preserved |

Linux Godot 4.8.stable.official.6b1d9928d; Python3.12.16. All passing lane assertions are not canonical total. Original RC and prior hosted CI are separate. Render/physical/FPS NOT_RUN; headless structural and simulated device evidence is not native pixel/human/physical proof. All temporary import churn ignored/archived, no capture/cache artifacts committed.

### Real event credit, no fake rewards

Actual integrated T13 no-power encounter receipts (not theoretical DPS, no equality demand). Status shatter is not a separate offensive Style event; no new hit is emitted by a seam, alignment or cue. Soul kills are base real receiver events; Training has no WeaponMastery observer/banking, progression per-event rules remain in ordinary modes.

| Scenario | Actual non-status/blood receipts | Style hit rows, points | Demon Energy | Kills / souls |
|---|---:|---:|---:|---|
| Epitaph + native ordinary flank | 2/2 | 2, 21.13 | 3.8034 | 0 / 0 |
| Anvil → Single Point | 2/2 | 2, 21.13 | 3.8034 | 0 / 0 |
| Reave → Piercing | 4/4 | 4, 96.4508 (incl 2 ordinary kill rows) | 7.432344 | 2 / two base value1 |
| Cross Weave | 2/2 (3 receiver events incl shatter; actual 42 net HP) | 2, 21.13 | 3.8034 | 0 / 0 |
| Twin Rail | 2/2 | 2, 18.61 | 3.3498 | 0 / 0 |

Raw direct `t13-attribution.log` SHA256 `a580b41d96e8a93682e57cf79467d60929285ef51f1c0015171d4b66c5c604ad`. Separate exact boss witness Varkhan base/max: Epitaph25/34.375, Anvil20/27.5, Cross51/64.5 **including existing shatter15**, Reave18/24.75, Rail12/16.5. Actual live Varkhan Epitaph25 + Issen60, Kagari Cross36 + Issen60, Bragor Anvil actual one plate 3→2 and 0 HP; one alternate each, no kills/souls/no refill, no claim whole boss win. Kagari phases preserve 500/250 and immune zero credit. Gharoth shell and Malachar ward refuse closed and permit actual open contacts. Raised Veyr accepted zero HP/posture. Boss gates and reward authorities unchanged, not artificial direct win.

### Mode isolation, device and UI witnesses

Eight seeded authoritative save files (input/loadout/fighter/profile including paid Chapter Style ledger, mastery, records, chapter style and Veyr): exact SHA256 maps before and after actual prototype, ordinary modes, real Story Continue, memory-only rematch and authored map F6 identical. Native prototype title clicks select two real alternates, actual no-power Epitaph kill and absorb one base soul, native elite opponents kill normally (120 HP lost), death removes hit hooks; genuine pause retry preserves RAM choices only and resets cooldown/HP; exit to title clears. Ordinary Training, Tutorial, LAB, PLAY, Endless, Story/Rematch reject stale alternate token and use original runner/HUD/power. Real Continue retains Veyr run ID/map/checkpoint/cleared groups. Explicit validated NG+ isolated fixture intentionally mutates only Veyr file, then real Continue CP0; no full Finale gate claim. All eight hashes after NG+ fixture equal across separate warm→cold process and cold after. No persisted alternate ID. Engine logs/cache excluded, no protected writer action. Raw maps `mode-save-hashes.json` SHA256 `69d0bb7330809fb0cfa399e27294793c0e3ca3f538fd70c1c319977d86f2e892`.

| Check | Linux headless/structural native input | Windows/physical/native pixels |
|---|---|---|
| Pointer and keyboard selector/all five names, originals restore, alternate actual runner/slots | PASS actual scene/modal | NOT_RUN |
| Simulated gamepad navigation/skill axes and fresh switch input | PASS simulated only | Physical NOT_RUN |
| 1024×768, 1280×720, 1920×1080 focus/bounds/back/confirm, no legacy Tab reorder | PASS Control geometry | Pixel/taste NOT_RUN |
| Four melee cue footprints, Cross true two bands and active window, Epitaph actual positive seam; blocked rail not shown; old cues preserved | PASS geometry/state, no simulated render claim | Glow/occlusion/camera/feel NOT_RUN |
| Windows launch actual extracted executable, GPU FPS / 1% low, Auto vs 1080p 1.0 | NOT_RUN | NOT_RUN |

Raw cue combined `cues-final-detail.log` SHA256 `9f08995a655818273db75f9a0ab765ca8c98d031e99919b1d478c4de71041f92`; boss raw `final-direct.log` SHA256 `2d422649ed13d63c622d88cd1f8d95339aa389e4872ac80d46f069067b2b8b40`.

## Final gate and artifact

- G4 **first** frozen source `16f2db164fe36a2cb2d42b24f89676427ff0628c`, tree `9508969d183f813e0bd0115cd02f887bdcf693aa`. Exact manifest 324 jobs. Canonical first full **323/324, exit1, 2124s**, all jobs exactly once, no script errors, sole actual containment failure (two forbidden weapon-ID literals in shared `player_skills.gd:115/118`). Raw immutable log SHA256 `0e147582818850fdb6e4e1e3ad9dd4d26d10f17ec1efc00cf01c6cfc07fd59da`. Not released or published. Direct RED established both locations over 492 scripts; old containment guard unchanged.
- Corrected scope: effect-owned selection predicates and generic read-only `WeaponRig.skill_projectile_snapshot()` (actual Bow receipt, no concrete rig cast), only 6 source files / 24 additions / 7 deletions, same skill identity and mechanics/tuning. Focused **7/7 exit0**, zero script errors (containment, selected skill, integrated lifecycle, precision, Reave, Twin Rail, cue), 99s, validator OK. Independent QA exact oracle old2/new0; no test weakening, no test changes, source repair approved. Since production changed, new canonical exact source required, not a duplicate of the first source.
- Corrected frozen source `8d609f5ed08c4da4b03bf9a910364e9ab4a3167d`, tree `24e2f631a3c2319fb79a54e332075f61141c9add`. Clean preflight, validator OK. Same exact 324-job manifest (323 playtest + unit runner; 17 new smoke files), SHA256 `442f55c06aedc521fa531284a0432548c34175c996074b5e82b9193387bdfb81`. Corrected canonical **324/324 PASS**, exit0, no script errors, wall2054s (started 2027-01-01 19:24:07 UTC / Jan2 02:24:07 ICT, ended 19:58:36 UTC / 02:58:36 ICT). Raw SHA256 `a65d2b4f2390a42e556a21eba6891c8dabbfc439b6ac5a06061fdd3ce641926b`. All 324 live and summary rows unique/exact against manifest; no missing/extra/duplicates/timeout. `weapon_containment` PASS and all 17 R2 smokes PASS. Independent QA Astra 6.2 Ultra verified exact tree/oracle and both hashes, zero BLOCKER/MAJOR, **SHIP technical scoped Training prototype**. Not human or RC release approval.
- Experimental Windows cross-export **PASS** exact source (no version/preset change), Godot 4.8 official release templates SHA512 `1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307` matched official release checksum. House command `python3 scripts/build_windows.py` exit0, isolated fake HOME and one engine seat, no stale existing ZIP. `R2-prototype-8d609f5e-win64.zip` (project version 0.9.0, Windows Release dev playtest, **experimental** not beta) = 262,962,650 bytes, SHA256 `419b7e30a27ec304179e3a7f40b7d81411030766332772e220efcab87325bc17`. Actual archive CRC clean, fresh extraction; listing below. Raw build SHA256 `f5ecabda614b4ad6a3884d10e183411b27e503c5b97e498adfa853f0f2ff9573`, listing `96fa07732ee97704ea1f9a0990a145442a5e069c652a3cbb7752d032be7d90d`.

| Fresh extracted file | Bytes |
|---|---:|
| `AshRequiem/AshRequiem.exe` | 348,977,776 |
| `AshRequiem/GODOT_ENGINE_NOTICES.txt` | 92,585 |
| `AshRequiem/README-PLAY.txt` | 2,656 |
| `AshRequiem/THIRD_PARTY_NOTICES.md` | 15,629 |

EXE PE32+ x86-64 (GUI), embedded PCK preset; SHA256 `18df0f5f128e1b1768ba198b38bf90e05396c208440c027dd3df33a9f4ca664b`. Linux export/CRC and executable signature are **not** Windows boot, no native launch/roster claim. Frozen RC artifact remains separate, no release/overwrite. Owner explicitly authorized verified source/docs non-force main publication, parent final readback pending. This receipt is a docs-only commit after the tested source; tested source/tree above, docs receipt Git identity separate. Paired spec and plan stored verbatim (original local-only instruction superseded only for publication by later owner request). Their original Markdown trailing line-break/blank whitespace is retained intentionally to preserve approved exact SHA256 bytes; source and new report/handoff diffs are clean.

**Playing the experimental build:** choose `SKILL TRAINING · PROTOTYPE` on title, select 1–2 weapons and matching alternate A or B. Actual other slot remains original, use existing ;/P or right-stick horizontal. Retry retains RAM choice and clears transient cooldown/state; title exit discards. It is intentionally unscored; normal Campaign/Lab retain original ten and existing saved progression. As with any development build, keep a separate test profile/backup for ordinary campaign experimentation; do not replace W5 RC ZIP.

## Outstanding owner review

- Frozen RC W5 owner play remains separate/pending, no new RC release. Experimental Training later: owner tries all five, original-vs-alternate choice reason, actual camera readability, input risk/payoff and balance feedback. Native rendering/physical controller/Windows exe launch/GPU FPS/human taste are unresolved if unavailable on cloud. Whole Part I Vesper-only viability NOT_RUN; no claim from bounded/fixture tests.
- D4 persistence/equip/upgrade/economy, reserve five, progression and enemy/encounter depth require later design approval. No automatic expansion or release. Parent Dot publishes verified work to remote main under later owner authority; source/docs SHA mapping and readback reported separately if connector changes commit IDs. AIE quota not measured.
