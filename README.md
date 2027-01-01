# ASH REQUIEM

ASH REQUIEM is a Godot 4 dark-fantasy 2.5D stylish action game for Windows. Its combat direction draws on Bastion's readable spatial combat, Devil May Cry's expressive ground and aerial offense, and Onimusha 3's precision Issen defense and deliberate soul absorption.

The version number is `config/version` in [project.godot](project.godot). Builds are development builds unless they come from the `Windows Beta` export preset, whose title screen reads **CLOSED BETA**.

## What is in the game

**Title screen**

| Entry | What it does |
| --- | --- |
| Tutorial | Guided lesson, one step at a time. The first Campaign start also offers it once. |
| Enter Lab | Practice against the full enemy roster. No rewards. |
| 3-Wave Challenge | Scored three-wave run. Pays Cinders and Mastery and enters the local Lab board. |
| Campaign | Part I. |
| Endless | Waves with no end, with a local best board. |
| Armory | Weapons and fighters with their stats. |
| Skill Tree | Spend earned Cinders on Edge, Vigil and Pyre. |
| Controls & Settings | Key and gamepad bindings, display, difficulty, shake, effects, audio and credits. |
| Feedback & Logs | Where the logs are, buttons to open the folders, and what to check before sending them. The game uploads nothing. |

**Campaign, Part I** — I Veyr, II The Garden, III Morthis, IV The Foundry, V The Forgetting Sea, VI The Flesh Forest, VII The Night Kingdom, VIII The First Abyss and the finale, The Ash Throne. Each chapter opens when the one before it is finished. Finishing the finale offers New Game+.

**Fighters** — Kane plays the story. Kagari is earned by clearing chapter VIII: she then plays in the practice and arena modes, and New Game+ offers her for the campaign. Development builds open her early; the closed beta does not.

**Weapons** — Vesper (katana), Moon (gauntlets), Ember & Rime (twin blades), Mars (chain whip) and Jupiter (bow), two at a time. The campaign starts with Vesper and boss seals unlock the others.

**Difficulty** — Story, Normal and Hard change enemy health and damage only.

**Defence and souls** — guard, Perfect Guard, dodge, True Issen (dodge just before impact), Deflect and Chain Issen. Fallen enemies leave souls; absorbing them heals.

## Default controls

All bindings can be changed in **Controls & Settings**. `F1` shows the controls in game and `Esc` pauses. There is no restart key: in the Tutorial and the Lab, restart from the pause menu (`Esc` / gamepad Start).

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move | W A S D | Left stick |
| Attack / heavy attack | J / K | A / X |
| Dodge / guard | F / L | B / LB |
| Launcher / slam | O / I | RT / LT |
| Jump | Space | Left stick click |
| Absorb souls | C | D-pad up |
| Target lock / switch | Q / E | Right stick click / D-pad right |
| Weapon switch | Tab | RB |
| Ability / companion | U | Y |
| Ultimate (full Demon Energy) | V | D-pad left |
| Weapon skill 1 / 2 | ; / P | Right stick left / right |
| Camera zoom out / in | = / - | Right stick down / up |
| Campaign interact | G | D-pad down |

## Saves and logs

Everything is stored locally in Godot's user folder, on Windows `%APPDATA%\Godot\app_userdata\ASH REQUIEM\`. [docs/SAVE_FORMATS.md](docs/SAVE_FORMATS.md) lists every file, its version handling and what happens when it cannot be read.

Logs are in `playtest_logs\` (one file per arena run) and `logs\` (engine log). Paths inside them can contain the Windows account name: read them before sending them to anyone.

## Run and verify

Open `project.godot` in Godot 4.8 and run the project. From the repository root, use Python 3 and set `GODOT_BIN` to your Godot executable for the smoke and export scripts.

```sh
python scripts/validate_project.py
python scripts/run_smokes.py            # everything
python scripts/run_smokes.py <topic>    # smokes whose name contains <topic>
```

To build the Windows package, install the matching Godot export templates and run one of:

| Command | Preset | Output |
| --- | --- | --- |
| `python scripts/build_windows.py` | `Windows Release` (playtest, Kagari open) | `build/windows/`, `build/AshRequiem-<version>-win64.zip` |
| `python scripts/build_windows.py --beta` | `Windows Beta` (closed beta) | `build/windows-beta/`, `build/AshRequiem-<version>-beta-win64.zip` |

See the [build script](scripts/build_windows.py).

## Work on the project

- Repository instructions and development workflow are in [AGENTS.md](AGENTS.md).
- Code ownership, entry points and focused smoke commands are in the [game code map](game/README.md).
- The [project charter](docs/PROJECT_CHARTER.md) and [gameplay contract](docs/GAMEPLAY_CONTRACT.md) define the goal and the combat behavior.
- The current plan is the [Part I close beta plan](docs/campaign/PART_I_CLOSE_BETA_PLAN.md).
- Phase and feature status are tracked in [PROJECT_STATUS.json](docs/PROJECT_STATUS.json) for bookkeeping; feature scope is in the [feature catalog](docs/FEATURE_CATALOG.md) and [roadmap](docs/ROADMAP.md).
- Asset provenance and licensing are tracked in the [third-party policy](docs/THIRD_PARTY_POLICY.md) and [third-party notices](THIRD_PARTY_NOTICES.md).

The repository currently grants no project-wide reuse license.
