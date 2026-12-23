# P7 — Combat Lab vertical slice: phase-gate report (started 2026-12-18)

**Verdict: REVIEW (evidence compiled 2026-12-18, owner steps pending).** The loop, results and package exist and are tested headless. Physical gamepad proof (P7-F04) is deferred by the owner until they are at home; final QA (P7-F05) and owner acceptance (P7-F06) have not started. Not a PASS.

Revision: `main` `b211a5d`. Version 0.8.3.

## Build and suite facts (2026-12-18)

- Windows build on Godot 4.8 exported and launched: `build/AshRequiem-0.8.3-win64.zip`, 211 MB exe, headless launch exit 0 (`build/windows/AshRequiem.exe --headless --quit-after 300` per `docs/BUILD.md`). This proves the package boots; it is not the clean-machine keyboard smoke or the gamepad proof.
- `python scripts/run_smokes.py --jobs 4`: **99/99** passed. The new `aerial_route_20_smoke` (P4 lane) adds one more smoke.
- `python scripts/validate_project.py`: run at the end of this lane (see commit message).
- CI on 4.8 not run; replay baseline hash and `validate_conventions.gd` not re-run on 4.8 in this lane.

## Exit-gate checklist (docs/ROADMAP.md)

| Gate item | State | Basis |
|---|---|---|
| Complete three-wave run lasts about 5 to 10 minutes | **FAILS on current evidence** | Both owner Lab wins (2026-12-17) took 95 to 96 s (rank A and B); a scripted bot takes 47 to 106 s (below). Owner decision needed: retune the encounter to the roadmap duration, or amend the criterion (an ADR; the criterion must not be weakened just to pass). |
| A fresh player completes the loop without developer help | NOT RUN | `tutorial_smoke`, `intro_gate_smoke`, `tutorial_exit_smoke` cover the guided flow headless; needs a person who has not seen the game. |
| Results report highest style, max combo, True/Deflect/Chain Issen, damage taken, clear time | PASS (automated) | `encounter_smoke`: rank, max combo, issen_true/deflect/chain counts, damage_taken, time asserted; zero-action defeat reports zeros; `run_end_smoke` (Results input grace, Retry/Main Menu focus), `run_records_smoke`. |
| Immediate restart works without stale state | PASS (automated); hand soak not done | `arena_restart_soak_smoke` (18 restarts from awkward states), `encounter_smoke`, `run_end_smoke`, `orphan_leak_smoke`, `perf_enemy_pool_smoke`. |
| Windows package launches on the accepted clean environment | PARTIAL | Boot check passes on the dev machine (above); no clean machine. |
| No unresolved BLOCKER or MAJOR | NOT ASSESSED | Needs the P7-F05 known-issues list. Open items in `docs/STATUS.md` (frame-time variance, no off-screen rule test, no air dash) have not been classified. |
| Final provenance scan passes | NOT RUN | `THIRD_PARTY_NOTICES.md` and `docs/asset_manifest.csv` were updated with the Kagari R34 CC0 inputs on 2026-12-18; no scan against the shipped pack. |
| Owner explicitly accepts or rejects AR-CLV1 | NOT YET | P7-F06. |

## Per-feature evidence

