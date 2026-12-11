# Game code map

The [main menu](ui/main_menu.tscn) hands the selected mode to [PlaytestSession](playtest/playtest_session.gd). Fighter selection confirms the roster entry, then the [arena](playtest/playtest_arena.tscn) composes the player, enemies, HUD, and encounter. The [gameplay contract](../docs/GAMEPLAY_CONTRACT.md) and [architecture boundaries](../docs/ARCHITECTURE.md) define the rules these modules implement.

| Area | Ownership and entry points |
| --- | --- |
| Arena and encounters | [Arena script](playtest/playtest_arena.gd) wires the session, spawns, and UI. [Encounter runner](playtest/encounter/encounter_runner.gd) advances waves from [encounter data](playtest/encounter/combat_lab.tres). [Logger](playtest/playtest_logger.gd) records playtest events. |
| Player | [Player scene](player/player_combat.tscn) and [controller](player/player.gd) coordinate actions, defense, targeting, and weapon slots. [Input](player/player_input.gd), [motor](player/player_motor.gd), [aerial controller](player/player_aerial.gd), and [weapon presenter](player/weapon_presenter.gd) handle their respective parts. [Dodge economy](player/player_dodge_economy.gd) owns charge history, cooldown, lockout and refunds. [Guard stance](player/player_guard.gd) owns the stance, its timing and its movement request. [Chain Issen](player/player_issen_chain.gd) owns the link count, deadline and used target identities. |
| Combat | [ActionRunner](combat/action_runner.gd) executes [CombatAction](combat/combat_action.gd) resources. [Melee hitbox](combat/melee_hitbox.gd), [hit receiver](combat/hit_receiver.gd), and [enemy status](combat/status/enemy_status.gd) handle contact and effects. [Movesets](combat/moveset/) include katana, aerial, and bow actions. |
| Weapons | [WeaponDef](weapons/framework/weapon_def.gd) holds action, animation, and rig references. [WeaponRegistry](weapons/framework/weapon_registry.gd) resolves weapon IDs and persisted two-slot loadouts. The content folders are [katana](weapons/katana/), [gauntlets](weapons/gauntlets/), [twin blades](weapons/twin_blades/), [chain whip](weapons/chain_whip/), and [bow](weapons/bow/). |
| Fighters | [CharacterRegistry](characters/character_registry.gd) resolves and applies [fighter definitions](characters/data/), [kits](characters/kits/), and [skins](characters/skins/). The [selection screen](characters/ui/character_select.gd) uses the registry for roster access and previews. |
| Enemies | [Grunt](enemy/grunt.gd), [elite](enemy/elite.gd), and [caster](enemy/caster/caster.gd) own their AI and combat state. [GruntDirector](enemy/grunt_director.gd) coordinates attack turns. [Enemy pool](enemy/enemy_pool.gd) prewarms and recycles instances. |
| UI and settings | [Main menu script](ui/main_menu.gd), [controls menu](ui/controls_menu.gd), [HUD](ui/playtest_hud.gd), and [armory](ui/armory/) share the [UI theme](ui/ash_ui_theme.gd). [Input settings](settings/input_settings.gd) and [game settings](settings/game_settings.gd) own persisted options. |
| Camera and targeting | [Combat camera](camera/combat_camera.gd) owns the orthographic view. [Target selector](targeting/target_selector.gd) scores candidates. The [player targeting adapter](player/player_targeting.gd) owns the player's roster, selection snapshot, receiver validation and attack-facing calculations. The [debug overlay](debug/combat_debug_overlay.gd) exposes combat state. |
| Presentation | [Animation](animation/) contains locomotion and guard posing. [VFX](vfx/) contains hit, weapon, and enemy feedback. [Environment](env/) owns the arena backdrop, lighting, and weather. [AudioDirector](audio/audio_director.gd) is an autoload. |
| Style, souls, and stats | [Style meter](style/style_meter.gd) tracks style, the [soul director](souls/soul_director.gd) manages pickups and absorption, and [stats](stats/) supplies fighter and weapon stat views. [Skill-tree progression](progression/skill_tree/) is behind [SkillTreeFlags](progression/skill_tree/skill_tree_flags.gd). [SkillRuntime](progression/skill_tree/skill_runtime.gd) applies the active profile to gameplay, and the [skill-tree screen](ui/skill_tree/skill_tree_screen.gd) edits unlocks. |

## Common changes

Run the focused commands from the repository root with `GODOT_BIN` set to the Godot executable. Filters match substrings in smoke script names. The unfiltered command also runs the [test runner](../tests/test_runner.gd).

| Change | Follow this path | Focused command |
| --- | --- | --- |
| Weapon | Author the weapon's `WeaponDef`, action resources, animation library, and rig as needed. Register the ID and resource path in `WeaponRegistry.ALL`. Check the content contract with `WeaponDef.validate()`. | `python scripts/run_smokes.py weapon loadout` (add `bow` for bow behavior) |
| Fighter | Add the fighter definition under `characters/data/`, register it in `CharacterRegistry.DEFS`, and wire its stats, skin IDs, and optional kit script in the definition. | `python scripts/run_smokes.py character skin` |
| Enemy | Start with an existing enemy scene and script. For scheduled enemies, wire its spawn kind to a scene in the arena and reference it in the encounter resource. For pooled enemies, follow the existing `park`, `reset_for_reuse`, `unpark`, and death recycling flow. | `python scripts/run_smokes.py encounter arena_integration enemy_pool` (add `enemy_grunt`, `elite`, or `caster` for the archetype) |
| UI | Start at the owning screen and reuse `AshUiTheme`. Follow `InputSettings` or `GameSettings` for persisted settings and the arena for HUD wiring. | `python scripts/run_smokes.py shell options hud_hints` (add `armory` for the armory) |

The [playtest smokes](../tests/playtest/) use shared [fixtures](../tests/playtest/support/). Normal PLAY arena smokes set `PlaytestSession.intro_seen = true` before loading the arena unless they exercise the intro. See also the [capture scripts](../tests/tools/capture/), [authoring tools](../tests/tools/authoring/), and [diagnostics](../tests/tools/diagnostics/).

For a compact module and dependency overview, run `python scripts/inspect_architecture.py --summary`. Use `--ref <commit>` to inspect an earlier revision.
