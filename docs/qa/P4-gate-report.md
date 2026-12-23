# P4 — Aerial combat slice: phase-gate report (started 2026-12-18)

**Verdict: PASS, by owner decision (2026-12-23).** The owner accepted the automated and bot results as enough to close this phase, as for P3. That decision is the acceptance; it does not turn the open rows below into proof. The gate table and the hand-check list keep their original states.

**Not checked by hand at acceptance:**

- The 20 consecutive ground, launcher, air, slam routes: 20/20 in a headless script only, never by a person.
- Any route in a native window at different render rates; 30, 60 and 144 FPS were headless.
- Whether player and target read well in the air, near walls and at full height (geometry is tested, eyes are not).
- A person trying to juggle forever, with several grunts or an elite.
- A Slam that hits in an owner log: two were pressed in the logs of 2026-12-23, none hit.

**Evidence verdict before the decision: REVIEW (compiled 2026-12-18).** Automated coverage is broad and the headless 20-route run passes; the manual and render-rate parts of the exit gate are not done, so this is not a PASS. `PROJECT_STATUS.json` stays `IN_PROGRESS` (see "State bookkeeping").

Revision: `main` `b211a5d` (Godot 4.8) plus the new `tests/playtest/aerial_route_20_smoke.gd`. Full suite 99/99 on 2026-12-18 (`python scripts/run_smokes.py --jobs 4`, before the new smoke was added, so 100 with it; the new smoke alone was run and passes). Windows build on Godot 4.8 exported and launched: `build/AshRequiem-0.8.3-win64.zip`, 211 MB exe, headless launch exit 0 (reported by the orchestrator, 2026-12-18).

## Exit-gate checklist (docs/ROADMAP.md)

| Gate item | State | Basis |
|---|---|---|
| Ground opener -> launcher -> aerial continuation -> slam succeeds 20 consecutive times | PARTIAL | `aerial_route_20_smoke`: 20/20 on one player (Katana, 60 FPS). `aerial_route_matrix_smoke` (2026-12-23): the route lands with all five weapons at 30, 60 and 144 rendered FPS in headless fixed stepping. Still open: the owner's sign-off of the scenario and a native-window run. |
| Player and target readable, acceptable framing | NOT PROVEN (geometry automated) | `aerial_framing_smoke` projects both bodies and ground cues through the live camera at the centre and in an occluded corner up to the height cap; `aerial_smoke` marker, `camera_wall_smoke`, `camera_zoom_smoke`. Whether it reads well needs eyes. |
| Normal enemies cannot be juggled indefinitely | PASS (automated) | `aerial_smoke`: spam juggle forced down after the hit budget (body, grunt, caster, and a 1500-frame player mash route), limit-forced fall knocks down with get-up and relaunch immunity. |
| Elite-ineligible launch behaviour deterministic | PASS (automated) | `aerial_smoke`: intact elite not launched while posture holds, still hit; launchable once posture is broken; `launcher_pose_smoke`: protected elite hit but not launched. |
| Ground combat regressions green | PASS (automated) | 99/99 on 2026-12-18. |

## Per-feature evidence

"Smokes" were opened and the assertions read (not matched by name). Owner = `docs/playtests/*.jsonl` (12 Editor sessions, 2026-12-16 and 12-17, game 0.8.3, source heads before the Godot 4.8 upgrade) summed from the `session_end` records.

