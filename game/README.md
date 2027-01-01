# Game code map

The [main menu](ui/main_menu.tscn) hands the selected mode to [PlaytestSession](playtest/playtest_session.gd). Fighter selection confirms the roster entry, then the [arena](playtest/playtest_arena.tscn) composes the player, enemies, HUD, and encounter. The [gameplay contract](../docs/GAMEPLAY_CONTRACT.md) and [architecture boundaries](../docs/ARCHITECTURE.md) define the rules these modules implement.

| Area | Ownership and entry points |
| --- | --- |
| Arena and encounters | [Arena script](playtest/playtest_arena.gd) wires the session, spawns, and UI. [Encounter runner](playtest/encounter/encounter_runner.gd) advances waves from [encounter data](playtest/encounter/combat_lab.tres). [Logger](playtest/playtest_logger.gd) records playtest events. |
| Player | [Player scene](player/player_combat.tscn) and [controller](player/player.gd) coordinate actions, defense, targeting, and weapon slots. [Input](player/player_input.gd), [motor](player/player_motor.gd), [aerial controller](player/player_aerial.gd), and [weapon presenter](player/weapon_presenter.gd) handle their respective parts. [Dodge economy](player/player_dodge_economy.gd) owns charge history, cooldown, lockout and refunds. [Guard stance](player/player_guard.gd) owns the stance, its timing and its movement request. [Chain Issen](player/player_issen_chain.gd) owns the link count, deadline and used target identities. [Weapon slots](player/player_weapons.gd) own the per-slot runner, rig and animation library, rig notifications, the active slot, the switch buffer and the combo carry and the charge hold. [Weapon skills](player/player_skills.gd) own the two Active Skills of the equipped weapon: press buffer, per-weapon cooldowns, cast, strike and riposte; [SkillFx](vfx/skill_fx.gd) presents them. |
| Combat | [ActionRunner](combat/action_runner.gd) executes [CombatAction](combat/combat_action.gd) resources. [Melee hitbox](combat/melee_hitbox.gd), [hit receiver](combat/hit_receiver.gd), and [enemy status](combat/status/enemy_status.gd) handle contact and effects. [Movesets](combat/moveset/) include katana, aerial, and bow actions. [Demon Energy](combat/demon/demon_energy.gd) and its [tuning](combat/demon/demon_tuning.tres) feed the [Ultimate](player/player_ultimate.gd). |
| Weapons | [WeaponDef](weapons/framework/weapon_def.gd) holds action, animation, and rig references. [WeaponRegistry](weapons/framework/weapon_registry.gd) resolves weapon IDs and persisted two-slot loadouts. Rigs may override `prepare_for_display()` ([WeaponRig](weapons/framework/weapon_rig.gd)) so the armory stage shows the weapon alone. The content folders are [katana](weapons/katana/), [gauntlets](weapons/gauntlets/), [twin blades](weapons/twin_blades/), [chain whip](weapons/chain_whip/), and [bow](weapons/bow/). |
| Fighters | Kane is the release fighter; his two legacy skins unlock in New Game Plus. Kagari is earned by clearing map VIII (New Game+ then offers her for the campaign, with Kane as the companion). Development builds and the `dev_roster` playtest preset also open her early without banking progress; the `Windows Beta` preset does not. [CharacterRegistry](characters/character_registry.gd) resolves and applies [fighter definitions](characters/data/), [kits](characters/kits/), and [skins](characters/skins/). The [selection screen](characters/ui/character_select.gd) uses the registry for roster access and previews. |
| Enemies | [Grunt](enemy/grunt.gd), [elite](enemy/elite.gd), and [caster](enemy/caster/caster.gd) own their AI and combat state. [GruntDirector](enemy/grunt_director.gd) coordinates attack turns. [Enemy pool](enemy/enemy_pool.gd) prewarms and recycles instances. |
| UI and settings | [Main menu script](ui/main_menu.gd), [controls menu](ui/controls_menu.gd) (key and pad rebinding, display, a live gamepad status row with button/axis test and rumble test), [HUD](ui/playtest_hud.gd), and [armory](ui/armory/) share the [UI theme](ui/ash_ui_theme.gd). [Input settings](settings/input_settings.gd) and [game settings](settings/game_settings.gd) own persisted options. |
| Tutorial | [Director](tutorial/tutorial_director.gd) runs the guided steps from [step data](tutorial/tutorial_steps.gd); the [overlay](tutorial/tutorial_overlay.gd) draws one row of [key caps](tutorial/key_cap.gd) per action. [Key lookup](tutorial/tutorial_keys.gd) shows only the active device (keyboard and mouse by default, gamepad after pad input or a connected pad, live switching); the [Wave 1 coach](tutorial/wave_one_coach.gd) follows the same rule. |
| Camera and targeting | [Combat camera](camera/combat_camera.gd) owns the orthographic view. [Target selector](targeting/target_selector.gd) scores candidates. The [player targeting adapter](player/player_targeting.gd) owns the player's roster, selection snapshot, receiver validation and attack-facing calculations. The [debug overlay](debug/combat_debug_overlay.gd) exposes combat state. |
| Presentation | [Animation](animation/) contains locomotion and guard posing. [VFX](vfx/) contains hit, weapon, and enemy feedback. [Environment](env/) owns the arena backdrop, lighting, and weather. [AudioDirector](audio/audio_director.gd) is an autoload. |
| Style, souls, and stats | [Style meter](style/style_meter.gd) tracks style, the [soul director](souls/soul_director.gd) manages pickups and absorption, and [stats](stats/) supplies fighter and weapon stat views. [Skill-tree progression](progression/skill_tree/) is available in the main menu. Training and the tutorial do not apply or award progression. [SkillRuntime](progression/skill_tree/skill_runtime.gd) applies the active profile to gameplay, and the [skill-tree screen](ui/skill_tree/skill_tree_screen.gd) edits unlocks. |

