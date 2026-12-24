# P7 — Known issues (P7-F05)

Compiled 2026-12-23 against `b1f1a6a` (code identical to `fbd78cb`). Sources: [full review 2026-12-18](../reviews/full-review-2026-12-18.md) (64 findings), [BACKLOG](../BACKLOG.md) "Review leftovers", [STATUS](../STATUS.md), gate reports P4 to P7, and this lane's soak and provenance scan.

Severity is a **proposal**. `[owner]` marks a row where the level is a judgement call, or differs from the review's; the owner decides. Line numbers are at the revision above. "Code" means read in the source; "probe" means reproduced headless on this revision.

**Update, 2026-12-23 evening (`526329f`):** every MAJOR is fixed. Open: the MINOR rows without a "Fixed" mark. QA-01 was recorded later the same day.

## BLOCKER

| ID | Issue | Why | Where | Basis |
|---|---|---|---|---|
| QA-01 | **Recorded on 2026-12-23** from the owner's confirmation (own work, free to use; one made with ffmpeg, one rendered with Godot). Voice and music sources are not itemised. The two cutscene films ship with no source, tool or rights record (picture, voices, music). | Policy sections 1 and 11: unknown material cannot pass P7. | `game/campaign/media/kane_awakening.ogv`, `veyr_intro.ogv`; `game/campaign/README.md:33` records hashes only | `scripts/scan_provenance.py` on the release zip |
| QA-02 | **Fixed in `e3d917a`.** The shipped notices have no Godot Engine MIT licence text (nor the engine's bundled third-party notices). | Policy section 11 fails P7 on missing notice text; the exe embeds the engine. | `THIRD_PARTY_NOTICES.md` | scan; text search |

## MAJOR

| ID | Issue | Why | Where | Basis |
|---|---|---|---|---|
| R-1-07 | **Fixed in `3e616dd`.** Any damaging hit refills all dodge charges and clears the lockout; losing window focus also cancels hitstun and invulnerability. | Removes the dodge economy's cost in every fight; Alt-Tab escapes a combo. | `game/player/player.gd:395-406`, `:628-631`, `:656-664` | code, probe |
| R-5-04 | **Fixed in `a990b58`.** A caster staggered while airborne (perfect-guarded bolt) leaves the air states, so it stays at its stale height and can attack from there. | Visible broken enemy in a normal P5 + P4 combination. Review: BLOCKER `[owner]`. | `game/enemy/caster/caster.gd:213-219`, `:294-297` | code, probe |
| R-9-01 | **Fixed in `54ac4b7`** (campaign map entry: `5fec230`). Lowering Effects from the pause menu does not change the running arena (SSAO, MSAA, fog, contact shadows stay). | The player's performance fix appears to do nothing until the next arena load. | `game/env/arena_environment.gd` (no refresh path), `game/ui/controls_menu.gd:233` | code |
| R-6-01 | **Fixed in `dc9847b`.** Arrows spawn beyond a wall that is directly in front of the archer (no sweep over the 0.7 m muzzle offset). | Hits through cover (campaign pillars). `[owner]` | `game/weapons/bow/bow_shooter.gd` `_fire` (`origin += flat * muzzle_forward_m`) | code |
| R-6-02 | **Fixed in `dc9847b`.** Point-blank bow bash damages through cover and at any height. | Same; no sight or vertical test before damage. `[owner]` | `game/weapons/bow/bow_shooter.gd` `_bash` | code |
| R-8-02 | **Fixed in `1a3f3bf`.** A skill profile with a non-numeric version makes `load_profile` raise a script error and return null instead of an empty profile. | The skill tree is now the normal path; only a damaged or hand-edited file triggers it. Review: BLOCKER `[owner]`. | `game/progression/skill_tree/skill_profile.gd:184` | code, probe |

## MINOR

### Combat, targeting, enemies

| ID | Issue (one-line reason for MINOR) | Where |
|---|---|---|
| R-1-06 | **Fixed in `5569afa`.** Pausing during local hitstop uses up the hitstop (a few ticks, feel only). Review: BLOCKER `[owner]` | `game/combat/local_hitstop.gd:30` |
| R-1-09 | Per-move tuning table in the player hub (house rule, no visible fault) | `game/player/player.gd:69` |
| R-2-02 | **Fixed in `3bad6ba`.** With the stick held, tapping and releasing a movement key stops the player until the stick moves (mixed-device edge case). Review: BLOCKER `[owner]` (probe) | `game/player/player_input.gd:217-220` |
| R-2-03 | Character ability polls global `Input`, so collector-only replay misses it (test replay only). Review: MAJOR `[owner]` | `game/characters/character_kit.gd:58` |
| R-2-04 | **Fixed in `0db0a67`.** Hand-edited pad aliases (`b0`, `b00`) or a non-number key value pass load validation | `game/settings/input_settings.gd:214-240` |
| R-2-05 | **Fixed in `0b0d825`.** A remapped pad Restart does not restart a dead Training run (Start only) | `game/playtest/playtest_arena.gd:615` |
| R-3-01 | **Fixed in `7376c8f`.** Hard-lock choice between two nearly equidistant targets depends on roster order | `game/targeting/target_selector.gd:277` |
| R-3-02 | **Fixed in `b9b00a7`, `83591d8`.** Melee aim assist ignores height and sight that the selector rejects (helps air combat; rarely seen on a flat Lab floor). Review: BLOCKER `[owner]` | `game/player/player_targeting.gd:152-182` |
| R-3-03 | **Fixed in `9de220d`.** First Issen on equal-time threats follows insertion order and has no on-screen test (the chain path now has both). Review: MAJOR `[owner]` | `game/player/player.gd:1167-1204` |
| R-5-06 | **Fixed in `87655ab`** with a retune (`loop_gain_scale` 0.65 to 0.40; varied play beats one button 1.69x katana, 1.51x gauntlets). A pooled enemy inherits the previous life's anti-farming penalty. Review: MAJOR `[owner]` | `game/playtest/arena_style_wiring.gd:63` |
| BL-caster-1 | **Fixed in `a357ad1`.** The on-screen test runs only when a shot starts; a dash during wind-up can leave the shooter off screen | `game/enemy/caster/caster.gd:310-320` |
| BL-caster-2 | **Fixed in `78408a3`.** Casters may jitter at the screen edge at closest zoom (not reproduced) `[owner]` | `game/camera/combat_camera.gd` |
| BL-assassin | **Fixed in `52ca9f4`.** An assassin killed while its cue is lit keeps the gold rim until it dissolves | `game/enemy/assassin/assassin.gd:101-120` |
| BL-dodge | **Fixed in `18eddca`.** A True Issen refused by the dodge-rhythm rule gives almost no feedback, also in the tutorial `[owner]` | `game/player/player_dodge_economy.gd:36` |
| BL-style | Free mixing of only three moves may count as a loop (reasoned, not measured) | `game/style/style_meter.gd` |
| BL-farm | `StyleMeter._farm` now grows by one small entry per enemy life and move until `reset()` (long Endless runs) | `game/style/style_meter.gd` `_farm_factor` |
| R-6-03 | **Fixed in `d0c40de`.** Equidistant bash targets depend on roster order | `game/weapons/bow/bow_shooter.gd` `_bash` |
| R-6-04 | The bow's visual rig owns the authoritative shooter (house rule) | `game/weapons/bow/bow_rig.gd:74` |

### Presentation, UI, settings, performance

| ID | Issue | Where |
|---|---|---|
| R-4-01 | **Fixed in `6f2062b`.** Stings bypass the 96-entry cap on the audio play log (one string per wave clear) | `game/audio/audio_director.gd:385` |
| R-4-03 | **Fixed in `c4bc970`.** Loading screen discards the loaded resources, so the arena may load them twice | `game/ui/loading_screen.gd:141-146` |
| R-4-04 | Melee sweeps allocate shape and query objects every active tick (no spike attributed) | `game/combat/melee_hitbox.gd:151-155` |
| R-4-05 | Detached VFX pools are not drained at quit (RID leak lines at exit; flat during play in the soak) | `game/vfx/hit_spark.gd:10` |
| R-4-06 | **Fixed in `de54ac2`.** Steam prewarm returns the same puff; some spark sizes are not prewarmed | `game/vfx/weapons/status_fx.gd:235-237`, `game/vfx/vfx_warmup.gd:14` |
| R-4-07 | Each damage number rescans bars and labels | `game/vfx/damage_number.gd:74-80` |
| R-7-01 | **Fixed in `3fc25d4`.** KayKit (chibi) skins open the gauntlet chain with the wrong hand. Review: MAJOR `[owner]` | `game/characters/models/skeletal_animator.gd` `attack_spec` |
| R-7-02 | **Fixed in `a0a161f`.** A stationary launcher can keep a frozen stride on the legs (code path only partly re-read; not re-probed) | `game/characters/models/skeletal_animator.gd:201-203` |
| R-7-03, R-7-04 | Skin validation and chain poses name concrete models and actions (house rule) | `skin_registry.gd:162-180`, `skeletal_animator.gd:52` |
| R-7-05 | The ward's visual node owns its lifetime and area (house rule) | `game/characters/kits/kagari_kit.gd:28-45` |
| R-8-03 | **Fixed in `5195542`.** Applying display settings twice before Keep overwrites the rollback; closing the screen keeps them. Review: MAJOR `[owner]` | `game/ui/controls_menu.gd:768-774`, `:623` |
| R-8-03b | **Fixed in `6f7497f`.** Display settings are written on Apply, so killing the process during the 10 s countdown keeps unconfirmed values | `game/ui/controls_menu.gd` `_on_apply_display` |
| R-8-06 | **Fixed in `8119a60`.** Malformed display values in the settings file raise script errors | `game/settings/game_settings.gd:162`, `:180`, `:190` |
| R-8-07 | **Fixed in `fbdec9f`.** Effects segmented buttons can show a different level from the saved one after keyboard confirm (not re-probed) | `game/ui/controls_menu.gd:476-498` |
| R-8-08 | **Fixed in `f17fcff`.** A literal J still confirms the loadout picker after rebinding | `game/ui/loadout_picker.gd:781` |
| R-8-09 | **Fixed** (`1a3f3bf`, `bec47d5`): a malformed preset is dropped alone and the file is backed up before the next save. A malformed skill preset can error after the respec | `game/progression/skill_tree/skill_profile.gd` `load_preset` |
| R-9-02 | **Fixed in `2f6732e`.** Wind trail on dash attack only for the default blade | `game/vfx/feedback/wind_trail_presenter.gd:8` |
| BL-cape | The cape seam may move vertices up to 0.8 m and the cloth has no `extra_cull_margin`; it could pop at a screen edge (reasoned, not reproduced) | `game/characters/models/quaternius_armor/armor_cloth.gd` |
| BL-whip | **Fixed in `8b4d758`.** Armory in-hand view: the chain whip needed a wide frame, so the fighter was tiny. The far end of the chain now leaves the frame | `game/ui/armory/armory_stage.gd` |
| BL-hitch | 15 hitches (worst 134 ms) in the owner Campaign run of 2026-12-23 14:40, none in the run before it. Cause unknown: the two worst came with no enemy alive, so combat code is unlikely. Since `99eef27` each `hitch` row carries logger time, physics ticks and new shader pipelines; decide from the next log | playtest log |
| BL-fork | **Fixed in `6f7497f`.** Steady Draw shows the same effect line for Fork A and Fork B although they change different draw levels | `game/ui/skill_tree/skill_tree_screen.gd` |
| BL-loop5 | **Fixed in `a31a3f0`** (owner decision: five moves). The Style loop rule never flagged a repeated five-move chain, so mashing light with twin blades could touch S. With `loop_transition_memory` 5 it peaks at A in 3 of 3 bot runs. A fixed rotation of six or more moves is still not a loop, by design | `game/style/style_config.gd` |
| BL-map2 | **Fixed in `a828830`.** Campaign map two: the player could jump over the Bellfoundry's rails and boundary walls. Player-only walls now cover them. `e41dea0` proves by behaviour that grunts, bolts and Varkhan's real charge are unaffected and he stays on the floor | `game/campaign/veyr/terrain/layout.gd` |
| BL-grapple | **Fixed in `65153f0` and `581aabb`.** The chain whip's heavy could walk into its own blind reach (about 0.8 m from the body). The step-in stops at the reach start, and steering toward a target already inside 1.8 m is dropped during the startup. Sweep of 33 start gaps: 3 whiffs before, 1 after (0.8 m, the edge). Closer than that it still misses, the weapon's weakness | `game/player/player.gd`, `game/player/player_targeting.gd` |
| BL-speedcap | **Fixed: dodge in `3deaa3c`, attacks in `51a8f0aa` (owner approved 2026-12-24).** `player_motor.gd` rejected any attack speed above 8 m/s, so the twin blade and gauntlet dash attacks and several gauntlet lunges did not move. Attack requests now have their own 24 m/s ceiling. Scored 3-wave bot (BOT numbers, 5 seeds per style): twin blades nearly unchanged; gauntlets shift a lot (varied: median time at S or SS 27% to 0%, damage taken 190 to 257; normal: wins 4/5 to 2/5; all gauntlet styles together 9/20 wins before and after); katana, bow and whip identical. Nothing was retuned. The Lab record board was not reset, so older gauntlet and twin blade rows sit beside new ones `[owner]` | `game/player/player_motor.gd`, `game/player/player.gd` |
| BL-veyrstore | A hand-edited Veyr save whose `schema` is text raises a script error on load (probe, lane G2). Separately, by reading engine source only: Windows rename deletes the old file first, so quitting at that instant could leave the Veyr save missing, with no recovery | `game/campaign/veyr/logic/run_store.gd:25` |
| BL-newfoes | **Mostly fixed 2026-12-23:** the lancer flashes cream only within True Issen reach (`aa941d6`), the burster waits instead of walking under an airborne player (`1f10e1f`), a woken Lab enemy goes home (`c1401de`). Open: no off-screen rule for either (planned with the Endless acts); shields on grunt looks (lane 4b); an ordinary held jump clears both attacks (about 0.43 s above their 2.0 m height), kept as a valid answer; the caster still flashes at any distance `[owner]` | `game/enemy/burster/`, `game/enemy/lancer/`, `game/playtest/arena_lab_range.gd` |
| BL-meshmerge | Merged skeleton meshes assume standard materials and drop the imported LODs; the third grunt look takes about 14 ms to build, at load time only, cause unexplained | `game/enemy/models/enemy_mesh_merge.gd` |
| BL-menu | **Fixed in `9e1804b`.** Main menu button descriptions were mouse-only tooltips; one fixed line now serves mouse, keyboard and pad | `game/ui/main_menu.gd` |
| ST-perf | Frame time varied between Editor sessions (about 41 to 60 FPS, cause unknown); no measurement on the packaged exe `[owner]` | [STATUS](../STATUS.md) |
| ST-court | **Fixed in `b7bddcb`.** Campaign: three falls in a row at the court's west edge in one owner run. The player landed on the parapet and the respawn point was saved there | [STATUS](../STATUS.md) |

### Telemetry, persistence, records

| ID | Issue | Where |
|---|---|---|
| R-5-02 | **Fixed in `524f3b6`.** Logger's per-enemy dictionaries are never pruned in Endless (two small entries per enemy) | `game/playtest/playtest_logger.gd:513-541` |
| R-5-07 | **Fixed in `524f3b6`.** Logger misses killing blows and merges hits between polls (diagnostics only). Review: MAJOR `[owner]` | `game/playtest/playtest_logger.gd:513-541` |
| R-5-08 | **Fixed in `62bd7ea`.** A failed save still shows NEW BEST or banked rewards (needs a disk failure). Review: MAJOR `[owner]` | `game/playtest/arena_run_settlement.gd:23-27`, `:86` |
| R-5-09 | **Fixed in `524f3b6`.** Raw local log and console print an absolute path, which can contain the account name; the shareable log is sanitized. Whoever shares raw logs is responsible for checking them | `game/playtest/playtest_logger.gd:95-96` |
| R-5-10 | Wave director holds an untyped arena reference | `game/playtest/arena_waves.gd:11` |

### Provenance, tests, build, docs

| ID | Issue | Where |
|---|---|---|
| QA-03 | **Fixed in `bf11050`.** 29 shipped assets are recorded only outside the notices and manifest (12 story plates, 16 terrain modules, 1 blade animation) `[owner]` | scan output |
| QA-04 | **Fixed in `bf11050`.** Notices point to `docs/provenance.md`, which does not exist | `THIRD_PARTY_NOTICES.md:10` |
| R-11-01 | Skill atlases: **shipped again**. The project owner confirmed on 2026-12-23 that they generated them and hold the rights (recorded in the notices and manifest); the generation tool/version, date, prompt and inputs are still not recorded | `THIRD_PARTY_NOTICES.md`, `docs/asset_manifest.csv`, `game/ui/skill_tree/art/` |
| R-10-02 | **Fixed in `c71537c`.** Spawn timing smoke has a wall-clock limit and can fail under load | `tests/playtest/perf_enemy_pool_smoke.gd:60` |
| R-10-04 | **Fixed in `05cda22`.** Feature catalog describes gauntlet legs as greave-only | `docs/FEATURE_CATALOG.md:254` |
| R-10-05 | **Fixed in `c71537c`.** Burn assertion ends in `or true` | `tests/playtest/status_effects_smoke.gd:64` |
| R-10-06 | **Fixed in `c71537c`.** Orphan smoke frees the VFX warm-up before it finishes | `tests/playtest/orphan_leak_smoke.gd:20-28` |
| R-10-07 | **Fixed in `cbbc250`.** Smoke runner passes an empty selection and ignores a failed import | `scripts/run_smokes.py` |
| R-10-08 | **Fixed in `c71537c`.** Flow sweep pairs omit the bow | `tests/playtest/flow_sweep_core.gd:9-12` |
| ST-build | The first build after a code change can report "export failed" on engine leak lines | [STATUS](../STATUS.md) |

## Dropped as fixed

| ID | Evidence on this revision |
|---|---|
| R-1-01 | Queued reactions, `game/combat/hit_receiver.gd:84-101`; enemies call `drain_reactions` |
| R-1-02 | Sight ray plus swept path and per-axis limit, `game/player/player.gd:1280-1312`; `issen_chain_arena_smoke` |
| R-1-03 | Owner rechecked by stable id and roster, `player.gd:1210-1224`; `deflect_owner_lifecycle_smoke` |
| R-1-04 | `ground_combo_recovery_smoke`; movement cancel now checks legal buffered windows in `action_runner.gd` |
| R-1-05 | Half-open ground windows, `game/combat/action_runner.gd` `_fire_buffered`; `ground_buffer_window_smoke` (air routes unchanged on purpose) |
| R-1-08 | Slow motion counts simulation ticks; `issen_simulation_clock_smoke` |
| R-2-01 | `player.gd` `resync_after_pause`; `pause_input_regression_smoke` |
| R-4-02 | Pause refused while the loading cover is up, `game/ui/pause_menu.gd:187-189` |
| R-5-01 | Clamp keeps height, `game/enemy/enemy_motion.gd`; `enemy_wall_launch_smoke` |
| R-5-03 | Version type and finite checks in `run_records.gd`; `run_records_smoke` |
| R-5-05 | `arena_style_wiring.gd` forwards chain counts; `encounter_smoke` |
| R-8-01 | `ui_accept` has a pad button in `project.godot`; `pad_menu_smoke` |
| R-8-04 | Failed save rolls back and reports, `skill_tree_screen.gd:215-226` |
| R-8-05 | `pause_menu.gd` `_can_open` refuses a finished run |
| R-10-01 | Restart sweep waits for the Results grace, `flow_sweep_core.gd:582-592`; suite green |
| R-10-03 | FPS catch-up sample dropped after a stall (`c716b29`) |
| R-11-02 | Covered by `scripts/scan_provenance.py` (run it at each release; not wired into `validate_project.py`) |
| STATUS: Endless run lost from Pause | Recorded through `abandon_run`; `run_records_smoke` |
| P6 report questions 2 and 3 | Lab casters take attack turns and start no shot off screen; `caster_mixed_pressure_smoke` |

Not an issue for v1: "no air dash" (dodge is ground-only by design). The caster bolt's angular look was being changed by another lane while this was written and is not assessed here.

Open design questions that are choices, not defects (P4 to P6 reports): 60-tick dodge rhythm still lands about 1 cue in 6; Guard taps during a mash turn into Deflects; corner True Issen can leave the player facing away; Chain window counts physics ticks under slow motion; a fixed habit of up to 5 moves stops at style rank A.
