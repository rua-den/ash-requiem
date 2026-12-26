# ASH REQUIEM

ASH REQUIEM Combat Lab is a Godot 4 playtest for a dark-fantasy 2.5D stylish action game. Its combat direction draws on Bastion's readable spatial combat, Devil May Cry's expressive ground and aerial offense, and Onimusha 3's precision Issen defense and deliberate soul absorption.

## Current build

Version **0.8.6** starts at the main menu. **Campaign** opens Veyr. Seal I unlocks the Garden, and Kagari’s rebirth unlocks Morthis. Chapter III counts unique authored enemies defeated across retries. Released bodies, temporary boss summons and Morthis himself do not add kills. After three uncut falls without a holder, the objective shows the Heavy controls.

Music credits are available in **Controls & Settings → Credits**. See [campaign handoff](docs/NEXT_SESSION.md) for test coverage and open checks.

**Enter the Lab**, **Training**, and **Endless** open fighter selection before loading the arena. **Armory** shows weapons and fighters, and **Controls & Settings** manages input and display options. See the [main menu scene](game/ui/main_menu.tscn) and [project settings](project.godot).

Phase and feature status are tracked in [PROJECT_STATUS.json](docs/PROJECT_STATUS.json) for bookkeeping. The [project charter](docs/PROJECT_CHARTER.md) defines the Combat Lab v1 goal, and the [gameplay contract](docs/GAMEPLAY_CONTRACT.md) defines the combat behavior.

## Run and verify

Open `project.godot` in Godot 4.8 and run the project. From the repository root, use Python 3 and set `GODOT_BIN` to your Godot executable for the smoke and export scripts.

```sh
python scripts/validate_project.py
python scripts/run_smokes.py
```

To build the Windows playtest package, install the matching Godot export templates and run `python scripts/build_windows.py`. It writes `build/windows/AshRequiem.exe` and a versioned Win64 zip under `build/`. See the [build script](scripts/build_windows.py).

## Work on the project

- Repository instructions and development workflow are in [AGENTS.md](AGENTS.md).
- For Dot’s Part I campaign team, active milestone, acceptance gates and lane ownership, use the [Dot campaign handoff](docs/campaign/endgame-r01/DOT_HANDOFF.md). The Codex team has a separate configuration.
- Code ownership, entry points, and focused smoke commands are in the [game code map](game/README.md).
- Feature scope and acceptance criteria are in the [feature catalog](docs/FEATURE_CATALOG.md) and [roadmap](docs/ROADMAP.md).
- Asset provenance and licensing are tracked in the [third-party policy](docs/THIRD_PARTY_POLICY.md) and [third-party notices](THIRD_PARTY_NOTICES.md).

The repository currently grants no project-wide reuse license.
