# Provenance Ledger

This ledger supplements `asset_manifest.csv` with narrative records for external research, imported source, and nontrivial project-owned material.

## Record format

```text
ID:
Feature:
Kind:
Local paths:
Original author:
Authoritative source:
Source version/commit:
License and proof:
What was used:
What was deliberately excluded:
Modifications:
Required notices:
Reviewer and date:
Status:
```

## PROV-0001 — GDQuest RoboBlast research reference

- **Feature:** `P0-F01`, planning reference for later P0/P1 work
- **Kind:** external source-code research; no imported files at this time
- **Local paths:** none
- **Original author:** GDQuest and repository contributors
- **Authoritative source:** `https://github.com/gdquest-demos/godot-4-3d-third-person-controller`
- **Pinned commit:** `b3bd6e81084f568be8aa44a69a0c2b1e52e806b3`
- **License proof:** upstream `LICENSE` at the pinned/current repository; MIT for source code, scene files, shaders, and generally Godot-generated resources; CC-BY-NC-SA 4.0 for image textures and 3D models
- **What was used:** repository structure and selected scripts were inspected to evaluate whether it should be a starter base. The resulting plan treats it as reference material only.
- **Deliberately excluded:** all models, textures, UI art, level art, enemy art, and any other CC-BY-NC-SA art; the complete project tree; Git history; upstream remote; direct fork relationship
- **Modifications:** none because no file has been imported
- **Required notices:** none in distributed code until an MIT-covered file or substantial portion is actually imported; this research record remains for traceability
- **Status:** `RESEARCH_ONLY`

## PROV-0002 — Axis behavioral reference

- **Feature:** design research preceding P0
- **Kind:** black-box gameplay inspiration only
- **Local paths:** none
- **Original author/source:** Axis demo page previously reviewed by the project owner; no verified reuse license
- **License proof:** insufficient for reuse
- **What was used:** only high-level observation that melee action prototypes may contain lock-on, dodge, hitstop, and stagger concepts
- **Deliberately excluded:** every code file, scene, model, texture, animation, shader, configuration file, numeric table, and dependency
- **Modifications:** none
- **Required notices:** none because nothing is imported
- **Status:** `BLACK_BOX_REFERENCE_ONLY`

## Future records

Add one record before or in the same commit as any direct third-party code or nontrivial external asset. Reference its stable manifest ID and exact local paths. Never replace this ledger with a chat statement.
