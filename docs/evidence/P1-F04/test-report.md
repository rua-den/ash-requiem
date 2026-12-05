# P1-F04 Test Report

- **Feature:** P1-F04
- **Report status:** PASS
- **Tested candidate/commit:** `3b14a2e3216113d0081f9f4efa5b4949a867902f`
- **Date/time:** 2026-12-05 ICT
- **Tester/agent:** Codex delivery verification and independent NPC regression
- **Engine version:** `4.7.2.stable.official.ed1daf0bf`
- **OS/build:** Native Windows Godot and Ubuntu WSL governance
- **Scope audit:** [Implementation review](review-report.md)

## 4. Commands

Export the exact product tree `a12b9ef1985eba19a9c7d89acc3ec87610addfb5` to a disposable Windows project. Run `python3 -B scripts/run_checks.py --governance-only --base-ref 9e576e0aed1b0f05e0f213cd2255bf2d17f68b89` in the exact Ubuntu checkout. On native Windows run Godot `--headless --editor --quit`, `--headless --script res://spikes/issen/issen_probe.gd`, `--headless --script res://tests/test_runner.gd`, `--headless -- --smoke-test`, and the P0-F03 and P1-F03 probes. Run the disposable controller regression with `--headless --script res://qa_guard_tap.gd`.

For the render matrix run `--disable-vsync --max-fps <cap> --print-fps --script res://spikes/issen/issen_probe.gd -- --render-driver --render-cap=<cap>` in three separate processes. Use `--headless --fixed-fps 60 --script res://qa_npc_r2.gd` for the real-input NPC regression and `--write-movie playtest.avi --fixed-fps 60 --script res://qa_issen_replay_r2.gd` for the replay. The disposable harnesses live outside the product tree.

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | --- | --- |
| P1-F04-T01 | A/B | Clean engine import and authorized product diff | Locked engine imported. Four project-owned manifest entries and six product paths match scope. | PASS | One exact product tree | `import.log` |
| P1-F04-T02 | B/C | True Issen only at legal neutral pre-contact ticks | Offsets 1–4, 1–7 and 1–9 pass at 80, 120 and 160 ms. | PASS | 36 direct samples | `rule-probe.log` |
| P1-F04-T03 | B/C | Perfect Guard admission and release boundaries | Offsets 1 and 6 yield Perfect Guard. Offsets 0 and 7 yield ordinary guard. A physical L-down/L-up in the same tick yields received hit and the held control yields Perfect Guard. | PASS | Boundary grid and controller check | `guard-tap.log` |
| P1-F04-T04 | B/C | Only a distinct valid attack press spends a Deflect token | First/last evaluations succeed, late input expires, and duplicate and same-tick inputs grant no extra reward. | PASS | First, last, expired, held/released guard | `rule-probe.log` |
| P1-F04-T05 | C/D | Ordinary commitment rejection blocks future True on that overhead | The injected NPC run yielded zero True across all 36 steady cases and three 8/14/32 cases. Quiet 8/32 yielded True at each width. PG into Deflect still works after a rejected attack. | PASS | 54 total NPC trials | `npc-r2-rows-green.jsonl` |
| P1-F04-T06 | C/D | Local freeze advances input with one buffered follow-up | Three physics steps keep action tick fixed, then one follow-up resolves Deflect. | PASS | Freeze clock, held and extra edge controls | `rule-probe.log` |
| P1-F04-T07 | C/D | Invalidation and reset clear opportunities | Invalidation clears the active window and token. Reset clears freeze and edge state; the next overhead permits intentional True after the previous rejection. | PASS | Reset and invalidation controls | `rule-probe.log` |
| P1-F04-T08 | B/D | Compare identical offsets and negative mash inputs | Legal counts 4/7/9; dense mash yields received hit in all widths. | PASS | 36 offsets and three negative profiles | [Decision brief](decision-brief.md) |
| P1-F04-T09 | D/F | Identical authoritative traces at all caps | Measured 30, 60 and 120 FPS at 60 Hz physics, with identical True and Deflect trace payloads. | PASS | Three separate rendered processes | `render-30.log`, `render-60.log`, `render-120.log` |
| P1-F04-T10 | E | Readable rendered overhead and defensive outcomes | Independent review verified T10 on the 13-scenario capture, including the two new cadence outcomes. | PASS | 795-frame 60 FPS capture | [Playtest report](playtest-report.md) |
| P1-F04-T11 | D/F | Affected runtime regressions and no open BLOCKER/MAJOR | Ubuntu governance 114/114, native import, bootstrap, deterministic smoke, P0-F03 7/7 and P1-F03 8/8 passed. Independent review passed with zero open BLOCKER/MAJOR. | PASS | One exact candidate | [Independent review](review-report.md) |

