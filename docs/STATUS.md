# Status — 2026-12-17 (P3-F08 evidence recorded, 0.8.3, M1.5 started)

Human-readable companion to `PROJECT_STATUS.json`. Local `main` equals `origin/main` (everything from the 2026-12-12 handoff has since been pushed through PRs #63 to #80). Version 0.8.3 (`project.godot`). `python scripts/validate_project.py` OK. Full smoke result: see "Verification" below.

## How the status file is read

The owner ran fast-lane mode (phase gating skipped to reach a playable build sooner), and `AGENTS.md` treats phase and status as bookkeeping, not gates. Most P3 to P7 features therefore exist in code with automated smokes but **no gate report and no manual scenario run**. They are `IN_PROGRESS` ("built, awaiting gate"), not `PASS`. Gate features stay `PLANNED` until their evidence exists.

| Phase | Built | Still missing to PASS |
|---|---|---|
| P3 Ground combat | Light chain, heavy branches, dash attack, dodge, guard/perfect guard, grunts, 3v1 | P3-F08: human feel and readability run, wider wall/crowd/LOS layouts, gate report ([evidence](qa/P3-F08-ground-combat-playtest.md), explicitly "gate remains open") |
| P4 Aerial | Launcher, aerial continuation, slam, juggle limits, readability, dedicated jump; launcher follow/Space buffering fixed (#65, #66, #74) | P4-F06 reliability gate (20 consecutive routes) |
| P5 Precision & souls | Precision windows, True / Deflect / Chain Issen, elite posture, souls with global absorb | P5-F04 gate report (smoke only), P5-F07 accidental-trigger balance gate |
| P6 Style & feedback | Style score/decay, presentation pass, Ash Caster, options/performance, Show FPS toggle | P6-F06 full-combat tuning gate |
| P7 Vertical slice | Arena + wave director, 3-wave encounter, results/restart, Windows packaging | P7-F04 physical gamepad test on the packaged exe (owner, ADR-0026), P7-F05 final QA, P7-F06 owner acceptance |

## What changed since 2026-12-12

- **Roster:** two playable fighters, Kane and Kagari (#68). Earlier notes that mention three characters or Nokori are historical.
- **Loadout:** weapons are browsed in two image-first slots with thumbnails (#63); gear fit fixes for Katana, twin blades, gauntlets (grip, neutral axes, scale).
- **Targeting:** hard lock transfers only on confirmed defeat (#64).
- **Aerial:** launcher poses, Space buffering after a confirmed lift, follow grace through recovery (#65, #66, #74).
- **Playtest tooling:** Editor runs export a sanitized shareable log automatically (#67, #71, #72); performance samples carry rendering context (#78); the logger records every authoritative arena kill (#77); persistent Show FPS toggle (#75).
- **Results:** mapped keyboard confirm works on the focused action (#79).
- **Branding:** Ember Crest application icon and Ember Warden helmet adopted, provenance recorded.
- **Skill tree:** discoverable in the Editor behind an explicit opt-in (#69, `SkillTreeFlags`); icon-only tiles (#75). The shipped flag default is still OFF.
- **QA:** [P3-F08 evidence note](qa/P3-F08-ground-combat-playtest.md): headless pressure fixture 8/8, authored 3-wave 6/6, near-wall 8/8, Linux real-GUI Results/retry flow, CI 94/94 on #79.

## Built beyond the v1 scope (owner request)

Weapons (Requiem Blade/katana, twin blades, gauntlets, Gravechain, Ashen Longbow) with switching and an Armory; character kits and stats; CC0 KayKit rigged models and Quaternius weapon models; gothic arena and menu; target lock; dodge afterimage; key/pad rebinding with conflict checks; tutorial; skill tree S0 to S5 plus Vows behind the OFF flag ([SKILL_TREE_PLAN.md](SKILL_TREE_PLAN.md), [skill_tree_balance.md](skill_tree_balance.md), ADR-0027).

## Open items that need the owner

1. Human ground-combat playtest (P3-F08), then gate reports P3 to P7.
2. Physical Windows keyboard and standard-gamepad proof on the packaged exe (P7-F04); native Windows performance qualification. Both are NOT_RUN.
3. Windows Editor frame rate dropped to about 45 to 50 FPS in earlier samples, cause not established; measurement procedure is in the P3-F08 note.
4. Skill tree balance: MAX is only about +8 to +10% damage rate against a +25 to +35% target; options in `skill_tree_balance.md`. Decide capstones, per-weapon mastery nodes and when `SkillTreeFlags` ships ON.
5. Enemy style: KayKit chibi skeletons stay for now; realistic set is an M2 decision.

## Known issues

- Carried over from the 2026-12-12 status, not re-verified on 2026-12-17: no air dash (dodge is ground-only); afterimage ghosts have no weapon.
- `tests/integration/validate_conventions.gd` T06 expects the old `bootstrap/main.tscn` main scene (outside `run_smokes.py`).
- The first `build_windows.py` run after a code change reports "export failed" on engine leak errors only; run it again.
- `weapon_visual_smoke` and `flow_sweep_smoke` can fail once under heavy CPU load and pass alone.
- Four `.import` files under `game/characters/models/third_party/kaykit_skeletons/` show as modified after reimport. They are caches and are not committed.

## M1.5 — Progression (started 2026-12-17)

Scope against [LONG_TERM_ROADMAP.md](LONG_TERM_ROADMAP.md) (owner start order, no ADR needed beyond ADR-0027):

| Item | State on 2026-12-17 |
|---|---|
| Skill tree S0 to S5, Vows, Mastery, Cinder banking | Built, behind OFF flag; replay hash unchanged with an empty profile |
| Versioned save/load profile (`user://skills.cfg`, `SkillProfile.VERSION` 1, corrupt/wrong-version loads empty) | Done |
| Endless mode | Exists (`PlaytestSession.endless`, main menu ENDLESS); no persistent best-score board |
| Local best-score board | Built (`game/progression/records/run_records.gd`, `user://records.cfg`, top 5 for Lab and Endless, BEST / NEW BEST on Results); independent of the flag; `run_records_smoke` |
| Balance pass | Options 1 and 2 applied (owner, 2026-12-17): +0.02 `damage_mult` on each capstone and +0.03 on each of the six tier 5 nodes; damage budget raised 0.12 to 0.30, tree uses 0.28 (ADR-0027 amended). Full matrix: MAX kill speed **+27% (A) / +30% (B)** on the clean dummy read, inside the +25 to +35% target. MID stays about +3% (target +10 to +15%): all new damage is late-tier |
| 30-run progression curve (exit criterion) | Harness built (`python scripts/progression_curve.py`, [progression_curve.md](progression_curve.md)). First measurement missed the plan (Combat Lab 13 to 16 Cinders per run, full tree about 93 runs). **Owner chose Cinder x3 and Mastery thresholds 100/300/750 (2026-12-17, ADR-0027 amended); re-measured: Lab about 42 Cinders per run, full tree about 33 to 39 runs (plan: about 30)** with the bot floor |
| Weapon/character unlock flow | Optional per roadmap, needs an owner decision; not started |

The full balance matrix was re-run on the merged tree twice on 2026-12-17 ([skill_tree_balance.md](skill_tree_balance.md)): Issen and guard windows unchanged and no profile cuts damage taken in a real fight by more than 30%, so "no stat path trivialises Issen or guard" holds; after option 2 the MAX offence is +27% to +30% on the clean dummy read (target +25 to +35%).

M1.5 is **not** closed: the pacing numbers come from bots, not human play, so they need a real-playtest check; Pyre Mastery xp is still slow in Endless (Pyre rank 3 at run 51 to 229); and Endless now out-earns the Lab per run (114 against 42 Cinders at wave 14). The skill tree flag is still OFF.

## Decisions already made (do not re-ask)

Realistic look over chibi for heroes; Kane and Kagari are the two playable characters; skill tree is a supplementary stat layer (all 3 Styles active, Vows, Mastery persists, Temper A/B on tier 2 to 4); the tree only buffs, never nerfs; Cinders never depend on tree effects; the tree ships OFF until the owner turns it on.

## Replay baseline

Replay baseline hash: `dbd6f0cd8c04da935b4675daed5d68aa4af71b532dc1b8244a1d74cb150a93a7` (recorded in the 2026-12-12 status after the bow lunge fix; not re-run on 2026-12-17; any change to it needs a labelled reason).

## Verification

2026-12-17, `main` at `9c6940a` plus the status edits only (before any M1.5 lane was merged): `python scripts/run_smokes.py` 94/94 passed (jobs=1, wall 494 s), `python scripts/validate_project.py` OK. Not run: Windows build, replay baseline hash, physical keyboard/gamepad.

After merging the three M1.5 lanes (records, capstone balance, progression curve; all uncommitted in the working tree): `python scripts/run_smokes.py` 95/95 passed (jobs=1, wall 370 s; the extra smoke is `run_records_smoke`), `python scripts/validate_project.py` OK. `user://records.cfg` was added to `UserConfig.PROTECTED_PATHS`.

After the pacing change (Cinder x3, Mastery thresholds 100/300/750; still uncommitted): `python scripts/run_smokes.py` 95/95 passed (jobs=1, wall 304 s), `python scripts/validate_project.py` OK, progression curve re-run (see M1.5).

After the offence change (tier 5 +0.03 damage, damage budget 0.30; still uncommitted): `python scripts/run_smokes.py` 95/95 passed (jobs=1, wall 293 s), `python scripts/validate_project.py` OK, full balance matrix re-run (see [skill_tree_balance.md](skill_tree_balance.md)).

## History

Earlier handoffs and the overnight log of 2026-12-11 and 2026-12-12 were condensed into the sections above. Use `git log --since=2026-12-11` and `docs/ARCHITECTURE_LOG.md` for detail.
