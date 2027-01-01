# Status — 2026-12-18 (Godot 4.8 build, gate reports P4 to P7 in REVIEW, loading screen; main `003d48e`+, smokes 101/101)

> Cũ. Trạng thái hiện tại: [handoff 2027-01-01](HANDOFF_2027-01-01.md).

Human-readable companion to `PROJECT_STATUS.json`. Local `main` equaled `origin/main` at the last check (`git rev-list --left-right --count main...origin/main` gave 0 0 with `9c2abd5` at the head); everything from the 2026-12-12 handoff and the M1.5 work is committed. Version 0.8.3 (`project.godot`). `python scripts/validate_project.py` OK. Full smoke result: see "Verification" below.

## 2026-12-22 Veyr R03 campaign

- **State:** both Veyr maps (M0 to M6) are integrated. Milestones, limits and Linux evidence: [handoff state](campaign/veyr-r03/HANDOFF_STATE.md), [Linux results](campaign/veyr-r03/LINUX_RESULTS.md).
- **Owner playtest on Windows** (log 17:05, build `692a37a`, route B, 270 s, died in A2): the court winch was pulled from north of the 04c line, so the hammer guard never spawned and CP1 was unreachable without stepping back over the line.
- **Fixed** in `7dcfd12` and `df3b8dd`: an encounter unlocked behind the player now starts, including B4 in reverse and after a walk to the north arch (`veyr_gate_entry_smoke`).
- **Logging** in `015ee67`: campaign logs record interactions, group start/clear/retreat and checkpoints. A death mid-group shows `group_start` then `player_died`, with no retreat row.
- **Verification:** Windows headless on `df3b8dd`, `run_smokes.py --jobs 4` 140/140, `validate_project.py` OK. Not run: hand play of the fix, a Windows export.
- **Next:** owner plays B, then A, then leaves A during A2 and takes B. Watch the fork (about 34 s of hesitation) and the court's west edge (3 falls in a row).

### Day work, 2026-12-23

- **Merged to local `main`** (`fbd78cb`): longer Lab with turn-taking casters, loop rule for Style, dodge-rhythm rule for True Issen, Varkhan hit capsule, assassin cue, Lab payout and Mastery scale, fresh Lab records board, soft Cinder Step and soul visuals.
- **Verification:** `run_smokes.py --jobs 10` 165/165, `validate_project.py` OK, Windows export plus a headless launch of the exe, all at `fbd78cb`. Not run: hand play, a windowed launch, a physical gamepad.
- **Afternoon** (`526329f`): caster bolt visuals, all six P7 MAJOR fixes, live Effects, Godot licence notices, about 32 MINOR fixes, richer playtest log, faster smoke runner. `run_smokes.py --jobs 10` 169/169, `validate_project.py` OK, Windows export and headless exe launch clean. One read-only review per batch, no blocker. Not run: hand play, a windowed launch, a physical gamepad.
- **Gates:** P4 to P7 stay open, mostly for hand play. The list is in [NEXT_SESSION.md](NEXT_SESSION.md).

### Cloud session, 2026-12-23, enemy batch

- **Merged** (`a438370`, on branch `claude/modest-shannon-cd7j37`, not on `origin/main`): skeleton looks for grunt, caster and assassin; the burster and lancer in Endless and ENTER LAB; the second whip grapple fix. Humans stay for elites, Veyr's guards and Varkhan. [Plan and results](ENEMY_VARIETY_PLAN.md).
- **Verification** and candidate: [P7 report](qa/P7-gate-report.md). Not run: Windows suite, exe launch, any GPU timing, hand play of the new enemies.

### Cloud session, 2026-12-23, evening batch

- **Merged** (`6a5e513`, on branch `claude/modest-shannon-cd7j37`, not on `origin/main`): player walls on map two's fall edges, chain whip grapple step fix, main menu description line, five-move Style loop rule. P4 to P6 passed by owner decision.
- **Verification** on Linux and candidate: [P7 report](qa/P7-gate-report.md). Bot numbers for the Style rule: [P6 report](qa/P6-gate-report.md). Not run: Windows suite, exe launch, any GPU timing, a human scored run.

### Cloud session, 2026-12-23, third batch

