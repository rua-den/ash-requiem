# P2-F10 exact candidate test report

- **Feature:** P2-F10
- **Tested candidate/commit:** `77de5b88791a7e44eac49981d6d5e9801c68adc6`
- **Report status:** PASS
- **Base:** `0757847844e302ae8a8b0bfd440015e5691c066b`
- **Tree:** `e1cf3ada27d92090ed192e3b2ba7757abd2b1dd8`

Windows Godot 4.7.2 development and release exports, D3D12 Forward+, NVIDIA RTX A1000 Laptop GPU, 1280×720 and 60 Hz physics. Achieved 28.903 / 60.001 / 120.037 FPS. Each cap had 6 / 6 / 6 consecutive steady seconds. The comparison removes render-clock values and retains the actual fixed-tick overlay data and gameplay state. Every accepted cap witness used D3D12 Forward+ on the same binary and settings. The 60 FPS witness passed after the wrapper exited. Earlier D3D12 and Vulkan sweeps had intermittent stalls, and the F09 control also reproduced them. The cause remains unverified; rejected attempts are archived. [Exact artifacts and both executable hashes](verified-artifacts.json)

```text
python scripts/run_checks.py --all --require-godot --base-ref 0757847844e302ae8a8b0bfd440015e5691c066b
Godot --headless --path <exact archive> --editor --quit
Godot --headless --path <exact archive> --script res://tests/test_runner.gd
Godot --headless --path <exact archive> --script res://tests/p0_f03/validate_conventions.gd
Godot --headless --path <exact archive> --export-debug "Windows Development" <debug-exe>
Godot --headless --path <exact archive> --export-release "Windows Development" <release-exe>
<bootstrap-console> --rendering-driver d3d12 --audio-driver Dummy -- --smoke-test
<debug-lab> --resolution 1280x720 --rendering-method forward_plus --rendering-driver d3d12 --disable-vsync --audio-driver Dummy --max-fps <30|60|120> -- --p2-f10-replay --p2-f10-log-name=<tag>
<debug-lab> <same native setup> --max-fps 60 -- --p2-f10-replay --p2-f10-overlay-off --p2-f10-log-name=<tag>
<debug-lab> <same native setup> --fixed-fps 60 --write-movie <debug-replay.avi> -- --p2-f10-replay --p2-f10-log-name=<tag>
<debug-lab> <same native setup> --max-fps 60 --quit-after 540
<release-lab> <same native setup> --max-fps 60 --quit-after 360 -- --p2-f10-replay --p2-f09-replay --p2-f06-replay --p2-f10-log-name=<tag>
<release-lab> <same native setup> --max-fps 60 -- --p2-f10-release-proof --p2-f10-replay --p2-f09-replay --p2-f06-replay --p2-f10-log-name=<tag>
```

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | --- | --- |
| P2-F10-T01 | B/C | Authoritative source and label parity | Real player, receiver and selector match the same detached surface. Authored hit/cancel boundary checks passed. | PASS | 6 assertions | `runner.log` |
| P2-F10-T02 | C/D | F1 toggle, echo and gameplay isolation | Actual lab starts hidden, F1 toggles, echo is ignored and hidden mode does not sample. Software W/J still hits. | PASS | 7 assertions | `runner.log` |
| P2-F10-T03 | B/C | Optional precision and bounded counters | Absent source reports unavailable, labeled fixture has half-open bounds, seed/counters and overflow are retained. | PASS | 3 assertions | `runner.log` |
| P2-F10-T04 | D/F | Native Windows release with debug attempts | Genuine release received F1/R and ignored legacy replay switches. Display, markers and writer stayed disabled, with zero debug samples. W/J still hit once. | PASS | Exact release launch and bounded proof | `windows-release-proof.json` |
| P2-F10-T05 | D/F | Achieved native caps and overlay-off parity | All three 480-tick telemetry and combat hashes matched. Overlay visibility did not affect combat or captured source data. | PASS | 480 ticks per cap plus overlay-off | `replay-comparison.json` |
| P2-F10-T06 | E/F | Independent development video | Actual overlay visibility and readouts were matched to movement, hit, pause and precision fixture telemetry. | PASS | 480 frames at fixed 60 FPS | `playtest-report.md` |
| P2-F10-T07 | A/F | Full regressions and native development build | 114 Python tests, 11 Godot groups, seven conventions, exact export, standalone bootstrap and bounded normal lab launch passed. | PASS | Exact archive and native launch | `run-checks.log` |

## 15. Verdict

- **Mandatory case count:** 7
- **Passed:** 7
- **Failed:** 0
- **Skipped/quarantined:** 0
- **Verdict:** PASS
