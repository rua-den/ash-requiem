# P1-F02 Test Report

- **Feature:** P1-F02
- **Report status:** PASS
- **Tested candidate/commit:** `51c0b85661a9bcf432f22a3870e23d17520f5593`
- **Date/time:** 2026-12-06 ICT
- **Tester/agent:** Codex native QA and independent reviewer `/root/p1f02_product_review`
- **Engine version:** `4.7.2.stable.official.ed1daf0bf`
- **OS/build:** Native Windows 11 build 26300 and Ubuntu WSL governance
- **Related feature spec:** [P1-F02 spec](../../features/P1-F02-manual-direction-soft-and-hard-targeting-spike.md)

## 1. Acceptance and scope

Raw candidate-bound logs and media are in `D:/temp/ash-p1-f02-qa/51c0b85`. The product tree is `8f64d18ce109ae9a606ada133ad612578aeaaff3`, READY parent `39f9eb0378dd74dd0bcb9a07ec036c7197758fc9`, and accepted delivery base `6ff292a74583e489fbed151cf905fbc57c4ea98b`. The exact full product range passed governance and provenance checks. Five spike files and four manifest rows match the locked path contract. The test runner drives the normal Godot scene input flow. Independent video observations are recorded in the [playtest report](playtest-report.md).

## 4. Commands

Export or check out the exact candidate before running these commands. Use native Windows Godot, Vulkan Forward+ for rendered matrix/capture and D3D12 Forward+ for the export launch. Use `PYTHONUTF8=1` for governance and preserve exact tool exit and summary status.

```text
python3 -B scripts/run_checks.py --governance-only --base-ref 6ff292a74583e489fbed151cf905fbc57c4ea98b
GODOT_BIN --headless --path . --editor --import
GODOT_BIN --headless --path . --resolution 1280x720 --script res://spikes/targeting/targeting_probe.gd
GODOT_BIN --headless --path . -- --smoke-test
GODOT_BIN --headless --path . --script res://tests/test_runner.gd
GODOT_BIN --headless --path . --script res://tests/p0_f03/validate_conventions.gd
GODOT_BIN --headless --path . --script res://spikes/camera/camera_probe.gd
GODOT_BIN --headless --path . --script res://spikes/hitfeel/hitfeel_probe.gd
GODOT_BIN --headless --path . --script res://spikes/issen/issen_probe.gd
GODOT_BIN --path . --disable-vsync --max-fps CAP --audio-driver Dummy --resolution 1280x720 --print-fps --script res://spikes/targeting/targeting_probe.gd -- --render-driver --render-cap=CAP
GODOT_BIN --path . --disable-vsync --max-fps 0 --audio-driver Dummy --resolution 1280x720 --write-movie OUT/playtest.avi --fixed-fps 60 --script res://spikes/targeting/targeting_probe.gd -- --playtest
GODOT_BIN --headless --path . --export-debug "Windows Development" OUT/export/ASH_REQUIEM.exe
ASH_REQUIEM.console.exe --rendering-driver d3d12 --audio-driver Dummy -- --smoke-test
```

Run the actual render process separately at CAP 30, 60 and 120. The MovieMaker recording is a separate 60 FPS playtest and is used for T09.

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | --- | --- |
| P1-F02-T01 | A/B | Clean native import with only scoped project-owned inventory | Locked editor import and range validation pass. Four rows AR-PO-0036 through AR-PO-0039 correspond to the scene and three scripts | PASS | Exact product checkout | `import.log` |
| P1-F02-T02 | B/C | Manual resolves camera-relative raw aim even when targets are present | Normal input paths preserve cardinal and diagonal aim, keep last nonzero direction on release/opposed inputs, ignore sub-dead-zone and right-stick changes, and select no ID | PASS | Keyboard and scripted joypad native edges, 12 matched manual direction samples | `probe.log` |
| P1-F02-T03 | B/D | Legal score, deterministic ties and bounded correction | Exact 50° cone and inclusive range/height pass with outside controls rejected. Reversed near-epsilon order agrees, 25° at 4 m scores 0.5 and corrects exactly 15°, 90° leaves aim unchanged | PASS | Boundary and reverse-order assertions | `probe.log` |
| P1-F02-T04 | B/D | The current target survives a five-tick lead and switches after a six-tick new lead | The live three-dummy fixture retains A on tick five. A one-tick interruption clears the streak, then B wins six consecutive ticks later. Four rendered repetitions reproduce the same deltas | PASS | Four matched device/order runs at 60 Hz physics | `playtest.log` |
| P1-F02-T05 | C/D | LOS and viewport eligibility filter invalid targets | World ray rejects B behind the visible wall and admits it when opened. Soft replaces illegal A with legal B and records the loss. Off-screen B clears hard lock while remaining within range | PASS | Four repeating device/order diagnostic passes and fallback assertions | `playtest.log` |
| P1-F02-T06 | B/C | Explicit hard lock holds against aim, cycles legal IDs, and releases only as designed | Opposed 180° raw aim retains eligible A. Fresh acquire/cycle/release and stable wrap pass, echo/repeat remains inert, off-screen and disabled loss require a fresh acquire | PASS | Rule, keyboard and scripted joypad cases | `probe.log` |
| P1-F02-T07 | C/D | Mode, fixture, focus and reset discard stale input and IDs | Disabled C reports DISABLED and clears lock. Pending F6/mode/reset input is dropped on focus loss. A held sample cannot rearm until release, and fresh input works after reset | PASS | Native reset/focus and F5/F6 cases | `probe.log` |
| P1-F02-T08 | D/F | Matching tick-relative traces at real 30/60/120 render cadence and no more than three rays per tick | All three processes achieve three stable startup windows. Measured 30.002 / 60.004 / 120.025 FPS within ±10%. The same 100 samples match byte-for-byte after tick normalization. Maximum ray count is three | PASS | Three distinct rendered processes, about 25 s per measured matrix | `render-matrix.json` |
| P1-F02-T09 | E | Named intents, markers, switch and loss remain readable in the recorded scene | Independent playback and synchronized logs pass all four visual criteria. 72 steady rows, 36 named intent rows, four +5/+1/+6 persistence runs and eight one-second holds | PASS | 9945 frames at 60 FPS, both devices and both orders | `playtest.avi` |
| P1-F02-T10 | D/F | Local regressions, scope and build pass before required remote checks | 114/114 governance, startup and deterministic smoke, P0-F03 7/7, P1-F01 56/56, P1-F03 8/8 and P1-F04 7/7. Windows development export launches with startup and frame-ready markers. Independent scope audit passes. Required PR/main CI is the release check | PASS | Exact candidate, full local checks plus independent review | `governance-wsl.log` |

## 7. Timing, integrity and follow-up

- Render trace SHA-256 `a777ea31ba19e08b3f6d5aeecbb979e3419e2e269309c91a7419de852f7fece8`
- Playtest AVI SHA-256 `df1d5a697ca6885ec5cac52411c95cf6ac094dac015f4a869de6be846695f80f`
- Playtest log SHA-256 `edb0d64dd7d87a5e27f87017af5d04464bac25eb75533cfb32ca0fcdd0beda18`
- Local native execution completed with zero script errors or unexpected focus interruptions. The deliberately induced focus-loss case is present in the log.
- Earlier trial failures remain in the [trial receipt](trial-verification.md). The delivery replay used the reviewed fixes and the steady post-startup cadence observer.

## 15. Verdict

- **Verdict:** PASS