- **Merged** (`6f10858`, on branch `claude/modest-shannon-cd7j37`, not on `origin/main`): Auto render scale as the default, true percentages for 85% and 70%, a main menu entry for the scored 3-Wave Challenge, a bot tool for the scored Lab.
- **Verification** and candidate: [P7 report](qa/P7-gate-report.md). Bot numbers: [P6 report](qa/P6-gate-report.md). Not run: Windows suite, exe launch, any GPU timing, a human scored run.

### Cloud session, 2026-12-23, second batch

- **Merged** (`20d48e2`, on branch `claude/modest-shannon-cd7j37`, not on `origin/main`): batched playtest log with run-end, soul and hitch evidence; campaign fall protection and safer respawn; Steady Draw fork text, equal loadout cards, display settings saved on Keep.
- **Verification** on Linux: smokes 172/172, validator OK, Windows export, provenance scan. Not run: Windows suite, exe launch, hand play. Details: [P7 report](qa/P7-gate-report.md).

### Cloud session, 2026-12-23 afternoon

- **Merged** (`f7181df`, on branch `claude/modest-shannon-cd7j37`, not on `origin/main`): Style farming per enemy life with a 0.40 loop scale (R-5-06), the owner's painted skill artwork, one steady Armory framing per weapon, a cape seam that stays attached.
- **Verification** on Linux: smokes 169/170 (one font-dependent 1 px check, red before this work too), validator OK, Windows export and a 150 s soak clean. Not run: Windows suite, hand play. Details: [P7 report](qa/P7-gate-report.md).

### Overnight, 2026-12-22 to 23

- **Merged to `main`, pushed by the owner on 2026-12-23** (`d4d80bc`): CC0 enemy models, the assassin in A3, B3 and 05c, P5 Issen coverage, smoke-runner timeout fix, FPS readout fix, B01C seal hand-over scene, rebuilt weapon selection, preview and fighter select screens, gamepad menus, automated coverage for gates P4, P6 and P7. This replaces the "waiting for the owner" notes below; the owner approved the models.
- **Verification:** Windows headless `run_smokes.py --jobs 7` 161/161, `validate_project.py` OK, Windows export plus a headless launch of the exe, all at `d4d80bc`. Not run: hand play, a windowed launch, a physical gamepad.
- **Next:** see [NEXT_SESSION.md](NEXT_SESSION.md).

### Handoff, 2026-12-22 evening

- **Start here in a new session:** [NEXT_SESSION.md](NEXT_SESSION.md).
- **Done:** the gate fix, campaign logging and this status are on local `main` and `work/veyr-r03-integration` (same commit). The owner pushes both.
- **Owner playtest, pending:** use a new campaign for route B. The 17:05 save already has B cleared and the court winch pulled; continuing it, walking from the fork up to the court must bring out the hammer guard.
- **Enemy variety, waiting for the owner:** the skeleton models will be replaced with CC0 ones. Six candidates (guard, caster, shield guard, hammer guard, Varkhan, assassin) are on local branch `art/enemy-model-candidates` (`83c25bb`), images in `.agent-work/previews/enemy-models/`. Not approved, not merged, nothing in the game has changed.
- **After the owner approves the images:** lane A swaps the models without touching damage, hitboxes or timing. Lane B adds the assassin (fast, flanks, lunges, retreats, low health, clear telegraph). It then replaces some common guards in A3, B3 and 05c, keeping the 45 actor IDs.
- **Later:** campaign economy, Kagari as companion and Region II stay parked.
- **Working mode:** the main session only orchestrates; Sonnet lanes write the code.
- **Tooling note:** the global hook `C:/GitHooks/commit-msg` strips `Co-Authored-By` lines, so the required Bifrost trailer is missing from these commits. Left as is for the owner or admin to decide.

## How the status file is read

The owner ran fast-lane mode (phase gating skipped to reach a playable build sooner), and `AGENTS.md` treats phase and status as bookkeeping, not gates. P3 to P6 are `PASS` by the owner's decision, with the parts nobody checked by hand listed in each gate report. P7 is `IN_PROGRESS`.

