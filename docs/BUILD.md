# Windows build

```
python scripts/build_windows.py
```

Produces `build/windows/AshRequiem.exe` (single file, embedded pack) and `build/AshRequiem-<version>-win64.zip`
containing the exe, `README-PLAY.txt` (controls generated from the InputMap), `THIRD_PARTY_NOTICES.md` and
`GODOT_ENGINE_NOTICES.txt`.
`build/` is not committed.

- Version: `config/version` in `project.godot`. Keep `file_version` / `product_version` in `export_presets.cfg` in step (the script warns on mismatch).
- Presets: `Windows Release` (used by the script) and `Windows Debug` (console wrapper, for diagnosing crashes; export manually).
- Excluded from the pack: `tests/`, `spikes/`, `scripts/`, `bootstrap/`, `docs/`, `*.md`.
- Requires Godot export templates `4.8.stable` in `%APPDATA%/Godot/export_templates/`. If missing, the script exits non-zero with install steps (Editor > Manage Export Templates).
- Godot binary: `$GODOT_BIN`, else the default console build (same as `scripts/run_smokes.py`).
- Engine licences: after changing the Godot version, regenerate with the new binary and commit the result:
  `godot --headless --path . --script res://scripts/generate_engine_notices.gd`.
- Provenance check of the release: `python scripts/scan_provenance.py build/AshRequiem-<version>-win64.zip`.
- Boot check: `build/windows/AshRequiem.exe --headless --quit-after 300`.