Normal runs use the existing earned `user://skills.cfg` profile. The old Editor opt-in setting and legacy max-profile environment variable no longer affect normal play. No progress file migration or balance change is required. Optional Vows remain opt-in per run.

## Local records

[RunRecords](progression/records/run_records.gd) keeps the personal best-score boards in `user://records.cfg`
(versioned ConfigFile; a missing or corrupt file loads empty). The Lab board belongs to the `records_revision` of
[the Lab encounter](playtest/encounter/combat_lab.tres): raise that number when a length change makes old clear times
incomparable, and the old Lab board is dropped (Endless is kept). Two boards, top 5 each: **lab** (Combat Lab
VICTORY runs only; style rank, then faster clear, then max combo) and **endless** (wave, then kills, then longer
survival). [Run settlement](playtest/arena_run_settlement.gd) enters the run and adds `summary["record"]`; the
[results screen](ui/results_screen.gd) shows BEST and NEW BEST. Training never records and the board does not
depend on skill progression. Smoke: `tests/playtest/run_records_smoke.gd`.

## Using the Skill Tree

Open **Skill Tree** below **Armory** in the main menu in either an exported build or the Editor.
Choose **Enter Lab** for the full-health practice lineup: passive melee targets and an active ranged
caster, all replenished individually after defeat. Lab practice does not apply or award progression.
Choose **3-WAVE CHALLENGE** on the main menu, or **3-Wave Challenge** in the Lab pause menu, to leave practice and open the normal fighter,
loadout and optional Vow setup for the original encounter. The Challenge and Endless still earn
Cinders and Mastery. Purchases still require the listed Cinders, prerequisite
nodes and Mastery ranks; there are no trial unlocks. The tutorial is also non-scoring.

## Campaign

