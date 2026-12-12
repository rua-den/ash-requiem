# Status — 2026-12-12 (UI/animation review lanes, player.gd hardening merged, input and camera fixes)

Human-readable companion to `PROJECT_STATUS.json`. Local `main`, 42 commits ahead of `origin/main`, not pushed. Smoke suite 75/75 (74 smokes + test_runner), `validate_project.py` OK, Windows build `build/windows/AshRequiem.exe` boots headless.

## How the status file is read

The owner ran fast-lane mode (phase gating skipped to reach a playable build sooner). As a result most P3–P7 features exist in code with automated smokes but **no gate report and no manual scenario run**. They are marked `IN_PROGRESS` ("built, awaiting gate"), not `PASS`. Gate features stay `PLANNED`.

| Phase | Built | Still missing to PASS |
|---|---|---|
| P3 Ground combat | Light chain, heavy branches, dash attack, dodge, guard/perfect guard, grunts, 3v1 | P3-F08 tuning gate (human playtest + report) |
| P4 Aerial | Launcher, aerial continuation, slam, juggle limits, readability, dedicated jump | P4-F06 reliability gate |
| P5 Precision & souls | Precision windows, True Issen, Deflect Issen, elite posture, souls with global absorb | P5-F04 Chain Issen now implemented (smoke only, no gate report); P5-F07 balance gate |
| P6 Style & feedback | Style score/decay, presentation pass, Ash Caster, options/performance | P6-F06 full-combat tuning gate |
| P7 Vertical slice | Arena + wave director, 3-wave encounter, results/restart, Windows packaging | P7-F04 physical gamepad test on the packaged exe (owner), P7-F05 final QA, P7-F06 owner acceptance |

## Built beyond the v1 scope (owner request)

Multiple weapons (Requiem Blade, twin blades, gauntlets, Gravechain, Ashen Longbow) with switching and an Armory screen; three characters with kits and stats; CC0 KayKit rigged models and Quaternius weapon models; gothic arena and menu; target lock; dodge afterimage; key/pad rebinding with conflict checks; skill tree (S0-S5 plus Vows) implemented behind the OFF flag `SkillTreeFlags` (`SKILL_TREE_PLAN.md`, `skill_tree_balance.md`).

## Known issues

- No air dash; dodge is ground-only. Afterimage ghosts have no weapon.
- Bow pose verified in captures for Ser Ashcroft only.
- Quaternius Superhero alt model: 3 referenced textures absent from the pack (import warnings).
- `tests/integration/validate_conventions.gd` (was `tests/p0_f03`) T06 expects the old `bootstrap/main.tscn` main scene (outside `run_smokes.py`).

## Next (recommended order)

1. Owner playtest of the new build (art pass, enemy models, arena) and physical gamepad test on the packaged exe; send "đọc log".
2. Skill tree S4 Edge (needs full replay regression per ADR-0027), then S5 Mastery + Vow, Cinder banking on the results screen, Mastery xp. The flag `SkillTreeFlags` is still OFF; nothing ships to players until the owner turns it on.
3. Enemy phase continued: realistic enemy set to match the Quaternius heroes (current enemies are chibi KayKit skeletons), roster, bosses.
4. Gate reports P3-P7, final QA, owner acceptance (v1 done); then [LONG_TERM_ROADMAP.md](LONG_TERM_ROADMAP.md).

## Handoff 2026-12-11 (late)

Local `main` is ahead of `origin/main` (see the header; later merges are local only). Full smoke at that time 60/60, `validate_project.py` OK, build `build/windows/AshRequiem.exe` (140.4 MB) and `build/AshRequiem-0.7.0-win64.zip` rebuilt from this state, headless boot clean. The first `build_windows.py` run after a code change reports "export failed" because Godot prints leak errors at exit and the script treats any ERROR line as failure; running it again succeeds.

