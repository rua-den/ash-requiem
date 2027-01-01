# Part I — Close Beta release-candidate report (2027-01-01–02)

**Verdict: SHIP for the locally tested technical source and successful Windows cross-exports.** Independent QA found no BLOCKER. Native Windows launch, real roster verification, rendered visual/performance tests, physical gamepad and human acceptance are NOT_RUN; this is a release candidate for owner play, not a completed human-play closed beta.

Candidate source: `dcaed712d20d1fc1148a3e3596a08b7ae7f73539` (tree `56ee832f70ca10340fe7333a4ad0d33226594a6d`, version 0.9.0). Baseline: `689eedc25f83b7989da38fb0b48e505397979653`. This report and handoff are documentation-only after that tested source; no product change after freeze.

## Build and suite facts

| Check | Result | Run by / platform |
| --- | --- | --- |
| `python scripts/validate_project.py` | OK | OC and Independent QA, Linux |
| Canonical `python scripts/run_smokes.py --jobs 2` | **307/307 PASS**, 1,931 s, exit 0, all final script_errors=0 | OC, Linux, exact candidate SHA; 306 playtest scripts + unit runner = 307 jobs |
| Independent `ash-review` source review | SHIP; no BLOCKER; exact full raw log and manifest independently verified | Independent QA, exact candidate |
| Windows dev ZIP export | PASS, exit 0; archive and fresh extract verified | Linux cross-export, official 4.8.stable templates |
| Windows beta ZIP export | PASS, exit 0; archive and fresh extract verified | Linux cross-export, official 4.8.stable templates |
| Actual packaged Windows EXE launch / roster | NOT_RUN | No Windows or Wine on cloud host |
| Native rendered window capture / UI appearance | NOT_RUN | No available working display server; dummy Xorg failed socket setup |
| Physical controller, GPU FPS/1% lows, human play | NOT_RUN | Owner pilot; separate perf witness requested |

Canonical proof: start 2027-01-01 16:29:52Z, end 17:02:10Z (2027-01-02 00:02:10 ICT). Exact unique-name equality between the full manifest, 307 live PASS rows and 307 final exit=0/script_errors=0 rows; test_runner included. Full log SHA-256 `2191fbd4b68031d1019c53c40eed0ea9d74f5fff04d0054fbfaebb7ecbec67fc`. Post-run validator OK.

The previous CI run 53156903149 was cancelled at the canonical runner near the 30-minute timeout, not proven assertion failure. Workflow now runs 2 concurrent Godot jobs, all canonical tests, 90-minute provisional timeout. Per-smoke limits unchanged. The previous local Windows full log was unavailable in this fresh checkout; the two historical 0.9.0 ZIPs from the known compile-broken build must not be used.

## Targeted evidence before integration

