# P2-F03 test report

- **Feature:** P2-F03
- **Report status:** PASS
- **Tested candidate/commit:** 63d3c60741526df5d3658731d27ef926ff1d99fb
- **Date/time:** 2026-12-06 ICT
- **Tester/agent:** Builder and independent camera reviewers
- **Engine version:** Godot 4.7.2.stable.official.ed1daf0bf
- **OS/build:** Windows 11, Windows Development export, Forward+, Vulkan, 1280×720
- **Hardware/input:** NVIDIA RTX A1000 Laptop GPU, deterministic 60 Hz route, seed 20261206
- **Related feature spec:** [Camera feature](../../features/P2-F03-production-combat-camera.md)
- **Scope-audit evidence:** [Independent review](review-report.md)

## 1. Acceptance and DoD coverage

T01–T05 cover rig invariants and supported obstruction behavior. T06–T08 cover the six layouts, render cadence and the approved visual exit proof. T09 covers export, bootstrap, architecture, provenance and regressions.

## 3. Environment and configuration

The local tested commit `13b59c4080f1ae703d3a0f08fa04d079112e7bb0` and the hosted identity have the exact same tree `f90d71af38f91e7fc9c7cd6d508a50f9c206cfe7` and an empty full-tree diff. The executable SHA-256 is `1ECFC1F747DB21A87D66DFAD5D4479683A71C696E25BE1D30896D2701C799BA6`. The standalone lab uses a byte-identical export with the adjacent scene override.

## 4. Commands

```text
python scripts/validate_project.py --all
Godot --headless --path . --editor --quit
Godot --headless --path . --script res://tests/test_runner.gd
Godot --headless --path . --export-debug "Windows Development" <bootstrap-exe>
<lab-console> --resolution 1280x720 --rendering-method forward_plus --disable-vsync --max-fps <30|60|120> --audio-driver Dummy --print-fps -- --p2-f03-replay
```

The [artifact manifest](verified-artifacts.json) identifies exact invocation records, raw logs and hashes.

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | --- | --- |
| P2-F03-T01 | B/C | Accepted orthographic pose and motor basis | Finite 14 m orthographic reset, yaw 45°, pitch 52°, nominal boom 26.1 m and aligned planar basis | PASS | Camera probe | [Evidence](verified-artifacts.json) |
| P2-F03-T02 | B/C | 60/40 blend and valid subject fallback | Grounded and elevated focus, 1.2–2.6 m height band and player-only fallback verified | PASS | Camera probe | [Evidence](verified-artifacts.json) |
| P2-F03-T03 | C/D | Fixed yaw and bounded ordinary motion | Actual basis stable, repeatable trace, last verified display and bounded clear-ray re-entry | PASS | Probe and native routes | [Evidence](verified-artifacts.json) |
| P2-F03-T04 | C/D | World-only first hit, safe inward and bounded outward solve | Non-world collider ignored, world-only supported ray shortened with 0.35 m minimum clearance, outward restore bounded | PASS | Probe and 240 native hit ticks | [Evidence](verified-artifacts.json) |
| P2-F03-T05 | C/D | Exact supported boundary behavior | 5.34 m and 5.3498 m rejected, 5.35 m and 5.36 m accepted at the documented float tolerance. Unsupported pose preserves the prior display | PASS | Camera probe | [Evidence](verified-artifacts.json) |
| P2-F03-T06 | C/D | Six layouts and player-only crossing stay readable | Zero unsafe or unsupported samples after explicit static setup and across both Motion routes. Five boundary harness routes stayed on the floor | PASS | 1,800 physics ticks per route set | [Evidence](verified-artifacts.json) |
| P2-F03-T07 | D/F | Achieved 30, 60 and 120 FPS with stable simulation | Mean 30.000, 60.002 and 120.006 FPS, 1,800 matched ticks per cap with zero decoded divergence | PASS | Three native processes | [Evidence](verified-artifacts.json) |
| P2-F03-T08 | E/F | Exact candidate visual playback and telemetry under ADR-0028 | Independent viewer inspected all six layouts, crossing, height, obstruction/recovery and player-only view | PASS | 30-second movie and ten samples | [Playtest](playtest-report.md) |
| P2-F03-T09 | A/F | Canonical checks, regressions, export and scope/provenance | Governance, import, runner, conventions, P1 probes and standalone Windows bootstrap passed, with scope and provenance independently verified | PASS | Exact frozen checkout | [Evidence](verified-artifacts.json) |

## 9. Failures and fixes during this cycle

Independent review identified duplicate camera stepping and shortened-boom restoration defects. Both were fixed before the final freeze and directly rerun. Owner telemetry on the earlier build exposed floor escape and too-close obstruction. The candidate adds low rails and raises the lab blocker. Five motor routes and the native replay verified the corrections. Two under-cap T07 attempts remain archived. The successful rerun raised only the game process priority to AboveNormal and left the renderer and inputs in place.

## 10. Regression results

The runner passed all four suites with 25 camera, 40 motor, 74 input and three smoke assertions. P0 conventions and P1 camera, targeting, hitfeel and Issen probes passed seven, 56, ten, eight and seven cases. The standalone executable emitted `ASH_REQUIEM_BOOTSTRAP_READY`.

## 13. Known limitations

The proof route substitutes agent visual inspection for a further owner playtest under ADR-0028. Machine captures establish the rendered route and trace behavior. The native priority replay separately establishes achieved cadence.

## 15. Verdict

- **Mandatory case count:** 9
- **Passed:** 9
- **Failed:** 0
- **Skipped/quarantined:** 0
- **Verdict:** PASS
- **Next state recommendation:** REVIEW