| Phase | Built | Still missing to PASS |
|---|---|---|
| P3 Ground combat | Light chain, heavy branches, dash attack, dodge, guard/perfect guard, grunts, 3v1 | **PASS by owner direction, 2026-12-17** ([gate report](qa/P3-gate-report.md)); residual risks listed there (no human guard proof, no off-screen rule test, no written feel notes) |
| P4 Aerial | Launcher, aerial continuation, slam, juggle limits, readability, dedicated jump; launcher follow/Space buffering fixed (#65, #66, #74) | **PASS by owner decision, 2026-12-23** ([gate report](qa/P4-gate-report.md)); the hand checks that were not done are listed there |
| P5 Precision & souls | Precision windows, True / Deflect / Chain Issen, elite posture, souls with global absorb | **PASS by owner decision, 2026-12-23** ([gate report](qa/P5-gate-report.md)); the hand checks that were not done are listed there |
| P6 Style & feedback | Style score/decay, presentation pass, Ash Caster, options/performance, Show FPS toggle | **PASS by owner decision, 2026-12-23** ([gate report](qa/P6-gate-report.md)); the hand checks that were not done are listed there |
| P7 Vertical slice | Arena + wave director, 3-wave encounter, results/restart, Windows packaging | P7-F04 physical gamepad test on the packaged exe (owner, ADR-0026), P7-F05 final QA, P7-F06 owner acceptance |

## 2026-12-18 session

- **Engine:** upgraded to Godot 4.8 (scripts default to `D:/stu/gd/Godot/`, CI tag `4.8-stable`, `validate_conventions.gd` expects 4.8.0 and hash prefix `6b1d9928d`). Export templates 4.8 must be installed before `build_windows.py` works (not installed on the dev machine when checked). CI on 4.8 not run yet. Charter, roadmap and feature catalog still say 4.7.2.
- **Dodge wind:** the skeleton-copy afterimage ghosts (a perf hit on heavy models) are replaced by Godot 4.8 `Trail3D` wind streaks (`wind_trail_smoke`).
- **Lock:** now a held button (press acquires, release drops). Hard-lock reach 15 m (about two thirds of the 22 m arena), a lock survives a jump (height gate 7 m, soft aim stays 8 m / 2 m), and while locked attacks, charge releases and bow shots face the target even with the stick pushed elsewhere (`target_lock_smoke`).
- **Perf:** Kagari R34 glTF (~70 MB) loads behind the loading screen and is kept in a static cache; spark pools sized for orbit bursts (bench: 3 mid-fight pool misses and a 22 ms tick became 0 and 6 ms); playtest log now records `character`, `skin`, `model_load` and `spark_pool_misses` on hitches.
- **4.8 visuals:** multi-bounce ambient occlusion on for all levels, screen-space contact shadows on the moon at High effects only (project settings in `[rendering]`). Not yet measured on GPU: playtests showed 13 to 29 ms GPU at Normal, so compare a High session before making contact shadows default. Texture streaming left off (experimental).
- **Render scale:** 100% is native (bilinear); the hi-dpi oversize correction applies only to reduced scales. This was the likely cause of the soft image in the 2880x1620 case; not yet confirmed by eye in a real session.
- **Tutorial:** one device's glyphs at a time (keyboard by default, gamepad after pad input or connect), one key-cap row per action.
- **Settings:** gamepad status row with live button/axis test and rumble test button. Audit found display, shake, effects, damage numbers, FPS, rumble, rebinds and audio wired; there is no camera zoom slider (zoom keys only) and Reset to defaults resets only key bindings. Pad test not tried on a real controller.
- **Armory and loadout art:** no tile boxes behind weapons, arms/greaves/particles hidden on the stage via `prepare_for_display()`, icons re-rendered at 512 px from the real rigs.
- **Roster:** Kagari R34 skin integrated (`feat/kagari-r34-integration`, CC0 inputs recorded in `THIRD_PARTY_NOTICES.md` and `asset_manifest.csv`).
- **Verification:** `python scripts/run_smokes.py --jobs 4` 99/99, `validate_project.py` OK. Not run: Windows build, replay baseline hash, physical keyboard/gamepad. The Godot 4.8 editor rewrites the `project.godot` input map (format only); do not commit that churn.

### Later on 2026-12-18

- **Windows build on Godot 4.8:** `build_windows.py` exported `build/AshRequiem-0.8.3-win64.zip` (130.6 MB, exe 211.4 MB, re-run after the loading screen). Headless launch of the exe exits 0. Not done: a windowed launch, a clean-machine run, the physical keyboard/gamepad proof.
- **Gate reports started:** [P4](qa/P4-gate-report.md), [P5](qa/P5-gate-report.md), [P6](qa/P6-gate-report.md), [P7](qa/P7-gate-report.md), all verdict REVIEW. `PROJECT_STATUS.json` is unchanged: `validate_project.py` rejects the REVIEW state, so a validator change is needed first. New `aerial_route_20_smoke` (20 ground-opener, launcher, air chain, slam routes, katana, 60 FPS) passes 20/20; it covers only the automated half of P4-F06.
- **Owner steps blocking the gates (summary):** P4 20 routes by hand across render rates, readability rubric, a live slam (0 in 12 logged sessions). P5 P5-F07 mash and passive-wait runs, Chain Issen wall/bounds/off-screen cases (untested; `max_issen_chain` 0 in all sessions), Deflect (1 in all sessions). P6 P6-F06 tuning notes, frame-time capture on the 4.8 exe, rank-farming test, no caster events in owner logs. P7 final QA, fresh-player run, clean-machine launch, owner acceptance; gamepad proof deferred to when the owner is home.
- **Open decision, P7:** the roadmap gate asks for a 5 to 10 minute encounter; both Lab wins took about 96 s. Either retune the Lab longer or accept an ADR changing the gate.
- **Loading screen:** `game/ui/loading_screen.gd` hides the arena instantiate, pool prewarm and 8-frame VFX warm-up behind a progress bar (no fake delay; skipped headless). Before: arena instantiate about 1.3 to 1.6 s as one frozen frame, worst first-second frame 262 to 278 ms, 4.7 s on a cold shader cache. After: **not measured** (contention during the lane; `startup_profile.gd` bypasses the loading screen). Per-frame costs (about 600 to 1300 draw calls, `get_nodes_in_group` scans in `damage_number.gd`, the 91 ms kill-time spike) were not touched.
- **Plan workbook:** [`wiki/plan_workbook.html`](wiki/plan_workbook.html), an offline page for the campaign + roguelite plan, active and combo skills, skill-tree review and milestones (autosave, JSON/Markdown export). The owner's direction: campaign and roguelite together; skill tree not yet reviewed. Next-phase options: [NEXT_PHASE_BRAINSTORM.md](NEXT_PHASE_BRAINSTORM.md).
- **Verification:** `python scripts/run_smokes.py --jobs 4` 101/101, `validate_project.py` OK, build exported. Not run: replay baseline hash, physical gamepad.

## P3 closed (2026-12-17)

The owner asked to close the phase; P3-F02 to P3-F08 and P3 are `PASS` in `PROJECT_STATUS.json`, active phase is now P4 (active feature P4-F05). The gate found and fixed one real defect: enemies were clamped to a circle of radius 11 while the player can stand in the square corners, so a cornered player could not be attacked (`AshEnemyMotion.move_clamped` is now square; caster edge and bolt cull follow). New `ground_layout_smoke` covers corner, flat wall, stacked crowd, surround and wall-between layouts. Replay trace hash with the fix equals the hash without it (`163fb4a3...0a94`, mode=off, 1320 ticks); the old baseline below predates later tuning commits and is stale.

## Menu redesign (2026-12-17, owner: too much text, too few images)

All menus were reworked to be image-led and short-texted: main menu, pause, intro card, fighter select (portraits), loadout picker, Armory, Controls & Settings, Vows, Results (rank seal and stat tiles) and the skill tree text. Shared pieces: `AshIcon` (`game/ui/icons/ash_icon.gd`, 37 code-drawn glyphs, no image assets) and `game/ui/menu_kit.gd`. Behaviour, signals and persisted settings are unchanged; smokes that asserted on removed text were updated. `python scripts/run_smokes.py` 98/98, `validate_project.py` OK. Before and after screenshots: `tests/tools/capture/menu_audit_capture.gd` (not run by the smokes). Not checked: a real 1280x720 window (all captures were 1600x900), gamepad navigation by hand, and the effect of per-card fighter portraits on frame time. `CONTROLS & SETTINGS` and `ENABLE SKILL TREE (EDITOR)` kept their long labels because smokes and the tutorial hint use them.

## What changed since 2026-12-12

- **Roster:** two playable fighters, Kane and Kagari (#68). Earlier notes that mention three characters or Nokori are historical.
- **Loadout:** weapons are browsed in two image-first slots with thumbnails (#63); gear fit fixes for Katana, twin blades, gauntlets (grip, neutral axes, scale).
- **Targeting:** hard lock transfers only on confirmed defeat (#64).
- **Aerial:** launcher poses, Space buffering after a confirmed lift, follow grace through recovery (#65, #66, #74).
- **Playtest tooling:** Editor runs export a sanitized shareable log automatically (#67, #71, #72); performance samples carry rendering context (#78); the logger records every authoritative arena kill (#77); persistent Show FPS toggle (#75).
- **Results:** mapped keyboard confirm works on the focused action (#79).
- **Branding:** Ember Crest application icon and Ember Warden helmet adopted, provenance recorded.
- **Skill tree:** discoverable in the Editor behind an explicit opt-in (#69, `SkillTreeFlags`); icon-only tiles (#75). The shipped flag default is still OFF.
- **QA:** [P3-F08 evidence note](qa/P3-F08-ground-combat-playtest.md): headless pressure fixture 8/8, authored 3-wave 6/6, near-wall 8/8, Linux real-GUI Results/retry flow, CI 94/94 on #79.

## Built beyond the v1 scope (owner request)

Weapons (Requiem Blade/katana, twin blades, gauntlets, Gravechain, Ashen Longbow) with switching and an Armory; character kits and stats; CC0 KayKit rigged models and Quaternius weapon models; gothic arena and menu; target lock; dodge afterimage; key/pad rebinding with conflict checks; tutorial; skill tree S0 to S5 plus Vows behind the OFF flag ([SKILL_TREE_PLAN.md](SKILL_TREE_PLAN.md), [skill_tree_balance.md](skill_tree_balance.md), ADR-0027).

## Open items that need the owner

1. Human ground-combat playtest (P3-F08), then gate reports P3 to P7.
2. Physical Windows keyboard and standard-gamepad proof on the packaged exe (P7-F04); native Windows performance qualification. Both are NOT_RUN.
3. Windows Editor frame rate dropped to about 45 to 50 FPS in earlier samples, cause not established; measurement procedure is in the P3-F08 note.
4. Skill tree: MAX offence now measures +27% to +30% (target met), MID about +3% (target +10 to +15%, all new damage is late-tier). Decide whether to move some damage to tier 3, capstones and per-weapon mastery nodes, and when `SkillTreeFlags` ships ON.
5. Enemy style: KayKit chibi skeletons stay for now; realistic set is an M2 decision.

## Known issues

- **Endless run left from Pause (fixed, not yet re-checked by hand):** `PauseMenu._menu` now calls `PlaytestArena.abandon_run()`, which enters the wave, kills and time into the Endless board (`ArenaRunSettlement.record_abandoned`). It also banks Cinders and Mastery at the loss rate (owner: do it all, 2026-12-17; flag-gated like any run). Covered by `run_records_smoke`.
- Windows Editor frame time varied between sessions of the same playtest (see "Playtest 2026-12-17"); the render target was 2880x1620 for a 1920x1080 window.
- Carried over from the 2026-12-12 status, not re-verified on 2026-12-17: no air dash (dodge is ground-only); afterimage ghosts have no weapon.
- `tests/integration/validate_conventions.gd` (outside `run_smokes.py`) T06 now expects `res://game/ui/main_menu.tscn`; run by hand it passes 7/7 (2026-12-17).
- The first `build_windows.py` run after a code change reports "export failed" on engine leak errors only; run it again.
- `weapon_visual_smoke` and `flow_sweep_smoke` can fail once under heavy CPU load and pass alone.
- Four `.import` files under `game/characters/models/third_party/kaykit_skeletons/` show as modified after reimport. They are caches and are not committed.

## M1.5 — Progression (started 2026-12-17)

Scope against [LONG_TERM_ROADMAP.md](LONG_TERM_ROADMAP.md) (owner start order, no ADR needed beyond ADR-0027):

| Item | State on 2026-12-17 |
|---|---|
| Skill tree S0 to S5, Vows, Mastery, Cinder banking | Built, behind OFF flag; replay hash unchanged with an empty profile |
| Versioned save/load profile (`user://skills.cfg`, `SkillProfile.VERSION` 1, corrupt/wrong-version loads empty) | Done |
| Endless mode | Exists (`PlaytestSession.endless`, main menu ENDLESS); records a best only when the run ends in defeat (see Known issues) |
| Local best-score board | Built (`game/progression/records/run_records.gd`, `user://records.cfg`, top 5 for Lab and Endless, BEST / NEW BEST on Results); independent of the flag; `run_records_smoke`. Confirmed end to end in the 2026-12-17 playtest for Lab wins; Endless left via Pause is now recorded (fix after the playtest) |
| Balance pass | Options 1 and 2 applied (owner, 2026-12-17): +0.02 `damage_mult` on each capstone and +0.03 on each of the six tier 5 nodes; damage budget raised 0.12 to 0.30, tree uses 0.28 (ADR-0027 amended). Full matrix: MAX kill speed **+27% (A) / +30% (B)** on the clean dummy read, inside the +25 to +35% target. MID stays about +3% (target +10 to +15%): all new damage is late-tier |
| 30-run progression curve (exit criterion) | Harness built (`python scripts/progression_curve.py`, [progression_curve.md](progression_curve.md)). First measurement missed the plan (Combat Lab 13 to 16 Cinders per run, full tree about 93 runs). **Owner chose Cinder x3 and Mastery thresholds 100/300/750 (2026-12-17, ADR-0027 amended); re-measured: Lab about 42 Cinders per run, full tree about 33 to 39 runs (plan: about 30)** with the bot floor |
| Weapon/character unlock flow | Optional per roadmap, needs an owner decision; not started |

The full balance matrix was re-run on the merged tree twice on 2026-12-17 ([skill_tree_balance.md](skill_tree_balance.md)): Issen and guard windows unchanged and no profile cuts damage taken in a real fight by more than 30%, so "no stat path trivialises Issen or guard" holds; after option 2 the MAX offence is +27% to +30% on the clean dummy read (target +25 to +35%).

M1.5 is **not** closed: the pacing numbers come from bots, not human play, so they need a real-playtest check; Pyre Mastery xp is still slow in Endless (Pyre rank 3 at run 51 to 229); and Endless now out-earns the Lab per run (114 against 42 Cinders at wave 14). The skill tree flag is still OFF.

## Playtest 2026-12-17 (owner, four sessions 17:37 to 17:41, build `5cbcae5`)

Read from the Editor logs in `docs/playtests/` and the user config files. These are measurements of one short session each, not a gate report.

| Session | Mode / loadout | Duration | Kills / wave | Damage taken | FPS median (min) | Result |
|---|---|---|---|---|---|---|
| 1 | Combat Lab, chain whip and gauntlets | 103 s | 13 / 3 | 60 | 60 (9 at startup) | Win, rank A, 96.5 s |
| 2 | Combat Lab, chain whip and gauntlets | 101 s | 12 / 3 | 98 | 60 (38) | Win, rank B, 95.1 s; one 60 ms hitch at the final kill |
| 3 | left from Pause | 39 s | 5 / 2 | 40 | 60 (49) | Not finished |
| 4 | Endless (wave 10), katana and twin blades | 129 s | 32 / 10 | 36 | 41 (38) | Left from Pause, nothing recorded |

- **M1.5 works end to end for Lab wins:** `records.cfg` holds the two Lab wins in the right order (A above B); `skills.cfg` shows 86 unspent Cinders, two nodes owned, Mastery xp Edge 462 / Pyre 177 / Vigil 70. The skill tree opt-in was therefore on.
- **Gap found:** the Endless run was not recorded (see Known issues).
- **Frame time:** sessions 1 to 3 held 60 FPS (GPU 10 to 15 ms). Session 4 ran at about 41 FPS with GPU 22 ms median; GPU time stepped from 13.5 to 22.8 ms mid-session independent of live grunts, state, draw calls (about 600 to 660) or node count, and had crept up across sessions (10.9, 13.0, 14.9 ms). Cause not established (possible GPU down-clocking or another GPU load; unverified). The render target was 2880x1620 for a 1920x1080 window at 3D scale 1.0, so the GPU load is high at baseline.
- **Hitch:** one 60 ms frame at the moment the last enemy died in session 2, when run settlement writes `records.cfg` and `skills.cfg` and builds the Results screen. Possibly related; not proven (session 1 won without a hitch).
- **Combat:** no deaths; 3 True Issen (one on a grunt, two on elites); no guard or perfect guard succeeded (guard pressed 4 times in session 1 with no matching enemy strike); `dodge_no_charge` rejections twice in a row in each of the first three sessions (charges exhausted while mashing dodge); 3 to 9 `buffer_expired` per session.
- **Not answered by the log:** how the fights felt. No feel notes were recorded for this status.

## Decisions already made (do not re-ask)

Realistic look over chibi for heroes; Kane and Kagari are the two playable characters; skill tree is a supplementary stat layer (all 3 Styles active, Vows, Mastery persists, Temper A/B on tier 2 to 4); the tree only buffs, never nerfs; Cinders never depend on tree effects; the tree ships OFF until the owner turns it on.

## Replay baseline

Replay baseline hash: `dbd6f0cd8c04da935b4675daed5d68aa4af71b532dc1b8244a1d74cb150a93a7` (recorded in the 2026-12-12 status after the bow lunge fix; not re-run on 2026-12-17; any change to it needs a labelled reason).

## Verification

2026-12-17, `main` at `9c6940a` plus the status edits only (before any M1.5 lane was merged): `python scripts/run_smokes.py` 94/94 passed (jobs=1, wall 494 s), `python scripts/validate_project.py` OK. Not run: Windows build, replay baseline hash, physical keyboard/gamepad.

All three runs below were made on the working tree before the owner committed it (`7a223c4`, `5cbcae5`); the commits were not re-verified separately. After merging the three M1.5 lanes (records, capstone balance, progression curve): `python scripts/run_smokes.py` 95/95 passed (jobs=1, wall 370 s; the extra smoke is `run_records_smoke`), `python scripts/validate_project.py` OK. `user://records.cfg` was added to `UserConfig.PROTECTED_PATHS`.

After the pacing change (Cinder x3, Mastery thresholds 100/300/750): `python scripts/run_smokes.py` 95/95 passed (jobs=1, wall 304 s), `python scripts/validate_project.py` OK, progression curve re-run (see M1.5).

After the offence change (tier 5 +0.03 damage, damage budget 0.30): `python scripts/run_smokes.py` 95/95 passed (jobs=1, wall 293 s), `python scripts/validate_project.py` OK, full balance matrix re-run (see [skill_tree_balance.md](skill_tree_balance.md)).

After the post-playtest commits (`1c5acd3` katana/twin-blade chain tuning, `4b082e8` air Heavy dive, `755ad61` buffered-input fix, `7f829ab` deferred run-settlement I/O and smaller 3D buffer, `401fa05` and `9c2abd5` abandoned Endless run recorded and banked), `main` at `9c2abd5` equals `origin/main`: `python scripts/run_smokes.py` 97/97 passed (jobs=1, wall 261 s), `python scripts/validate_project.py` OK. After the P3 gate change (square enemy clamp, `ground_layout_smoke`, `validate_conventions` T06): `python scripts/run_smokes.py` **98/98** passed (jobs=1, wall 332 s), `python scripts/validate_project.py` OK, `validate_conventions.gd` 7/7. Not re-run: replay baseline hash, Windows build, physical keyboard/gamepad. The frame-time effect of `7f829ab` (settlement hitch, render target) has not been re-measured in a human session.

## History

Earlier handoffs and the overnight log of 2026-12-11 and 2026-12-12 were condensed into the sections above. Use `git log --since=2026-12-11` and `docs/ARCHITECTURE_LOG.md` for detail.