Done since the evening handoff (all merged to local main):
- Lock successor only on target death (not on range/screen/LOS loss).
- Skill tree: ADR-0027 ACCEPTED (Cinder cap 200/run, Mastery xp 200/600/1500). S2 Pyre screen and S3 Vigil (UI + runtime hooks, `skill_runtime.gd`) behind the OFF flag. 11 tuning fields added with old-value defaults, all nodes un-pended. Pyre Open Hand is now soul flight speed +1.5, Greater Hold A is max heal per absorb +2, route style bonus 30 (cap 60). Rule: **the tree only buffs, never nerfs**; the validator fails a Pyre/Vigil effect that moves a field against the player. Fixed chain_pulled / issen_kill meta leak on recycled enemies. Edge nodes are not applied yet (S4).
- Art: armor lift, Kagari/Nokori legs covered, slim procedural longbow (Bow_Evil removed); character art pass (plate/cloth/leather/trim materials, per-class silhouettes); gothic arena polish (warm stone floor, ritual circle, contact shadows, bolder props); real rigged enemies (KayKit Skeleton Minion / Warrior / Mage for grunt / elite / caster).

Owner decisions pending:
1. Enemy style: keep the chibi KayKit skeletons, or build a realistic enemy set to match the Quaternius heroes.
2. Hero look: Ashcroft plate is now light lilac-grey (brief said blackened); Nokori's cloak reads almost white; Kagari legs near-black; Warden steel slightly plastic. Say which to push darker or brighter.
3. `readability_smoke` floor check was rewritten for the new floor (mild tile variance, mid-dark, glow <= 1.0); confirm.

Known weak spots: material detail is invisible at the real game camera (silhouette and colour only); capes and tabards may clip the legs while running (only idle poses checked); small pop at enemy windup start (no blend); enemy poses checked in stills only; arena runic circle is busy and the HUD footer overlaps it; 'high' env tier renders darker and more purple; Warden has one sword clip; hitting frames of the Quaternius animator are estimates (0.40-0.55); restart hitch of ~200 ms not solved; headless engine prints "material is null" / leak errors on exit (not script errors); `weapon_visual_smoke` and `flow_sweep_smoke` can fail once under heavy CPU load, pass alone.

Decisions already made (do not re-ask): realistic look over chibi for heroes; 4 classes + skins; Kagari and Nokori are female; Kagari/Nokori/chibi skins stay locked in PLAY; skill tree is a supplementary stat layer (all 3 Styles active, Vows in M1.5, Mastery persists, Temper A/B on tier 2-4); tree only buffs; order: skill tree, then enemy phase.

Owner next steps: playtest the build, send "đọc log" (logs in %APPDATA%/Godot/app_userdata/ASH REQUIEM/playtest_logs), physical gamepad test (P7-F04), gate reports P3-P7, push when happy.

