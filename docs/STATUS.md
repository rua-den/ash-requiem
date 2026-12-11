# Status — 2026-12-11 (updated after Chain Issen, defense tuning and readability merges)

Human-readable companion to `PROJECT_STATUS.json`. Local `main`, not pushed. Smoke suite 54/54, `validate_project.py` OK, Windows build `build/windows/AshRequiem.exe` boots headless.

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

## Handoff 2026-12-11 (evening)

Local `main` is 17+ commits ahead of `origin/main`, not pushed (owner pushes). Full smoke suite 54/54, `validate_project.py` OK, build `build/windows/AshRequiem.exe` (136.5 MB) rebuilt from this state.

Done today (all merged to local main): guard pose per weapon + readability, camera zoom, dodge/perfect guard retune, intro-card gate, Chain Issen, dodge-through facing fix, per-weapon guard poses, enemy restyle (colour only), wiki (`docs/wiki/index.html`, regenerate with `python scripts/build_wiki.py`), skill tree plan page (`docs/skill_tree_plan.html`) and S0+S1 (data, validator, applier, profile, banking; disabled, ADR-0027 PROPOSED), Quaternius CC0 characters (male + female bodies, UAL clips, procedural armor kit with cloth sway), class + skin system (4 classes, realistic default skins, chibi as locked alternate skins), Warden class, arena boundary + fall recovery, bow lock aim with lead + grip fix, lock auto-successor, user-config isolation (smokes can no longer write real settings).

Open decisions for the owner:
1. Lock successor currently also triggers when the target leaves range/screen/LOS, not only on death (owner asked for death). Recommended: restrict to dead/disabled.
2. Small lane proposed: brighten/lift the dark armor (heavy plate reads as black blobs), cover Kagari's bare legs, replace the chunky spiky Bow_Evil with a slimmer bow.
3. Accept ADR-0027 (skill tree) so S2 (Pyre UI) can start. Agent-assumed numbers to confirm: Cinder cap per run 200; Mastery xp 200/600/1500.
4. 13 skill-tree nodes have `pending_field` (missing tuning fields: per-action startup/recovery/reach, POST_HIT_INVULN_TICKS, Issen slow-mo, absorb range, max souls per absorb, combo/weapon-switch/once-per-wave rules). Add the fields before S3/S4.

Decisions already made (do not re-ask): realistic look over chibi; 4 classes + skins; Kagari and Nokori are female; Kagari/Nokori/chibi skins stay locked in PLAY (core dev, stats and lore not locked yet); skill tree is a supplementary stat layer (all 3 Styles active, Vows in M1.5, Mastery persists, Temper A/B on tier 2-4); order: skill tree first, then the enemy phase (real enemy models, roster, bosses).

Known weak spots: Warden has one sword clip (all katana attacks look the same); Kagari skin shows bare legs and some armor pieces are still cut to male proportions; hitting frames of the Quaternius animator are estimates (0.40-0.55); restart hitch of ~200 ms not solved; headless engine prints "material is null" errors when armored models are freed (not script errors).

Owner next steps: playtest the build, send "đọc log" (logs in %APPDATA%/Godot/app_userdata/ASH REQUIEM/playtest_logs), physical gamepad test (P7-F04), gate reports P3-P7.
