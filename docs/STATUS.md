# Status — 2026-12-11 (updated after Chain Issen, defense tuning and readability merges)

Human-readable companion to `PROJECT_STATUS.json`. Local `main`, not pushed. Smoke suite 46/46, `validate_project.py` OK, Windows build `build/windows/AshRequiem.exe` boots headless.

## How the status file is read

The owner ran fast-lane mode (phase gating skipped to reach a playable build sooner). As a result most P3–P7 features exist in code with automated smokes but **no gate report and no manual scenario run**. They are marked `IN_PROGRESS` ("built, awaiting gate"), not `PASS`. Gate features stay `PLANNED`.

| Phase | Built | Still missing to PASS |
|---|---|---|
| P3 Ground combat | Light chain, heavy branches, dash attack, dodge, guard/perfect guard, grunts, 3v1 | P3-F08 tuning gate (human playtest + report) |
| P4 Aerial | Launcher, aerial continuation, slam, juggle limits, readability, dedicated jump | P4-F06 reliability gate |
| P5 Precision & souls | Precision windows, True Issen, Deflect Issen, elite posture, souls with global absorb | P5-F04 Chain Issen now implemented (smoke only, no gate report); P5-F07 balance gate |
| P6 Style & feedback | Style score/decay, presentation pass, Ash Caster, options/performance | P6-F06 full-combat tuning gate |
| P7 Vertical slice | Arena + wave director, 3-wave encounter, results/restart, Windows packaging | P7-F04 physical gamepad test on the packaged exe (owner), P7-F05 final QA, P7-F06 owner acceptance |

## Built beyond the v1 scope (owner request)

Multiple weapons (Requiem Blade, twin blades, gauntlets, Gravechain, Ashen Longbow) with switching and an Armory screen; three characters with kits and stats; CC0 KayKit rigged models and Quaternius weapon models; gothic arena and menu; target lock; dodge afterimage; key/pad rebinding with conflict checks; skill tree plan and mockup (`SKILL_TREE_PLAN.md`, `skill_tree_mockup.html`, not implemented).

## Known issues

- Enemies are procedural primitives (no models).
- No air dash; dodge is ground-only. Afterimage ghosts have no weapon.
- Bow pose verified in captures for Ser Ashcroft only.
- Quaternius Superhero alt model: 3 referenced textures absent from the pack (import warnings).
- `tests/p0_f03` T06 expects the old `bootstrap/main.tscn` main scene (outside `run_smokes.py`).

## Next (recommended order)

1. Skill tree (see `skill_tree_plan.html`), then the enemy phase (real enemy models, roster). Chain Issen is done.
2. Owner playtest + physical gamepad test on the packaged exe; tune from playtest logs.
3. Gate reports P3–P7, final QA, owner acceptance (v1 done).
4. Then the milestones in [LONG_TERM_ROADMAP.md](LONG_TERM_ROADMAP.md).