## Overnight log (autonomous, newest last)
- 2026-12-11 23:50 merged lane N: Cinder banking + Mastery xp at run end, results lines (flag OFF, pixel-identical when off). Not done: Vows (multiplier fixed 1.0), farm penalty, xp numbers are consts in `mastery_tracker.gd` for the S5 tuning pass. In flight: tutorial (L), Edge (M), hero palette (P). Queue: `.agent-work/overnight_queue.md`.
- 2026-12-12 00:05 merged lane M: Edge branch live behind the OFF flag (all 3 Styles now buyable/applied when on), replay regression (hash equal to main with empty profile), debug-only `ASH_SKILL_TREE_MAX=a|b` override. Known: Honed Edge buffs all damage (plan says light hits), `jump_smoke` fails by design under the max profile (air budget 7). In flight: tutorial (L), hero palette (P), Edge review, balance sim (Q).
- 2026-12-12 00:45 merged lane L: interactive tutorial (20 steps, live key caps from InputMap, TUTORIAL button with NEW tag, `tutorial_completed` in settings; menu now has 7 buttons). Edge review found 1 blocker, fixed: the debug `ASH_SKILL_TREE_MAX` override can no longer overwrite the real `user://skills.cfg` (SkillProfile.save no-op on the default path), mastery observer gated on the flag. Honed Edge = all damage +4% (plan text updated). Tutorial notes: dodge/perfect guard/Issen steps need an owner playtest for wording/timing; gamepad skip/quit not tested; no slowed attacker (stock grunt, 0.7 s windup). In flight: hero palette (P), balance sim (Q).
- 2026-12-12 01:00 merged lane P: hero palette darkened with bright accents kept (Ashcroft gunmetal + red tabard/gold, Warden darker satin steel, Nokori warm dark cloak + rust scarf, Kagari lighter leather details + boots), cloth hem clearance so capes/tabards stop clipping legs in run/attack/dodge. Still off: at game-camera size heroes read as dark figures on the mauve floor (Ashcroft darkest; if too dark raise `metal.base` in `ashcroft_plate.tres` 0.27 to ~0.32); hood/scarf tails look like pale spikes when running; capes stick out like boards in lunge/dive. Previews `.agent-work/previews/character_palette/`. In flight: balance sim (Q).
- 2026-12-12 01:20 merged lane Q: balance harness (`python scripts/skill_tree_balance.py --quick`, `tests/tools/balance/`) and verdict `docs/skill_tree_balance.md`. Result: the tree is modest and nothing trivialises a wave, but the felt gain is small: MID about +3-9% kill speed, MAX_A +6-9%, MAX_B -3..+1% (noise +-10% in full-AI fights); target was MID +10-15%, MAX +25-35%. No values changed. Owner decision needed: spend the unused damage budget (0.04 of 0.12 used; +0.02 on each of 3 capstones gives MAX about +14%) or raise the budget (+0.03 on each tier 5 node gives about +20%). In flight: Vows (R), Mastery UI (S).
- 2026-12-12 01:40 merged lanes S and R: Mastery panel/reason lines/NEW tags on the skill tree screen; Vows end to end (5 Vows, picker before the run when the flag is ON, Cinder multiplier with 200 cap, run summary + loadout hash via `VowRun`; empty-vow replay hash unchanged). Full smoke 64/64, build rebuilt (140.5 MB, headless boot clean; first build after a change fails with only engine leak errors, run it twice). Skill tree is now feature-complete behind the OFF flag; remaining items need the owner: balance (see `docs/skill_tree_balance.md`: tree is too weak to feel, pick a buff option), capstones yes/no, per-weapon mastery nodes yes/no, turning the flag on, S5 tuning from real playtest logs. Vows are in memory only (not saved), Early Elite = elite in wave 1 only. Next in queue: character animation polish.
- 2026-12-12 03:00 merged lanes U and T: cloth spring + shared cape seam + wider streamers + hems 3 cm off the thigh at rest; animation polish (`AshPoseLayer` crossfades from the on-screen pose, blend times in `game/animation/anim_tuning.gd`, foot slide warden 50% -> 6% of run speed, enemy windup blends in, `AshBodyPoise` turn lean, breathing, flinch, death ease). Strike fractions were MEASURED and changed (Sword_Attack 0.45 -> 0.255, Punch_Jab 0.40 -> 0.183, Punch_Cross 0.45 -> 0.192, Spell_Simple_Shoot 0.55 -> 0.12): watch that hits still feel in sync. Hero jog cadence is about 18% slower (feet planted) and the grunt uses a slowed run clip above 1.4 m/s: owner look, tune `AshAnimTuning.PACE`, `PACE_SCALE_MIN`, `RUN_FROM`. Still weak: sword trail shows a pale cone, Ashcroft/Warden tabards read as planks from the side, body still snaps when an aimed attack turns facing more than 80 degrees, flinch direction is not the hit direction, guard/dodge/hit/enemy strips not captured, cloth judged only at close-up scale. Full smoke 65/65, build 140.5 MB, headless boot clean.