## 7. Render-rate independence

The same physical attack input stamped action/input tick 32 for True. Perfect Guard hit contact at action/input tick 36, the Deflect press was captured at 37/37 and Deflect resolved at action tick 37 and input tick 41. The comparison of both authoritative event arrays matched all three measured cadences.

## 10. Regression and artifact evidence

The native Windows evidence root is `D:/temp/ash-p1-f04-final-native-r2`. The accepted readiness base is `9e576e0aed1b0f05e0f213cd2255bf2d17f68b89`. The product commit and recovery evidence are separate commits so the recorded SHA identifies the exact gameplay tested.

Ubuntu governance validation and 114 of 114 regressions passed. The native logs contained no unexpected Godot errors or warnings.

| Log | SHA-256 |
| --- | --- |
| `linux-governance.log` | `7c5cf8a6395311d150b19b1cb890098400c67862842599a181500f0974b389be` |
| `import.log` | `5231382e51ac9be50dc8bf18933c5d727bc983c8c4b90a6b64cb1b9af27825e6` |
| `rule-probe.log` | `9549137024f38e75981d38de96d3a4dee65b73939ad662a93e07e22638bb79f2` |
| `guard-tap.log` | `bd4d389e407b3dda6cf3c1afa4a8a87809d86e23a19a3cff409144c721a674c1` |
| `render-30.log` | `93e689d9424626bd75d8cc5bf480ccfaab8d77269e8c186463d01898ee48e79e` |
| `render-60.log` | `f3d3766f236ccf4abb96b3fae7e932281e07039bb0ed334b5b06176f0b1bfc51` |
| `render-120.log` | `0816c9edd7bb258ef8ec021321ed19333366d01c83f7309a184e18ef17234bec` |
| `deterministic.log` | `b8fbfc3718b565143c006218a819bc6249335a5094e15f605b1e72f045508ae3` |
| `bootstrap.log` | `b881a8bcaf92946c2c9630b13c412e79eeebe869c6b94078e10c2f0463615086` |
| `p0-f03.log` | `cc816328711932e9163f7e1c32d6d0dfc0bdd826f472f6a5822cad47fddaf5fb` |
| `p1-f03.log` | `b0257b005ae8d131e86fcd1ff55d47d7e9dc792a33ac26aefe11f58fdb8280ef` |

### NPC commitment regression

The disposable NPC run in `D:/temp/ash-p1-f04-npc-r2-green-3b` passed 54 of 54 trials. The 36 steady trials span 12 start phases in each of the three width settings. Their physical input stamps remain 12 ticks apart. In the last phase the third input stamp is 37 and the completed overhead's action clock stays at contact tick 36. The remaining 18 trials cover dense repeat, short-gap real-edge rejection, quiet deliberate True, reset/new overhead, Deflect and Perfect Guard into Deflect after an ordinary commitment rejection, each at all widths.

The old candidate reproduced 20 unintended True awards in the steady sweep and three additional awards on the short-gap control. The new candidate produces zero unintended True awards in both regressions. The old logs remain under `D:/temp/ash-p1-f04-npc-r2/artifacts/`.

| NPC artifact | SHA-256 |
| --- | --- |
| `artifacts/npc-r2-rows-green.jsonl` | `58f2adc52373fca4072f5b9e9591bcec1100f77b995a2a611c8b351319c74b8c` |
| `artifacts/npc-r2-green.log` | `81efd5326782e4fd31bbaf68bdbad9e04b57535940c9f170572c2d473ee849a` |
| `project/qa_npc_r2.gd` | `847f007b9fba2df4d6ac7568d0fa2a5f532a49193de469aee9dcd636c58ca679` |

## 15. Verdict

- **Mandatory case count:** 11
- **Passed:** 11
- **Failed:** 0
- **Skipped/quarantined:** 0
- **Verdict:** PASS
- **Next state recommendation:** PASS after required CI