**Campaign** plays Part I: eight chapters and the finale, as Kane. The two opening films lead into Veyr; each cleared
chapter unlocks the next, its Results offer it, and **Campaign** then shows a chapter chooser. [CampaignBook](campaign/campaign_book.gd)
and [late_chapters.gd](campaign/late_chapters.gd) (IV onwards) pick the chapter from a map's `campaign_stage`;
[campaign_route.gd](campaign/campaign_route.gd) is what the arena asks of every map. Chapters IV to VIII open with a
three-step road built on [legs/required_leg.gd](campaign/legs/required_leg.gd); its header is the contract.

| Chapter | Folder | Save in `user://` |
| --- | --- | --- |
| I Veyr | [veyr](campaign/veyr/), [maps](campaign/maps/) | `veyr_r03.cfg` |
| II The Garden | [garden](campaign/garden/) | `garden_r01.cfg` |
| III Morthis | [morthis](campaign/morthis/) | `morthis_r01.cfg` |
| IV The Foundry | [bragor](campaign/bragor/) | `bragor_r01.cfg` |
| V The Forgetting Sea | [nerissa](campaign/nerissa/) | `nerissa_r01.cfg` |
| VI The Flesh Forest | [gharoth](campaign/gharoth/) | `gharoth_r01.cfg` |
| VII The Night Kingdom | [nocthar](campaign/nocthar/) | `nocthar_r01.cfg` |
| VIII The First Abyss | [azrakar](campaign/azrakar/) | `azrakar_r01.cfg` |
| Finale: The Ash Throne | [throne](campaign/throne/) | `throne_r01.cfg` |

An unreadable chapter save is never overwritten: the chooser offers **Set the save aside**, which renames the file and
keeps it. Finishing the finale offers New Game Plus. F6 on a map scene plays it with a run held in memory: no chapter
save and no chapter Style record.

**Boss rematch** ([campaign/rematch](campaign/rematch/), menu flow PROVISIONAL): once a campaign boss is beaten, the
title screen lists **Boss Rematch**. [boss_rematch.gd](campaign/rematch/boss_rematch.gd) reads which bosses are down
from the chapter saves, then plays that chapter with a run held in memory, placed at the boss, with the campaign's
numbers, story weapons, fighter and chosen difficulty. It writes nothing: no chapter save, Style record or reward,
Mastery XP or play log. A win or a fall offers **Retry** or the boss list.

**Optional encounters** ([campaign/optional](campaign/optional/)): [optional_post.gd](campaign/optional/optional_post.gd)
is one place that wakes its bodies when Kane walks in and stands them down when Kane leaves, pays and saves nothing, and
never raises a body already killed until the map loads again. Positions and text for IV to VIII are in
[posts.gd](campaign/optional/posts.gd); [side_yard.gd](campaign/optional/side_yard.gd) builds a yard off a chapter's
east edge. The optional mini-bosses (R05-05, PROVISIONAL; count, place and reward are not decided by the owner) are IV's
proof-bearer and, in [mini_bosses](campaign/optional/mini_bosses/), one body of the pair in V to VIII: V's Shore Caller (one
shot leaves three wide), VI's Bypass Chainer (the chain comes round twice, the second with no safe middle), VII's Watch
Knife (a bolt after the lunge) and VIII's Post Captain (the haft after the thrust). Their reward is IV's: the place's one
line to read, with no soul, Cinders or save. Smoke: `tests/playtest/optional_mini_boss_smoke.gd`, which also holds their
difficulty timing.