- 2026-12-12 afternoon: owner review checklist worked through with parallel lanes, all merged to local main. Fighter Select rebuilt (list + one large live preview + stats column, cursor vs chosen outline), live 3D hero on menu/results, hair for Kagari/Nokori and brighter hero materials, tutorial/pause/Controls fixes, sword trail no longer reads the blade before the model mounts the weapon (`process_priority`), `dash_attack` uses the sword strike. `refactor/architecture-hardening-v2` (targeting, dodge, guard, Issen chain, weapons out of `player.gd`, 1552 -> 1224 lines) fast-forwarded into main after an independent review: 6 new fuzz seeds, lock/aim traces, both lab replays, replay hash and 10k-row gap script byte-identical, Win64 export builds. Fixes after the merge, one commit each: camera froze near the E/S walls (boundary colliders counted as occluders), gamepad Start now pauses and restarts after a Training death, held Shift/Ctrl/Alt no longer drop movement/lock/attack presses, held keys resync on focus return and gate release, menu hero stops rendering behind overlays, female hero textures VRAM-compressed with mipmaps. Lock-then-cannot-move report: not reproduced by ~1,800 fuzzed ops; the `move_blocked` log event will show the cause next time (camera freeze and the modifier/focus bugs above were the plausible candidates). Known and left: Fighter Select builds all four fighter scenes on open, one stray CPUParticles3D per arena entry, SSAO and shadow cost (owner art decision), tutorial panel covers the elite at step 16, Stage 3/4 of the hardening plan only audited.

- 2026-12-12 night: hardening v2 stages 3 and 4 merged after independent gates (`playtest_arena.gd` 629 -> 487 lines; `grunt.gd` 911 -> about 742; enemy presenter/airborne/lifecycle modules; arena settlement/style/roster/waves modules; parity traces byte-identical, token-leak fix is the one labelled behaviour change; slice 5 typed enemy tuning deliberately not done). Full smoke 83/83. Owner decisions applied: SSAO kept, brazier reach 10 m -> 7 m and no moon shadow for small props (draw calls 806 -> 747), stronger Warden colour cue. From the owner's playtest log and feel notes: a bow shot no longer lunges toward the enemy (`WeaponDef.lunge_scale`, bow = 0; the generic 0.5/0.8 m melee lunge was applied to ranged shots), Twin Blades heavy orbit lets the held stick move at 0.35 walking speed in its active phase (`CombatAction.active_move_factor`, default 0 = rooted; the log showed up to 4 s rooted while mashing heavy and dodge ignored), Radiant Fists rebuilt as a slim clenched glove (steel vambrace tapering to the wrist, flat shell, four rounded knuckles, `FIST_SCALE` 1.4 instead of a flared barrel at 2.1; the fist halo only shows while charging or flaring, at rest it read as a lantern), camera zoom-in limit 11.0 -> 5.0 (`AshCombatCamera.ZOOM_MIN`). New smoke `weapon_motion_smoke`. **Replay baseline hash is now `dbd6f0cd8c04da935b4675daed5d68aa4af71b532dc1b8244a1d74cb150a93a7`** (was `9b373a3c...de064`; only the bow lunge changed it, verified by turning the fix off). Lock-then-cannot-move: the log showed no blocked movement while locked (22 locks, movement normal); all five `move_blocked` events were inside the Twin Blades heavy orbit.

## Waiting for the owner (nothing autonomous left)

1. Playtest the new exe (tutorial, art, animation, enemy models) and send "đọc log"; physical gamepad test (P7-F04).
2. Skill tree balance: pick a buff option from `docs/skill_tree_balance.md` (tree is too weak to feel: MAX about +6-9% kill speed), decide capstones, per-weapon mastery nodes, and when to turn `SkillTreeFlags` on.
3. Enemy style: chibi KayKit skeletons stay for now; realistic set later.
4. Gate reports P3-P7 need the owner playtest; phases P3-P7 are still IN_PROGRESS.
5. Push local main (about 40 commits ahead of origin) when happy.