| Feature | Automated smokes (what they assert) | Owner sessions (what the logs prove) | Not covered / needs owner |
|---|---|---|---|
| P4-F01 launcher | `aerial_smoke`: ineligible body not launched, eligible launches, grunt/caster/elite lifts, launcher action lifts a grunt, follow-jump, Space buffering and grace (startup, hitstop, recovery, whiff, elite, late, pooled, guard cases); `launcher_pose_smoke`: per weapon (twin blades, gauntlets, bow) tip/hand pose, one exact hit, whiff gives no motion | 41 launcher actions started across 12 sessions, 15 follow-jumps in `aerial` events (gauntlets 15, twin blades 3, katana 3) | ceiling/obstacle launch case not found in any smoke; "framing report" never written; chain whip launcher only appears in the owner logs, not in `launcher_pose_smoke` |
| P4-F02 aerial continuation | `aerial_smoke`: air light chain damages and keeps grunt suspended, player stays aloft, juggle limit; `jump_smoke`: jump apex, buffer, coyote, no double jump, air budget, air attack restores gravity | air_light_1/2/3 started 57/42/27 times; air_finisher 5 | target drift and whiff/fall behaviour are only indirectly covered; deliberate-continuation feel unrecorded |
| P4-F03 finisher, slam, landing | `aerial_smoke`: air finisher spikes a grunt into knockdown, slam starts from air chain, shockwave damages a nearby enemy, landing recovery then state reset, slam refused on ground, enemy killed in air falls; `aerial_heavy_dive_smoke`: committed 45 degree (gauntlets) / straight (swords) dive, lands on the planned spot, hits at landing | **slam never started in any logged session (0 starts)**; gauntlet heavy dive once | no ground-height-variation test (floor is flat in every smoke); interrupted-slam and missing-target cases not found; owner has not performed a slam on a live build |
| P4-F04 juggle limits | see gate table above; `aerial_smoke` body, grunt, elite, caster, player mash scripts | `enemy_falls` 0 in all sessions (no evidence either way) | multiple-enemy exploit script and a repeated-route-on-same-target script; no human exploit attempt |
| P4-F05 readability | `aerial_smoke` ground marker under airborne grunt and player, hidden after landing; `camera_wall_smoke`, `camera_zoom_smoke`, `readability_smoke` (ground-level telegraph, lock ring and HP bar placement; not airborne) | none (logs do not record framing) | readability rubric at min and max height, occlusion cases, effects-off comparison, off-screen correction; all by eye |
| P4-F06 reliability gate | `aerial_route_20_smoke` 20/20 (see above) | owner never ran a scripted 20 routes | render-rate matrix, owner sign-off of the canonical scenario, ground-regression report beyond "suite green" |

## Automation added 2026-12-23 (no game code changed)

Headless fixed-step simulation. It says nothing about native-window frame pacing or feel.

- `aerial_route_matrix_smoke` (P4-F03, P4-F06): for each of the five weapons, ground Light, Launcher, Space follow, then 0, 2 or 3 air Lights and Slam (15 routes). The shockwave hits once, both bodies return to ground. Children at 30 and 144 FPS (2.0 and 0.42 physics ticks per rendered frame) fly the three-air-Light route with each weapon and give the same tick milestones and damage as 60 FPS (5 of 5 per rate).
- Same file, Slam edge cases per weapon: a hit during the dive cancels it with no late shockwave; target killed or despawned mid-dive (lands, hits nothing); Slam from a plain jump with no target.
- `aerial_juggle_exploit_smoke` (P4-F04): 18 s per weapon of Launcher / Space / air attack / Slam mashing against three unkillable grunts and an elite. Longest enemy air time 1.42 s, longest player air time 1.98 s (test bound 5 s); no relaunch inside get-up or immunity; an elite held at empty posture is never launched; all back down when input stops.
- Already present and missing from the tables below: `enemy_wall_launch_smoke` (launch against walls and corners), `aerial_framing_smoke` (above), `aerial_heavy_dive_smoke`.

Still not covered by automation: Slam and air routes over ground-height changes (the Lab floor is flat), readability rubric and effects-off comparison by eye, a human exploit attempt, the owner's first-ever Slam on a live build.

## Owner logs, 2026-12-23 14:38 and 14:40 (Campaign, Kane, katana)

Two Campaign runs (162 s and 171 s) at `7d7f4f2`. Launcher started 11 and 10 times, air lights 29 and 31, `air_finisher` 0 and 6. Slam was pressed once and no Slam hit is logged. Neither run is the Training route, so the 20-route sign-off stays open.

## Owner logs, 2026-12-23 16:46 and 16:48 (practice Lab, Kane, chain whip and twin blades)

Both logs are `session_kind: combat_lab`: the menu's ENTER LAB, which has no waves, rewards or records. The scored run is Pause, then 3-Wave Challenge. A third log (16:45) is a 3 s tutorial start.

Launchers 12 and 4, follow jumps 8 and 2, air lights 52 and 7 started. One Slam, 0 hits. No fall. The 20-route hand check is still open.

## Hand checks not done at acceptance (P4)

No longer required to close the phase. Left unticked because nobody ran them.

- [ ] On the 4.8 build, with the Katana and the Gauntlets, perform ground opener -> launcher -> air light x2 -> slam 20 times in a row on a grunt in Combat Lab Training; record successes, any camera loss, and the first failure.
- [ ] Repeat once at the lowest and once at the highest allowed render rate (VSync off and capped 30 FPS); record whether the route still lands. Closes the render-rate matrix.
- [ ] Launch a grunt next to a wall and under maximum juggle height; record whether player and target stay in frame and the shadow is readable. Fills the readability rubric.
- [ ] Try to juggle a grunt forever (mash, then mix launcher and slam, with 3 grunts); record whether anything stays up. Try an elite with posture intact.

## State bookkeeping

2026-12-23: P4 and all its features are `PASS` in `PROJECT_STATUS.json` by the owner's decision above.