| Feature | Automated smokes (assertions read) | Owner sessions | Not covered / needs owner |
|---|---|---|---|
| P7-F01 arena and wave director | `arena_integration_smoke` (real arena, wave 1 spawns 1 grunt, grunt damages player, real hitbox kills it), `arena_roster_smoke` (seeded ring positions match the reference, same RNG draws), `arena_bounds_smoke`, `encounter_smoke` (waves start/clear in order, empty encounter spawns nothing, no spawn while enemies alive), `enemy_token_park_smoke`, `ground_layout_smoke` | arena used in every session; wave 3 reached in three of the four 2026-12-17 sessions (the fourth left at wave 2) | restart soak; "stale entities" check beyond orphan and pool smokes; deterministic seed run not re-measured on 4.8 |
| P7-F02 three-wave composition | `encounter_smoke`: `combat_lab.tres` loads with 3 waves, spawn totals grunt 9 / caster 2 / elite 1, completion after last wave | two complete Lab wins (rank A, rank B, about 96 s) | **duration 96 s vs 5 to 10 min target**; encounter-purpose review (learning / spatial pressure / elite precision); no caster events in logs, so the mixed wave's caster pressure has no owner evidence |
| P7-F03 results and restart | `encounter_smoke`, `run_end_smoke`, `run_records_smoke` (see gate table) | Results seen twice (win), records board written correctly per `docs/STATUS.md` | repeated restart by hand; a death-to-Retry loop on the packaged exe |
| P7-F04 Windows build, settings, packaging | `options_smoke`, `display_smoke`, `audio_smoke` (settings persist), `user_config_isolation_smoke`, `shell_smoke`, `input_conflict_smoke`, `pad_pause_smoke`, `options_smoke` gamepad status row text; build and headless boot (above) | Editor runs only; no run of the packaged exe | clean-machine launch and keyboard smoke; **physical gamepad proof on the exact candidate: DEFERRED by owner until at home (ADR-0026)**; settings persistence across a real exe restart; notices present in the zip (zip contents not inspected here) |
| P7-F05 final QA | full suite 99/99 once | n/a | repeated full runs, soak, performance, crash/log review, provenance scan, known-issues list, release-candidate report, all phase gates rerun |
| P7-F06 owner acceptance | n/a | n/a | owner decision and, if accepted, the next-milestone ADR or explicit stop |

## Automation added 2026-12-23 (no game code changed)

- `encounter_clear_{katana,gauntlets,twin_blades,chain_whip,bow}_smoke`, one file per weapon (P7-F02, P7-F03): each weapon clears all three waves through real hits, 40 kills (12 before the encounter was lengthened), Victory, matching Results, no bolt or arrow left flying. The bot cannot die and steps straight to targets, so the times are a floor, not a human time:

| Weapon | Clear time | Rank | Max combo | Before lengthening (12 kills) |
|---|---|---|---|---|
| katana | 304.6 s | B | 29 | 60.4 s |
| gauntlets | 307.1 s | B | 33 | 87.8 s |
| twin blades | 144.3 s | B | 34 | 47.2 s |
| chain whip | 309.2 s | C | 19 | 105.5 s |
| bow | 177.6 s | C | 30 | 57.1 s |

No human time has been measured on the longer encounter; the exit-gate verdict above still refers to the 12-kill one.

- `arena_restart_soak_smoke` (P7-F01, P7-F03): 18 restarts from mid-Slam, held keys, Issen slow-motion, a bolt in flight, defeat then Retry and victory then Replay. Each new run moves and attacks at normal time scale with clean stats. After warm-up, node, orphan and resource counts are identical and objects differ by under 10.
- Same file, 30 Endless waves in one session: the enemy pool stays at 7, nodes and objects stay flat between wave 16 and wave 30, orphan peaks do not rise.

Still not covered: restart through the Main Menu on the packaged exe, a soak longer than a few simulated minutes, memory and frame time on real hardware.

## Owner manual steps still needed (P7)

- [ ] Time three full Combat Lab runs on the packaged exe (clean user profile); record clear time. Decide: lengthen the encounter or amend the 5 to 10 minute criterion (record the ADR).
- [ ] Give the exe to someone who has not played it; record whether they finish without help and where they stalled.
- [ ] Do 10 quick restarts (win, defeat, Retry, Main Menu); record any stale enemy, HUD value or input lock.
- [ ] Unzip on a second Windows machine with no Godot; record launch, keyboard controls, settings after restart. Check the notices file is in the zip.
- [ ] DEFERRED (at home): physical gamepad proof per P7-F04 (connection, neutral drift, cardinal and diagonal movement, press/release, disconnect and reconnect, keyboard fallback), with notes or video.
- [ ] After the above: review the known-issues list, mark each BLOCKER/MAJOR/MINOR, then record accept or reject of AR-CLV1.

## State bookkeeping

No state change (validator rejects `REVIEW`; scripts are outside this lane). P7-F05 and P7-F06 stay `PLANNED`; P7-F04 stays `IN_PROGRESS` because the gamepad proof is outstanding.