See the [playable opening, controls and media](campaign/README.md#playable-opening).

## Arsenal, difficulty and chapter Style

- **Story weapons** ([progression/arsenal](progression/arsenal/)): the campaign starts with Vesper; boss seals unlock the
  others ([arsenal_rules.tres](progression/arsenal/arsenal_rules.tres), PROVISIONAL). The two story slots are Vesper and
  the latest unlock by default; the campaign weapon screen can change them. [Weapon Mastery](progression/arsenal/weapon_mastery.gd) XP per
  confirmed hit is kept in `user://weapon_mastery.cfg`; the Armory shows Mastery, skill rewards and upgrades. Practice modes award none.
- **Corruption** ([progression/corruption](progression/corruption/), R01-04, PROVISIONAL): each campaign death adds a level
  (at most 5): less full vitality, more Demon Energy gain; Story takes no vitality. Winning a chapter or starting Chapter I
  over clears it. The level shows on the HUD above 0 and the pause menu says what it does. Practice, Endless, F6 previews
  and boss rematches neither count nor apply it. For a saved campaign, JSONL records the applied spawn level
  (`arena_start`) and the resulting level on death or Results victory (`death`, `chapter_win`). The Finale clears on exit
  without Results; it has no separate win row. Difficulty is already in `session_start`. No logs are automatically uploaded.
  Every number, and the off switch, is in
  [corruption_rules.tres](progression/corruption/corruption_rules.tres).
- **Difficulty** ([settings/difficulty](settings/difficulty/)): Story, Normal and Hard scale enemy health, damage,
  walking speed, wind-up and recovery ([difficulty_table.tres](settings/difficulty/difficulty_table.tres), PROVISIONAL).
  Chosen in the controls menu; Normal is the authored fight. A new enemy or boss timing must read
  `AshDifficulty.windup*`/`recovery`/`enemy_move_speed` where it sets the length, and join `difficulty_timing_smoke`.
- **Chapter Style Rank** ([style/chapter](style/chapter/)): each map keeps the best rank of the current chapter run, a
  won chapter turns them into one rank and keeps the best in `user://chapter_style_r01.cfg`. Results show it; the finale
  shows it after the epilogue. The best rank pays a one-time Cinders reward per chapter (cumulative A 20, S 40, SS 80;
  a better rank later pays the difference), recorded with the Cinders in `skills.cfg`. Results (and the finale's card) show what
  was paid. Formula and reward are in
  [chapter_style_rules.tres](style/chapter/chapter_style_rules.tres) (PROVISIONAL). Practice and F6 previews pay nothing.

## Common changes

Run the focused commands from the repository root with `GODOT_BIN` set to the Godot executable (4.8; the scripts default to `D:/stu/gd/Godot/Godot_v4.8-stable_win64_console.exe`). Filters match substrings in smoke script names. The unfiltered command also runs the [test runner](../tests/test_runner.gd).

| Change | Follow this path | Focused command |
| --- | --- | --- |
| Weapon | Create `weapons/<id>/` with rig, animation library, actions and `<id>.tres`. Fill the `WeaponDef` data: `guard_pose`, `skills/skill_set.tres` (the two Active Skills, an [AshSkillDef](weapons/framework/skill_def.gd) each), `status_profiles` (style_event to burn/chill/posture), `body_light_clips` and the heavy/counter clips, and `rig_drives_attack` if the rig animates the attack. Override `guard_pose_root()` or `guard_reach_adjustable()` on the rig only when it poses itself. Add one line to `WeaponRegistry.ALL`. Never name a weapon id or rig type outside `weapons/`: `weapon_containment_smoke` fails on it. Gauntlets, twin blades and chain whip are generated by the [authoring tool](../tests/tools/authoring/weapon_content_authoring.gd), so edit the generator, not their `.tres`. | `python scripts/run_smokes.py weapon loadout guard` (add `bow` for bow behavior) |
| Fighter | Add the fighter definition under `characters/data/`, register it in `CharacterRegistry.DEFS`, and wire its stats, skin IDs, and optional kit script in the definition. | `python scripts/run_smokes.py character skin` |
| Enemy | Give it a tuning Resource (`<name>_tuning.gd` + `.tres`, like `GruntTuning`/caster) exported as `tuning`. Compose the shared helpers (`AshEnemyMotion` face/move/death, `AshEnemyAirborne`, `AshEnemyLifecycle`) instead of copying them, and write only its own AI and separation rule. No enemy base class. For scheduled enemies, wire its spawn kind to a scene in the arena and reference it in the encounter resource. For pooled enemies, follow the existing `park`, `reset_for_reuse`, `unpark`, and death recycling flow. | `python scripts/run_smokes.py encounter arena_integration enemy_pool` (add `enemy_grunt`, `elite`, or `caster` for the archetype) |
| Skill | Stat skills are data only: a `SkillNode` with `SkillEffect`s (target, field, op, value) in `progression/skill_tree/data/`. Behaviour skills have no seam yet; when the first one is requested, add a small hook Resource shaped by that skill (see `docs/ARCHITECTURE_CONTAINMENT_PLAN.md`). | `python scripts/run_smokes.py skill_tree` |
| Body / skin | A body family subclasses `SkeletalCharacterModel` and overrides `apply_skin(skin)`. `SkinRegistry` never checks the model type. | `python scripts/run_smokes.py character skin` |
| UI | Start at the owning screen and reuse `AshUiTheme`. Follow `InputSettings` or `GameSettings` for persisted settings and the arena for HUD wiring. | `python scripts/run_smokes.py shell options hud_hints` (add `armory` for the armory) |

The [playtest smokes](../tests/playtest/) use shared [fixtures](../tests/playtest/support/). New smokes extend `SmokeBase` (`support/smoke_base.gd`). `python scripts/run_smokes.py --jobs 4` runs them in parallel, with one `user://` per job. Normal PLAY arena smokes set `PlaytestSession.intro_seen = true` before loading the arena unless they exercise the intro. The loadout and armory weapon icons (`ui/art/loadout/*.png`) are rendered from the real rigs with `tests/tools/capture/weapon_icon_capture.gd` (needs a real renderer, not headless). See also the [capture scripts](../tests/tools/capture/), [authoring tools](../tests/tools/authoring/), and [diagnostics](../tests/tools/diagnostics/).

For a compact module and dependency overview, run `python scripts/inspect_architecture.py --summary`. Use `--ref <commit>` to inspect an earlier revision.

### Sharing an Editor playtest

Run the project from its Git checkout in Godot Editor (F5), then enter an arena. The game
automatically records a sanitized `docs/playtests/session_*.jsonl` file in the checkout.
One arena run is one file. Restart creates a new file and keeps the previous run. Output
prints the relative name as `PLAYTEST_REPO_LOG`; the Pause menu shows it or reports why
recording could not start. No Export button is needed.

After F8 stops the game, open Git Changes and stage only that run's `docs/playtests/*.jsonl`.
Rows are flushed as play happens, so completed rows remain even when a hard stop leaves
no `session_end` row. Skip an incomplete final line if a process ends during a write.
The game never stages, commits or pushes. `source_head` is the checkout commit when
available, not proof of a clean working tree. Packaged games and headless/synthetic
tests do not write the checkout.

For FPS comparisons, the usual `sample` cadence is about once per simulation second.
The first sample and the next sample after a change include `perf_config`; when absent,
reuse the previous snapshot from that run. `window_client_px` and `viewport_texture_px`
are separate sizes; neither estimates the internal 3D buffer. The scale is the viewport
setting, and `viewport_scaling_3d_mode_requested` is the selected filter: the backend
may fall back to another filter. `vsync_mode` is Godot's reported mode (0 Off, 1 On,
2 Adaptive, 3 Mailbox), not measured synchronization. Headless playtests omit
display-only values. No adapter identifiers are recorded.

The private AppData log folder keeps the newest 50 sessions; the Git-visible copies are never removed by the game.
Each `session_start` row records the difficulty.

Raw AppData logging stays separate. Never stage or push it: raw diagnostics can include
physical key details and local paths. Do not add Godot `.import` diffs, unrelated sessions
or settings files.
