# P7 — Combat Lab vertical slice: release-candidate report (updated 2026-12-23)

**Verdict: not a PASS.** The candidate builds, boots and survives the soak, and the two films are now recorded from the owner's confirmation of 2026-12-23 ([known issues](P7-known-issues.md)), but the human steps have not been run. Accepting or rejecting it is the owner's decision (P7-F06).

Candidate: `526329f` (version 0.8.3; later commits change documents only). Release zip `AshRequiem-0.8.3-win64.zip`, SHA-256 `56c77aa8a0b99c71f852d69a1477335f29c3b62cd3bd352d027090c8bfb3980a`, exe 281 MB.

**Owner decision, 2026-12-23:** results from the Linux container count as the pass for this candidate. The Windows suite, the exe launch on Windows and GPU frame time stay listed as not run; they no longer block. The human scored run and accepting AR-CLV1 (P7-F06) are not covered by this decision.

## Build and suite facts

| Check | Result | Run by |
|---|---|---|
| `python scripts/run_smokes.py --jobs 10` on `526329f` | 169/169 passed, 361 s | main session, before the build |
| `python scripts/validate_project.py` | OK | rerun for this report |
| Windows build plus headless exe boot | built; one headless boot, exit 0, no error lines | main session; the 23 repeated boots below were on the earlier `fbd78cb` build |
| CI, replay baseline hash, `validate_conventions.gd` | not run | |
| Windowed launch, clean machine, physical keyboard or gamepad | not run | |

### Latest candidate, built in the Linux cloud session (2026-12-23, enemy batch)

Game code `a438370`; later commits change documents only. It adds skeleton looks, the burster and lancer (Endless and ENTER LAB only) and the second whip fix: [plan and results](../ENEMY_VARIETY_PLAN.md). Zip SHA-256 `6df1c7221e69cd20173e0d8e0d0899907a76612cdf2873a5d058c2579c170a73`; the file stays in that container, so rebuild on Windows.

| Check | Result |
|---|---|
| `run_smokes.py --jobs 4` | 179/179 on Linux, 310 s |
| `validate_project.py`, `scan_provenance.py` | OK, exit 0: 167 assets, all recorded |
| Export | built, exe 288 MB; not launched (no Windows) |
| `run_soak.py --pack`, 150 s: Lab katana, Endless bow, Endless katana | PASS, no errors during play; Endless reached waves 147 and 129 at 290 MB (270 MB before the two new kinds), Lab ended at 456 MB (438 before) |
| Scored Lab bot, 8 runs against the evening batch | 6 identical in time, hits and Style; the 2 whip heavy-mash runs differ, as that move was fixed |
| Read-only `ash-review` of `202ef3a..a438370` | no BLOCKER, 8 notes, recorded as BL-newfoes and BL-meshmerge |
| Windows suite, windowed launch, GPU frame time, hand play | not run |

### Earlier candidate, built in the Linux cloud session (2026-12-23, evening batch)

Game code `6a5e513`, built at `446b27c`; later commits change documents only. It adds the map two walls, the chain whip grapple fix, the menu description line and the five-move Style rule. Zip SHA-256 `697cbac0d4f27c36e90a7e9680e808c5ac3682f07889fe2b4e54e6a7970eb2b5`; the file stays in that container, so rebuild on Windows.

| Check | Result |
|---|---|
| `run_smokes.py --jobs 4` | 176/176 on Linux, 314 s |
| `validate_project.py`, `scan_provenance.py` | OK, exit 0: 167 assets, all recorded; both notice files match |
| Export | built, exe 288 MB; not launched (no Windows) |
| `run_soak.py --pack`, 150 s: Lab katana, Lab gauntlets, Endless bow | PASS, no errors during play; Lab flat near 440 MB, Endless reached wave 154 at 270 MB. RID leak lines only at quit (R-4-05) |
| Scored Lab bot | 120 runs, 0 script errors; numbers in the [P6 report](P6-gate-report.md) |
| Read-only `ash-review` of `6f10858..446b27c` | no BLOCKER, 4 notes: the grapple step is measured once (BL-grapple), the player can still steer slowly into the blind reach, the map two smoke's enemy check is weak (it reads masks only), and the Style smoke's changed script (measured, justified) |
| Windows suite, windowed launch, GPU frame time, hand play | not run |

### Earlier candidate, built in the Linux cloud session (2026-12-23, third batch)

Game code `6f10858`; later commits change tests and documents only. Zip SHA-256 `b8f23eef7c79aa49f09af933adbe26d2e694f63dfe11509bbc8bd4294eda56d5`; the file stays in that container, so rebuild on Windows.

