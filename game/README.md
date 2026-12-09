# game/ — where things live

Start here instead of searching. Main scene: `ui/main_menu.tscn` → `playtest/playtest_arena.tscn`.

| Folder | What it owns | Entry points |
|---|---|---|
| `playtest/` | Arena composition, wave flow, session mode, JSONL playtest logger | `playtest_arena.gd`, `playtest_logger.gd` |
| `player/` | Player controller (combat, dodge, guard, Issen, weapon slots), motor, input, presenter | `player.gd`, `player_combat.tscn` |
| `combat/` | Engine-level combat: ActionRunner, CombatAction resources, hitbox/receiver, hitstop; `moveset/` = katana actions + clips; `status/` = burn/chill/grapple on enemies | `action_runner.gd`, `combat_action.gd`, `status/enemy_status.gd` |
| `weapons/` | Weapon framework (`framework/`: WeaponDef, WeaponLoadout, WeaponRegistry, WeaponRig, trail style) and one folder per weapon: `katana`, `gauntlets`, `twin_blades`, `chain_whip` | `framework/weapon_registry.gd` |
| `characters/` | Playable characters: defs in `data/`, ability/passive kits in `kits/`, models in `models/`, select screen in `ui/` | `character_registry.gd` |
| `enemy/` | Grunt, Elite (posture, unblockables), director (who attacks) | `grunt.gd`, `elite.gd`, `grunt_director.gd` |
| `animation/` | Procedural locomotion for player and enemies | `procedural_locomotion.gd` |
| `vfx/` | Hit sparks, damage numbers, telegraphs, sword trail, enemy bars, ash death, warmup; `shaders/`; `weapons/` = weapon/status VFX | `vfx_warmup.gd` |
| `env/` | Arena environment, sky backdrop, weather | `arena_environment.gd` |
| `audio/` | Audio director (autoload `AudioDirector`), mixer, volume settings; rendered `sfx/` + `music/`; `tools/` = offline Python generator | `audio_director.gd` |
| `ui/` | Main menu, pause, controls/settings, loadout picker, HUD, shared theme | `ash_ui_theme.gd`, `playtest_hud.gd` |
| `settings/` | Rebindable input (`input_settings.gd`), display/fullscreen (`game_settings.gd`) | |
| `camera/`, `targeting/`, `debug/` | Ortho combat camera, target selector, debug overlay | |

Tests and tools (outside `game/`):

- `tests/playtest/*_smoke.gd` — headless gameplay smokes; `support/` = shared fixtures.
- `tests/tools/capture/` — windowed screenshot scripts (run without `--headless`).
- `tests/tools/authoring/` — regenerate weapon clips/content and character models.
- `tests/tools/diagnostics/` — profilers and one-off checks.
- Run everything: `python scripts/run_smokes.py` (filter: `python scripts/run_smokes.py weapon`).

Conventions: one owner per file per task; new content goes in its feature folder, never at a folder root; generated `.uid`/`.import` files are committed.
