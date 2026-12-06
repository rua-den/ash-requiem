# P2-F04 test report

- **Feature:** P2-F04
- **Report status:** PASS
- **Tested candidate/commit:** 82892a0dd69711dbd73deb8a0df00cb14a259602
- **Tester/agent:** Builder and independent reviewers
- **Engine/platform:** Godot 4.7.2 Windows Development export, Windows 11, Forward+, 1280×720, 60 Hz physics

The local frozen candidate `a00b8170b730433dbdfca8bcef261ded8dcfb37d` and the hosted candidate have tree `4204f346ed39ba1db3d71701951a897083918690` and an empty diff. The Windows package, launch logs, traces, frame selections, measured rates and SHA-256 hashes are in the [artifact manifest](verified-artifacts.json).

## 4. Commands

```text
python scripts/validate_project.py --all
Godot --headless --path . --editor --quit
Godot --headless --path . --script res://tests/test_runner.gd
Godot --headless --path . --export-debug "Windows Development" <exe>
<lab-console> --resolution 1280x720 --rendering-method forward_plus --disable-vsync --max-fps <cap> --audio-driver Dummy --print-fps -- --p2-f04-replay
```

Standalone default launch emitted `ASH_REQUIEM_BOOTSTRAP_READY`. The native lab copy used the same executable hash and an adjacent scene override. The executable alone ran at AboveNormal priority during cadence collection. The separate 60 FPS movie used Godot's Movie Maker.

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | --- | --- |
| P2-F04-T01 | B/C | Manual returns raw aim and no target | Neutral and direction fallback, manual no-target and sampled raw intent preserved | PASS | Probe and native Manual segment | [Artifacts](verified-artifacts.json) |
| P2-F04-T02 | B/C | Exact scoring thresholds, deterministic ties and bounded angle correction | Range, height, cone and near/over-epsilon tie tests passed. Reversing roster order preserved the chosen ID | PASS | Probe and score HUD | [Artifacts](verified-artifacts.json) |
| P2-F04-T03 | C/D | World LOS, viewport and registration prevent illegal selection | World blocker, viewport, dead/disabled, ambiguous ID and invalid anchor checked. Native LOS loss cleared hard lock | PASS | Probe and native blockage | [Artifacts](verified-artifacts.json) |
| P2-F04-T04 | C/D | Interrupted lead resets and sixth consecutive lead switches | Native 101 remained selected through tick 110, then 202 won tick 111. Duplicate tick did not advance probe state | PASS | 480 ticks per native route | [Artifacts](verified-artifacts.json) |
| P2-F04-T05 | C/D | Explicit acquire, cycle, lock loss and release | Real collector Q/E events acquired, cycled, reacquired on a fresh edge and explicitly released. LOS loss had its own reason and no stale relock | PASS | Probe and native route | [Artifacts](verified-artifacts.json) |
| P2-F04-T06 | D/F | Comparable determinism across real 30/60/120 render cadence | 480 consecutive physics samples per process. Decisions, bearings, scores and commands matched every tick. Maximum three rays | PASS | Three native processes | [Artifacts](verified-artifacts.json) |
| P2-F04-T07 | E/F | Three-dummy target readability and stable decisions in native replay | Independent video review checked actor IDs, held and switched targets, lock, LOS loss, recovery, release and motion against the tick trace | PASS | Native movie and time-indexed frames | [Playtest](playtest-report.md) |
| P2-F04-T08 | A/F | Governed scope, earlier regressions, clean export and launch | Local checks, conventions, five runner fixtures and four P1 regressions passed. Exact Windows Development bootstrap and lab launched | PASS | Clean detached frozen checkout | [Artifacts](verified-artifacts.json) |

## 10. Regression results

The runner passed five suites with zero failures, including 28 selector assertions, 25 camera assertions, 40 motor assertions, 74 input assertions and the three smoke assertions. Conventions and the P1 camera, targeting, hitfeel and Issen probes passed. No production dependencies on fixtures or spikes.

## 15. Verdict

- **Mandatory case count:** 8
- **Passed:** 8
- **Failed:** 0
- **Skipped/quarantined:** 0
- **Verdict:** PASS