| Check | Result |
|---|---|
| `run_smokes.py --jobs 4` | 173/173 on Linux, 293 s. The run before it was 170/173: two checks still expected eight menu buttons (now nine; the footer-fit condition is unchanged) and one failed on a stale class cache |
| `validate_project.py`, `scan_provenance.py` | OK, exit 0 |
| Export | built, exe 288 MB; not launched (no Windows) |
| `run_soak.py --pack`, 150 s: Lab katana, Lab gauntlets, Endless bow | PASS, 12 Lab clears, 36 restarts, no errors during play |
| Read-only `ash-review` at `ace644d` | no BLOCKER, 4 MINOR: two fixed in `1fd0de7` (read by the main session, not reviewed again). Open: saved 85% and 70% now draw more pixels than before (intended), and the bot's save guard checks the wrong folder on macOS |
| GPU frame time with Auto scale | not measured; this container has no GPU |

### Earlier candidate, built in the Linux cloud session (2026-12-23, second batch)

Built from the code of `20d48e2` (later commits change documents only). Zip SHA-256 `261ce6eb22be6a93e2020b99c1f8bcd293709b6bac8a0c484b009ff05382779f`; the file stays in that container, so rebuild on Windows.

| Check | Result |
|---|---|
| `run_smokes.py --jobs 4` | 172/172 on Linux, 312 s, including `loadout_smoke` (it was an odd pixel in the layout, not a font) |
| `validate_project.py` | OK |
| Export | built, exe 288 MB; the exe itself was not launched (no Windows) |
| `run_soak.py --pack`, 150 s: Lab katana, Lab gauntlets, Endless bow | PASS, no errors during play, Endless reached wave 66 at 276 MB. Lab ended near 445 MB, the level of the longer soak below, which stayed flat there |
| `scan_provenance.py` | exit 0; both notice files in the zip match the checkout |
| Read-only `ash-review` at `8f9d431` | no BLOCKER, 3 MINOR: two fixed in `6622d2e` (read by the main session, not reviewed again), one is a design note (the wheel ledge shortcut is closed) |

### Newer candidate, built in the Linux cloud session (2026-12-23 afternoon)

Built at `f7181df`. Zip SHA-256 `f786e43156e240ac7753a970ba9f560aed3b75ecf8274e5f7794793fcfcbdad8`; the file stays in that container, so rebuild on Windows.

| Check | Result |
|---|---|
| `run_smokes.py --jobs 4` | 169/170 on Linux. `loadout_smoke` fails on a 1 px height difference between two cards (Windows UI font missing); it fails the same way at `c370a9c`. Rerun on Windows. |
| `validate_project.py` | OK |
| Export with the official 4.8 templates (checksum verified) | built, exe 288 MB; the exe itself was not launched (no Windows) |
| `run_soak.py --pack`, 150 s, on the previous `ddd9dc9` build (only the Armory framing changed since): Lab katana, Lab gauntlets, Endless bow | no problems, Endless reached wave 69, memory flat |
| `scan_provenance.py` | exit 0: 167 assets, all recorded |
| Read-only `ash-review` up to `456fd4c` | no BLOCKER; MINOR rows added to the known issues |

## Exit-gate checklist (docs/ROADMAP.md)

| Gate item | State | Basis |
|---|---|---|
| Complete three-wave run lasts about 5 to 10 minutes | **NOT PROVEN** | The encounter was lengthened (40 kills). Only bot times exist: 144 to 309 s by weapon (smokes), 163 to 302 s in the soak. A bot cannot die and steps straight to targets. Owner times of 95 to 96 s belong to the old 12-kill encounter. |
| A fresh player completes the loop without developer help | NOT RUN | Needs a person who has not seen the game. |
| Results report highest style, max combo, True/Deflect/Chain Issen, damage taken, clear time | PASS (automated) | `encounter_smoke`, `run_end_smoke`, `run_records_smoke`. Not read by hand on this build. |
| Immediate restart works without stale state | PASS (automated); hand check not run | `arena_restart_soak_smoke`; soak below: 30 restarts and 4 main-menu round trips with no problem reported. |
| Windows package launches on the accepted clean environment | PARTIAL | Boots headless on the development machine only. |
| No unresolved BLOCKER or MAJOR | MET, pending the owner | [P7-known-issues.md](P7-known-issues.md): QA-01 is recorded from the owner's confirmation; QA-02 and all six MAJORs are fixed. Severities are proposals for the owner. |
| Final provenance scan passes | PASS (2026-12-23) | `python scripts/scan_provenance.py <zip>` exits 0 on the `f7181df` build: 167 assets, all recorded. Both notice files are in the zip and match the checkout. |
| Owner explicitly accepts or rejects AR-CLV1 | NOT YET | P7-F06. |

The entry criterion "P6 is `PASS`" is met by that decision: the [P4](P4-gate-report.md), [P5](P5-gate-report.md) and [P6](P6-gate-report.md) reports were passed by owner decision on 2026-12-23, without the hand play listed at the top of each.

## Soak (P7-F05)

`scripts/run_soak.py` with `tests/tools/soak/soak.gd`. Headless, the exported pack of the release zip run by the editor's debug engine (`--main-pack`), because the release exe ignores `--script`. Four processes in parallel, 500 s wall each, fixed 60 Hz steps, on a machine that was also running other Godot work. It says nothing about frame time, GPU memory or a windowed session.

