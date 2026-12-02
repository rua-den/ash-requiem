# P0-F03 Test Report — candidate testing handoff

- **Feature:** P0-F03 — Input, collision, debug, and reference conventions
- **Candidate:** `756927ef897b6d27a2c10b4c7638fa0fe8266950`
- **Date:** 2026-12-02
- **Report status:** IN_PROGRESS
- **Builder:** OpenAI GPT-5.6 Sol
- **Runtime tester:** pending @milo Windows session
- **Engine required:** `4.7.2.stable.official.ed1daf0bf`

## Candidate freeze

Changed implementation paths:

- `project.godot`
- `tests/p0_f03/validate_conventions.gd`
- `tests/p0_f03/keyboard_probe.gd`
- `tests/p0_f03/keyboard_probe.tscn`
- P0-F03 feature/status documentation only

Preliminary full-diff audit: ALLOWED. No `game/`, `spikes/`, `addons/`, plugin, gameplay, generic input framework, gamepad mapping, CI workflow, asset, player motor, input buffer, camera, targeting, combat, enemy, UI, audio, style or soul implementation is present.

## Required cases

| Case | Current result | Required proof |
|---|---|---|
| P0-F03-T01 | PENDING_RUNTIME | Exact 14-action InputMap and physical-key configuration |
| P0-F03-T02 | PENDING_RUNTIME | Mapping positive/negative, modifiers, logical-only key, unmatched release |
| P0-F03-T03 | PENDING_RUNTIME | Deadzones and radial-policy boundary fixture |
| P0-F03-T04 | PENDING_RUNTIME | Exact 3D collision names/bits; 2D and layers 8–32 untouched |
| P0-F03-T05 | PENDING_RUNTIME | Debug flag truth table plus disabled/enabled launches |
| P0-F03-T06 | PENDING_RUNTIME | Locked Godot/display/renderer/physics/export configuration |
| P0-F03-T07 | PENDING_RUNTIME | Deterministic seed repeat/reset/negative boundaries |
| P0-F03-T08 | PENDING_RUNTIME | P0-F02 clean import/bootstrap/path-with-spaces/Windows export regression |
| P0-F03-T09 | PARTIAL | Static scope audit complete; canonical governance and final review still required |
| P0-F03-T10 | PENDING_PHYSICAL_WINDOWS | Two real physical-keyboard smoke sessions |

No case is counted PASS until its required command/evidence is captured against this candidate or an explicitly recorded fix candidate.

## Commands for the Windows tester

From a clean checkout of the candidate branch, with `GODOT_BIN` pointing to the verified standard 4.7.2 editor/console binary:

```powershell
python scripts/validate_project.py --all
python scripts/run_checks.py --all --require-godot
& $env:GODOT_BIN --version
& $env:GODOT_BIN --headless --path . --editor --quit
& $env:GODOT_BIN --headless --path . --script res://tests/p0_f03/validate_conventions.gd
& $env:GODOT_BIN --headless --path . -- --smoke-test
```

The convention validator must print PASS for P0-F03-T01 through P0-F03-T07 and `AR_P0_F03_AUTOMATED_SUMMARY PASS cases=7`, exit 0, and produce no unexpected Godot parser/runtime error.

For T05 disabled launches:

```powershell
& $env:GODOT_BIN --path . res://tests/p0_f03/keyboard_probe.tscn
& $env:GODOT_BIN --path . res://tests/p0_f03/keyboard_probe.tscn -- --ar-debug
& $env:GODOT_BIN --path . res://tests/p0_f03/keyboard_probe.tscn -- --ar-debug-input
```

Each must print `AR_P0_F03_PROBE_DISABLED`, produce no input marker, and exit nonzero in a bounded way.

Enabled physical smoke:

```powershell
& $env:GODOT_BIN --path . res://tests/p0_f03/keyboard_probe.tscn -- --ar-debug --ar-debug-input
```

Follow `docs/features/P0-F03-input-collision-debug-conventions.md` §11 twice from fresh launches. Record raw console logs and observed-versus-expected results in `operational-smoke-report.md`.

T08 also repeats the P0-F02 clean-cache and path-with-spaces bootstrap checks, creates the unchanged `Windows Development` export using the matching templates, launches it outside the editor, and verifies both bootstrap markers with no Godot `ERROR:` or `WARNING:`.

## Current limitations

This builder environment has GitHub repository access but no runnable Godot binary and no physical Windows keyboard session. Therefore no Godot-runtime or physical-input PASS is claimed here. The next meaningful test step is the Windows session rather than additional speculative code.
