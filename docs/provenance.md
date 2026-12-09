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


## PROV-0003 — Project-owned bootstrap primitive

- **Manifest ID:** `AR-PO-0001`, `AR-PO-0002`
- **Feature:** `P0-F02`
- **Kind:** project-owned Godot bootstrap script and primitive scene
- **Local paths:** `bootstrap/bootstrap.gd`; `bootstrap/main.tscn`
- **Original author:** ASH REQUIEM project
- **Authoritative source:** this repository
- **Source version/commit:** first-party repository history
- **License and proof:** `PROJECT_OWNED`; repository owner declaration and project history
- **What was used:** original bootstrap script and a built-in Godot primitive scene created for ASH REQUIEM.
- **What was deliberately excluded:** external art, third-party source, imported models/textures/audio, and any GDQuest/Axis material.
- **Modifications:** maintained only by project feature work.
- **Required notices:** none.
- **Reviewer and date:** P0-F05 provenance baseline review, 2026-12-02.
- **Status:** `PROJECT_OWNED`

## PROV-0004 — P0-F05 provenance enforcement source

- **Manifest ID:** `AR-PO-0022`, `AR-PO-0023`
- **Feature:** `P0-F05`
- **Kind:** project-owned Python governance source and regression/QA driver
- **Local paths:** `scripts/governance_provenance.py`; `scripts/test_governance_provenance.py`
- **Original author:** ASH REQUIEM project
- **Authoritative source:** this repository
- **Source version/commit:** P0-F05 implementation history
- **License and proof:** `PROJECT_OWNED`; repository owner declaration and project history
- **What was used:** original standard-library-only provenance snapshot validation and synthetic QA controls.
- **What was deliberately excluded:** external scanner libraries, license databases, copied third-party code, and network-based legal classification.
- **Modifications:** feature-scoped project maintenance only.
- **Required notices:** none.
- **Reviewer and date:** P0-F05 implementation review, 2026-12-02.
- **Status:** `PROJECT_OWNED`

## PROV-0005 — Cinematic development menu preview

- **Manifest IDs:** `AR-PO-0103`, `AR-PO-0104`.
- **Local paths:** `game/ui/main_menu.gd`, `game/ui/art/ash_menu_background.webp`.
- **Origin:** original menu code written for ASH REQUIEM; background generated with ChatGPT/OpenAI image generation on 2026-12-09, generation ID `94460ad0-5869-44c9-9c84-a5d1ac1cebdc`. No supplied external reference or named artist imitation. No distributed font binary; uses OS font fallback.
- **Provider terms:** [OpenAI Services Agreement §4.1](https://openai.com/policies/services-agreement/) and [Terms of Use, Content](https://openai.com/policies/terms-of-use/) assign provider rights in output to the applicable customer/user, to the extent allowed by law; output may not be unique. The owner explicitly requested use and publication of this generated background. PROJECT_OWNED denotes project-origin material for this preview, not a guarantee of copyright, exclusivity, or account-specific commercial clearance. Confirm applicable account rights before final commercial release.
- **Derivation:** Pillow resize to 640×360 and WebP quality 15 for connector transfer. SHA-256 `1bc73efa44558a68791685e7dcfd90d16782a7f0b6eba57c3694e56a15444702`; verified Git blob `39b79060baa8e8d7301f0675a9acb8390d5948b6`. Higher-resolution source remains outside repository.
- **Scope:** owner explicitly requested main integration for local playtesting. P7-F04 association in the manifest is the eventual menu/settings feature, not an early feature start, READY/PASS record or accepted ADR. Existing playtest UI is already on main. Preserve all session callbacks and combat code. No governance, status, CI or acceptance rule changes. This is a development preview outside the normal feature gate; validator, independent review and native Godot visual/shell smoke are pending. Do not treat it as a verified release.
