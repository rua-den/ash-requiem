# P3 — Ground combat slice: phase-gate report (2026-12-17)

**Verdict: PASS, by owner direction.** The owner asked in chat on 2026-12-17 to close the phase ("start làm hết để chốt phase"). That is the acceptance recorded here. The evidence below is what backs it; the gaps are listed so nobody reads this as more than it is. Builds on [the 2026-12-16 evidence note](P3-F08-ground-combat-playtest.md).

Revision: `main` `9c2abd5` plus the working-tree fix and smoke described under "Defect found and fixed". Full `python scripts/run_smokes.py` and `python scripts/validate_project.py` results are in `docs/STATUS.md` ("Verification").

## Defect found and fixed in this gate

| | |
|---|---|
| Defect | Enemies were clamped to a circle of radius 11 (`AshEnemyMotion.move_clamped`, `ARENA_RADIUS` in `game/playtest/playtest_arena.gd`), while the player can stand anywhere in the square floor up to about 11.9 on each axis. A player parked in a corner (for example `(11, 11)`) was out of reach: three real grunts froze in APPROACH about 4.6 m away and took **zero** attack tokens in 30 s. Casters had the same hole (their bolts were culled at radius 14, player corner distance up to about 16.8). This is a reproducible "no one can attack me" state, which the charter's "no reproducible stuck combat state" criterion forbids. |
| Fix | Enemies clamp to a square of half-extent `arena_radius` (a superset of the old circle, identical away from the corners). Caster edge avoidance and bolt culling use the same square metric (`AshEnemyMotion.edge_distance`, `edge_normal`). |
| Proof | New `tests/playtest/ground_layout_smoke.gd`: corner layout failed before the fix (0 of 3 grunts attacked), passes after. `replay_trace_run.gd mode=off` hash is identical with and without the change (`163fb4a3…0a94`, 1320 ticks). |

## Mandatory proof by feature

"Smokes" are the automated tests that exercise the area (matched by what the file tests, not a line-by-line audit). "Owner" means the owner's own 2026-12-17 sessions (see below).

| Feature | Automated | Owner | Not covered |
|---|---|---|---|
| P3-F01 light chain | `player_mechanics_smoke`, `light_combo_anim_smoke`, `input_chord_smoke` (early, chorded, buffered presses) | chains used in all four sessions | none known |
| P3-F02 heavy branch | `player_mechanics_smoke`, `weapon_smoke`, `input_chord_smoke` | used | none known |
| P3-F03 dash attack | `player_mechanics_smoke`, `weapon_smoke` | used | no dedicated wall-penetration case beyond the boundary colliders (`arena_bounds_smoke`) |
| P3-F04 dodge | `player_mechanics_smoke` (charges, invulnerability), `defense_timing_smoke`, `ground_layout_smoke` (corner/wall, not trapped) | used; `dodge_no_charge` rejections seen while mashing | render-rate independence is only exercised by the fixed 60 FPS runner |
| P3-F05 guard / Perfect Guard | `defense_timing_smoke` (window boundaries), `issen_smoke`, `chain_issen_smoke` | **no guard or perfect guard succeeded in the logged sessions** | human feedback-clarity proof for guard |
| P3-F06 grunt and coordination | `enemy_grunt_smoke`, `enemy_token_park_smoke`, `ground_layout_smoke` (attacker cap, no starvation, no deadlock) | grunts fought in every session | **no off-screen rule test exists**; telegraph review is by eye only |
| P3-F07 three-versus-one | `ground_layout_smoke` (5 layouts: corner, flat wall, stacked crowd, surround, wall between), `target_lock_smoke`, `encounter_smoke`, `move_blocked_smoke`, `arena_bounds_smoke`; headless pressure fixture 8/8 at 18,000 ticks ([note](P3-F08-ground-combat-playtest.md), not re-run today) | three-grunt wave 3 cleared in sessions 1 and 2 | native Windows soak |
| P3-F08 tuning gate | all of the above, 97/97 smokes before this change | see below | **no written feel notes**; clean-context review recorded below |

## Owner sessions (2026-12-17, build `5cbcae5`, from `docs/STATUS.md`)

Two Combat Lab wins (rank A and rank B, about 96 s), one run left from Pause, one Endless run to wave 10. No deaths. Three True Issen. 60 FPS median in the Lab. The logs measure; they do not say how the fights felt, and the owner left no feel notes. Acceptance of "enjoyable enough to add aerial complexity" therefore rests on the owner's decision, not on a measurement.

## Known residual risks (not blockers for this decision)

1. No human proof of guard or Perfect Guard in the logged sessions.
2. No off-screen attack rule is tested.
3. Windows frame time varied between sessions (41 FPS median in the Endless session); cause not established.
4. Physical Windows keyboard and gamepad (P7-F04) and native Windows performance remain NOT_RUN.

## Clean-context review

A read-only reviewer with no prior context ran the `ash-review` skill on the working-tree diff and on `5cbcae5..HEAD`: **no BLOCKER**. It confirmed the square clamp is the only enemy clamp (grunt, elite, caster all go through `move_clamped`), that nothing changes away from the corners, and that the bolt cull really deleted bolts aimed at a cornered player. Remaining circular checks are player-side (Issen radius 11 in `nokori_kit.gd`, `player.gd`) or spawn-side (`tutorial_director.gd`) and were left alone. Minor notes, accepted: `flat_wall` puts the player only 0.3 m beyond the old circle, so only `corner` guards this regression; `edge_normal` picks the x axis at an exact corner (cosmetic).
