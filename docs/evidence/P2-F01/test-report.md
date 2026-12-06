# P2-F01 Test Report

- **Feature:** P2-F01
- **Report status:** PASS
- **Tested candidate/commit:** `21738502229feb1611081b32de75217f8cc0deb5`
- **Date/time:** 2026-12-06 ICT
- **Tester/agent:** Codex QA
- **Engine version:** `4.7.2.stable.official.ed1daf0bf`
- **Platform:** Windows native D3D12 and headless, Ubuntu WSL governance

## 1. Candidate and method

Tested tree `95b551b5cda2be8f4cf38ecf27e316932606c506`, READY parent `8f416e403090ec4a31b49144206276b5b98ac030` and accepted base `24809933817c76b328f48d04c0d23e4bc7c2fd57`. Candidate extracted with `git archive`. Raw logs and build hashes are under `D:/temp/ash-p2-f01-qa/2173850`. The Godot fixture dispatches real `Input.parse_input_event` and flushes events through the production callback. The QA probe independently drives that same callback with expected Godot button constants.

## 4. Commands

Use the locked native Godot editor and Windows templates. Export the candidate into an empty project folder. The following ran against the exact project, and WSL governance ran from a detached Git checkout of the same candidate.

`git archive --format=zip 21738502229feb1611081b32de75217f8cc0deb5` and extract to PROJECT

`PYTHONUTF8=1 python3 -B scripts/run_checks.py --governance-only --base-ref 24809933817c76b328f48d04c0d23e4bc7c2fd57`

~~~text
GODOT_BIN --path PROJECT --headless --editor --quit
GODOT_BIN --path PROJECT --headless -- --smoke-test
GODOT_BIN --path PROJECT --headless --script res://tests/test_runner.gd
GODOT_BIN --path PROJECT --rendering-driver d3d12 --audio-driver Dummy --resolution 640x360 --script res://tests/test_runner.gd
GODOT_BIN --path PROJECT --headless --script res://tests/p0_f03/validate_conventions.gd
GODOT_BIN --path PROJECT --headless --script res://spikes/camera/camera_probe.gd
GODOT_BIN --path PROJECT --headless --resolution 1280x720 --script res://spikes/targeting/targeting_probe.gd
GODOT_BIN --path PROJECT --headless --script res://spikes/hitfeel/hitfeel_probe.gd
GODOT_BIN --path PROJECT --headless --script res://spikes/issen/issen_probe.gd
GODOT_BIN --path PROJECT --headless --export-debug "Windows Development" OUT/ASH_REQUIEM.exe
OUT/ASH_REQUIEM.console.exe --rendering-driver d3d12 --audio-driver Dummy -- --smoke-test
~~~

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | --- | --- |
| P2-F01-T01 | B | Fourteen actions map both devices and report origin, edges and held state | All fourteen keyboard and fourteen standard gamepad press/release routes reached the collector with expected origin and held state | PASS | Two headless runs and one native replay | Canonical runner and independent full probe |
| P2-F01-T02 | B | Echo, duplicate and unmatched inputs do not add edges | Keyboard echo, button repeat and overlapping sources produced one logical press and one final release | PASS | Two headless runs and one native replay | Canonical runner and independent full probe |
| P2-F01-T03 | B | Raw intent switches on relevant events and respects radial boundaries | Keyboard cancellation, normalized diagonal, edge snapshot and pad deadzone/source transitions passed, including exact 0.20 with an active separate source | PASS | Two headless runs and one native replay | Canonical runner, independent full and exact deadzone probes, focused-headless.log and focused-native.log |
| P2-F01-T04 | B/D | Same-tick sequence, filtering and single consumption | Ordered interleaved edges retained the other action and rejected a second consume | PASS | Two headless runs and one native replay | Canonical runner and independent full probe |
| P2-F01-T05 | D | Inclusive window keeps early and late edges out of consumption | Early and late controls remained outside the requested interval, endpoints consumed in order | PASS | Two headless runs and one native replay | Canonical runner and independent full probe |
| P2-F01-T06 | D | Oldest edge evicts at capacity and age eight expires | 32 stored edges, precise overflow and age seven/eight boundaries passed | PASS | Two headless runs and one native replay | Canonical runner and independent full probe |
| P2-F01-T07 | B/D | Reset, focus and disconnect clear only the intended state | Actual focus notification, disconnect and recovery controls passed | PASS | Two headless runs and one native replay | Canonical runner and independent full probe |
| P2-F01-T08 | D | Both sources stay collectable while the action clock is paused | Fixed input ticks advanced, retained inputs consumed once and stale input expired with time scale unchanged | PASS | Two headless runs and one native replay | Canonical runner plus focused-headless.log and focused-native.log |
| P2-F01-T09 | B/D | Deterministic per-tick intent and event payloads | Both headless runs and the native Windows D3D12 replay produced identical normalized traces | PASS | Two headless runs and one native replay | Three exact candidate runner logs |
| P2-F01-T10 | A/F | Local governance, regression, scope and Windows export proof pass | 114 governance regressions, one deterministic smoke, seven conventions, camera 56, targeting 10, hit-feel 8, Issen 7 and standalone Windows export/launch passed. Hosted PR and main CI are release gates | PASS | One clean Windows export and full suite | Governance and runtime logs, review report |

## 6. Raw evidence and repaired failures

The canonical runner recorded 74 assertions and nine passing P2-F01 cases in each of three runs. The per-tick intent and normalized event payloads matched across all three. See `runner-headless-a.log`, `runner-headless-b.log` and `runner-native-d3d12.log`. The separate headless and native Godot QA probes both passed 40 controls with equal payloads. See `independent-full-headless.log` and `independent-full-native.log`.

Retained candidate `121fc7235cdb583c2b248b548c0b342d5d655993` exposed six incorrect standard-controller button bindings, irrelevant events replacing the selected direction and a diagonal release snapshot error. Candidate `03e996102268795d49363a20e10b3fee4ee82161` fixed those controls but exposed exact-threshold direction theft and sequence reuse after focus loss. The final exact probes `deadzone-exact.log` and `monotonic-exact.log` passed. The committed matrix now verifies repeat-button handling, pause consumption and per-tick replay. Separate headless and D3D12 logs focused-headless.log and focused-native.log matched on distinct 0.19, 0.20 and 0.21 direction samples and keyboard tick 6/gamepad tick 7 consume-once during an action pause.

Intentional runner failure exited 1 and emitted FAIL in `runner-intentional-failure.log`. Standalone export exited 0 with both bootstrap markers in `windows-launch-stdout.log`. The exact range and provenance check verified the original fourteen key entries and deadzones, fourteen new joypad entries, two project-owned manifest rows, and only the six authorized product paths. Physical gamepad proof remains mandatory at P2-F02 under ADR-0025.

## 15. Verdict

- **Verdict:** PASS

Exact PR and integrated main workflows remain release gates.