**Rerun on the current candidate (`526329f` pack, 4 jobs, 480 s each): PASS, 0 errors during play.** Lab: 16 full clears, 48 restarts, 8 main-menu trips; memory shows the same single step after the first menu visit (282 to 445 MB), then stays flat. Endless reached wave 223 with real hits and wave 669 with forced kills, 276 to 278 MB throughout. The leaked-RID lines still appear only at quit (R-4-05). The table below is the earlier run on `fbd78cb`.

| Job | Play | Simulated | Memory (MB) | Nodes | Orphans | Objects | Resources | Errors during play |
|---|---|---|---|---|---|---|---|---|
| Lab A | 5 full clears, 15 restarts, 2 menu trips | 23.2 min | 277 to 449; 282, then 445 after the first menu trip, then flat | 1906 to 2165 | 75 to 84 | 7427 to 8344 | 1389 to 1738 | 0 |
| Lab B | same, other weapon order | 23.2 min | 277 to 449, same step | 1912 to 2167 | 73 to 83 | 7473 to 8400 | 1389 to 1738 | 0 |
| Endless, real hits | one session to wave 143, 653 kills | 20.7 min | 276 to 277 | 1870 to 1930 | 55 to 91 | 7318 to 7421 | 1364, flat | 0 |
| Endless, forced kills | one session to wave 428 | 25.2 min | 276 to 277 | 1828 to 1848 | 80 to 84 | 7257 to 7292 | 1364, flat | 0 |

- No growth across repeats. The one step in the Lab (about 163 MB and 250 resources) appears after the first visit to the main menu and does not grow on the second.
- The 55 to 91 orphans are the pooled effect nodes. At quit the engine reports leaked RIDs for them (R-4-05); those lines come after play ends and are the only errors.
- Release exe itself (`run_soak.py --exe`, 150 s): 23 boot-and-quit cycles, 0 bad exits, 0 error lines; one instance idle in the menu held 362.7 to 362.8 MB from 34 s to 150 s.

## Owner logs, 2026-12-23 afternoon

Both new logs are Campaign runs from the editor, so no Lab clear time, rank or restart evidence was added. Damage taken: 54 (grunts 40, bolt 14) and 214 (elites 162, grunt 20, forge hammer 18, bolt 14). The second run ended in a death to the 560 HP elite with 132 HP left on it.

## Owner logs, 2026-12-23 16:46 and 16:48 (practice Lab, Kane, chain whip and twin blades)

Both logs are `session_kind: combat_lab`: the menu's ENTER LAB, which has no waves, rewards or records. The scored run is Pause, then 3-Wave Challenge. A third log (16:45) is a 3 s tutorial start.

- **Frame rate:** median 34 and 36 FPS, GPU 25 to 26 ms, physics about 3 ms, at 1920x1080, 100% scale, Effects High. The logged 2880x1620 is not a pixel count: Godot reports window size times the UI stretch, and every older log fits that. A `play` run (Lab or Endless, the old log does not say) at 1600x900 the same morning took 8 ms. 1.44 times the pixels does not explain three times the GPU time, so the cause is open. The 2026-12-17/18 runs at "0.667" probably drew 1280x720.
- **Hitches:** none over 50 ms in either run, so BL-hitch has no new evidence.
- **Logger on Windows:** the new fields and the final rows are present after a normal exit. Editor Stop is not proven by these logs.
- **Run length, waves, rewards:** no data, because neither run was scored.

## Owner manual steps still needed (P7)

- [ ] Time three full Combat Lab runs on the packaged exe (clean user profile); record clear time, rank, FPS with Show FPS on.
- [ ] Give the exe to someone who has not played it; record whether they finish without help and where they stalled.
- [ ] Do 10 quick restarts (win, defeat, Retry, Main Menu); record any stale enemy, HUD value or input lock.
- [ ] Unzip on a second Windows machine with no Godot; record launch, keyboard controls, settings after restart.
- [ ] DEFERRED (at home): physical gamepad proof per P7-F04, with notes or video.
- [x] Rights record for both films: owner confirmation, 2026-12-23 (voice and music sources not itemised).
- [ ] Confirm or change each proposed severity, then accept or reject AR-CLV1.

## Per-feature evidence (2026-12-18, kept as history)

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

No human time has been measured on the longer encounter.

- `arena_restart_soak_smoke` (P7-F01, P7-F03): 18 restarts from mid-Slam, held keys, Issen slow-motion, a bolt in flight, defeat then Retry and victory then Replay. Each new run moves and attacks at normal time scale with clean stats. After warm-up, node, orphan and resource counts are identical and objects differ by under 10.
- Same file, 30 Endless waves in one session: the enemy pool stays at 7, nodes and objects stay flat between wave 16 and wave 30, orphan peaks do not rise.

Still not covered: restart through the Main Menu by hand on the packaged exe, frame time and GPU memory on real hardware.

## State bookkeeping

No state change: phase and feature states in `PROJECT_STATUS.json` are left as they were.