- Rematch: final lane `330ef33bc09b9594f91bbee7cbe65a93dea3b2f3`: 321/321 assertions, focused runner 1/1; parent `272e43c5` 4/4 (boss rematch, chapter Style, companion ally, Corruption). Actual normal Varkhan with Vesper won on 28 input-driven hits (785 sim ticks); actual retry death (705 ticks, 140.3 damage). Same SHA256 map of non-engine user files before, victory and death: `c89c79ba66b9f8b7c2ee787c828d29329253191784dbc5156e482816133fdf58`. Existing paid rank +20, Edge XP 1, Vesper XP 1, max Corruption and Bond fixtures remained unchanged. Actual Continue retained I `CPR`, II `M3_07C`, III `M5_WELL`, groups/run IDs and original durable store. Other boss terminal outcomes remain fixtures. No rematch runtime change.
- Style profile: 152/152 assertions on `272e43c5`. Fixture balance 137→157→177, Armory, Skill Tree, scored Lab zero-soul settlement, cache-cleared campaign reopen and replay same/lower rank paid 0; paid chapter ledger, upgrade, preset and mastery persisted. The cold check clears in-process caches and reloads save; not a second OS launch. Style encounter rewards use fixtures, not human or full-fight evidence.
- Input: `70836c9c` fixed confirmed legacy key loss (13 red assertions). 8/8 focused smokes, exact HEAD 2/2, 19/19 headless geometry/focus probes at 1024×576, 1920×1080, 1280×720. Explicit zoom/skill choices win unsaved defaults; fallback/unbind stays temporary, fixed pad axes unchanged. Visual rendering and physical pad are untested.
- Corruption telemetry: logger records applied spawn, death and Results victory level/reason. Does not read or modify persistence; Finale still clears on exit without Results. E lane deliberately had missing call-site red; merged first focused run showed correct parsed JSON rows but deep numeric type mismatch (float vs int). Test-only integral numeric normalization followed by 2/2 PASS, 0 SCRIPT ERROR. No rematch/Training/Lab/preview telemetry or new privacy fields.
- Candidate mini-boss native route evidence (headless simulated input): V Shore Caller pair, 29/29 checks, 640 ticks (~10.67 simulation seconds), HP 120→65, 5 hits, 3 attacks/new moves, 9 tested spots none safe, no save/payout/seal changes. Not a human difficulty measurement or rendered GPU performance sample.
- No stale uppercase TRUE_LAMP references. In-process Retry seed intentionally retained; cold app may roll again, no schema change. Remaining restart references are valid menu/function text. Frozen journey --plan succeeded without running a game; runtime journey not claimed.

## Artifact provenance

Both packages were produced by Godot 4.8.stable.official.6b1d9928d on Linux x86_64 using the official 4.8.stable Windows x86_64 release template (the downloaded template archive was verified against the published SHA-512 checksum). Dev export 17:02:59Z–17:03:38Z and beta export 17:03:45Z–17:04:17Z, both exit 0. No historical ZIPs existed in this fresh checkout.

| Package | Preset | ZIP bytes | ZIP SHA-256 | EXE bytes | EXE SHA-256 |
| --- | --- | ---: | --- | ---: | --- |
| `AshRequiem-0.9.0-win64.zip` | Windows Release | 262900521 | `13bac564ee0495e48da696aa965b1629cfdf74d849c0de881336296d1df1a914` | 348896944 | `a2a2c4ee4226f461310eeef8e054d13636da1e425aafe1dee7b0f0bfd4f96418` |
| `AshRequiem-0.9.0-beta-win64.zip` | Windows Beta | 262900447 | `6f461d55378c25ac40caa7b428e41ff4be40b4529efd52a72d2da7eefb8e302f` | 348896944 | `3ec662b904787be072122313fff16c4f382c2073ee04adb496ba717ed305f9bd` |

Both ZIP copies match the fresh export SHA-256, every entry passes CRC, both were extracted in newly created directories outside the checkout, extracted EXEs are PE/x86_64 and match their current export hashes. Each ZIP contains `AshRequiem/AshRequiem.exe`, `README-PLAY.txt`, `GODOT_ENGINE_NOTICES.txt` and `THIRD_PARTY_NOTICES.md`. README labels: Playtest 0.9.0 (dev) and Closed Beta 0.9.0 (beta). Source presets: dev `dev_roster`, beta `close_beta` without `dev_roster`; exact canonical `kagari_unlock_smoke` PASS. Do not infer native Windows boot or actual packaged roster from a successful cross-export.

## Open acceptance

- Owner authorized W0–W4, personally plays W5. Separate read-only FPS agent after candidate: equivalent route/settings, Auto vs 1080p 1.0, frame times/average FPS/1% low only on an actual rendered platform; emit NOT_RUN if no graphics. Headless tick rates are gameplay diagnostic, not GPU FPS.
- No changes to provisional combat tuning, rewards, save schema or feature scope. Tester channel, play feel, human time/comprehension and physical device/GPU checks remain open.
- GitHub push authorized after local qualification; this local receipt intentionally does not assert publication. If a connector mirrors the commit tree with new SHA, map verified identical tree and source/final docs commits, not claim a different remote SHA itself was executed. Existing owner Windows commit-msg-hook policy is not altered.
