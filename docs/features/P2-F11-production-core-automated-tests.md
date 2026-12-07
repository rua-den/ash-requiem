# P2-F11 — Production-core automated tests

- **Status:** PASS
- **Dependencies:** P2-F01 through P2-F10 PASS.
- **Base:** `a1917c82acf00dfe90bbf37701aa7208eceac979`
- **Gate:** [gate.json](../evidence/P2-F11/gate.json)

## Outcome and authority

The canonical headless runner checks the production combat core through reusable focused probes and one deterministic integrated smoke route. It reports failures as a nonzero process exit with a named failing case. A native Windows development replay independently verifies the fixed simulation result through the real Godot input callback. [Catalog](../FEATURE_CATALOG.md#p2-f11--production-core-automated-tests) · [Test Strategy](../TEST_STRATEGY.md) · [ADR-0018](../decisions/ADR-0018-p1-f03-hit-and-feedback.md)

## Scope contract

| Path | Deliverable |
| --- | --- |
| `tests/integration/p2_f11_core_probe.gd`, matching generated UID | Single integrated probe over the existing F10 lab and production participants |
| `tests/test_runner.gd` | Register P2-F11 in the existing canonical runner, preserve prior fixtures and failure propagation |
| `docs/asset_manifest.csv` | Append provenance for the project-owned new probe |
| `docs/features/P3-F01-light-ground-chain.md` | Conditional metadata-only BLOCKED handoff required when F11 ceases to be active. Phase closure remains separate. |
| This spec, `docs/PROJECT_STATUS.json`, `docs/evidence/P2-F11/{gate.json,readiness-review.md,test-report.md,playtest-report.md,review-report.md,verified-artifacts.json,handoff.md}` | Scope, coverage map and exact evidence |

One probe and no new runtime fixture or gameplay scene. No production, previous-probe, engine, export, workflow, governance script or protected-file changes in the candidate. A disposable QA copy may change the F09 lab opener's authored dummy damage from 10 to 9, only for the controlled regression, outside tracked Git state. Do not add a shipping fault switch. Existing F10 lab, F04 selector and earlier probes remain source owners. Production isolation and all P2 exit scenarios are mapped in the report. Phase-P2 closure and P3-F01 start remain separately gated.

## Integrated scenario and repeatability

Use the real inherited F10 scene and fixed 60 Hz Godot physics. In headless tests, inject real InputEventKey presses/releases via the Godot parser or the actual player's input collector, run the normal player physics step, and observe post-step state with a deterministic ordering. A clean initial settling interval is permitted if it is documented and used identically for each trial. Use W approach and J opener, an eligible input observation while hitstop is active, F1 diagnostic observation or equivalent explicit overlay capture, and an R reset or actual lab reset method against both participants. Exercise two attacks within a trial with a fresh instance for the second and verify one accepted hit per instance, each for 10, no duplicate in the active window, clean reset and stable final termination. A fresh trial cannot inherit queued input, registry or hold from a freed scene. Verify real target ID 101 and finite production score when observed. Compare relevant player/action/hit/clock/target telemetry and numeric positions within fixed documented epsilon; sample actual combat state and exclude only wall/render diagnostics. Repeat at least three fresh scene trials within the probe and compare ordered snapshots or scenario checkpoints. Return all case IDs and assertion counts.

Keep earlier groups and direct checks for collector, motor/collision, production camera, target scoring, resource validation, authored transitions, animation windows, hit registry, hitstop, and overlay. Re-run the canonical suite in at least three fresh headless processes. Compare normalized complete named-group summaries, including deterministic trace values with identical seed and excluding no failing or skipped group. Gate CI uses the existing Linux canonical workflow and native Windows job on the exact PR head and resulting main. No change to .github workflows.

## Required tests

| Case ID | Layer | Setup | Expected | Evidence |
| --- | --- | --- | --- | --- |
| P2-F11-T01 | B/C | Canonical runner with all inherited groups plus integrated F11 probe, verify coverage against P2 dependency specs | All prior focused groups pass with named real tests, assertions and no skips; F11 normal group is registered | `runner.log`, coverage map in test report |
| P2-F11-T02 | C/D | Fixed-step F10 lab headless route with repeated input attacks and reset | Move, select real target, hit one receiver once per instance, pause and resume, see actual diagnostic state, clear transient state and terminate cleanly | `runner.log` |
| P2-F11-T03 | D/F | Repeat scenario in fresh scenes and run canonical suite in at least three fresh headless processes | Stable gameplay checkpoints, assertion inventory and normalized summary across repeats | `runner-repeat-*.log`, `repeat-comparison.json` |
| P2-F11-T04 | D/F | Disposable exact-source copy with the sole authored 10 to 9 damage mutation and same canonical command | Named P2-F11-T02 damage oracle fails, runner exits 1, other groups run and summary is valid; pristine candidate passes | `controlled-regression.log`, `controlled-regression.json` |
| P2-F11-T05 | D/F | Exact Windows development native F10 lab replay, software keyboard at achieved 30/60/120 caps, 60 Hz physics | Same 480-tick combat and overlay state across caps and prior F10 behavior, one hit at 36 and correct local pause, matching achieved cadence criterion with five consecutive one-second bins and mean within 10% | `trace-{30,60,120}.jsonl`, `replay-comparison.json` |
| P2-F11-T06 | E/F | Independent review of native fixed 60 FPS Windows capture and synchronized trace | Clearly visible movement, swing, dummy damage and diagnostic overlay, with accurate readout and intact scene after overlay hides. Software input only | `playtest-report.md`, `core-replay.avi`, `core-replay.jsonl` |
| P2-F11-T07 | A/F | Full canonical wrapper, conventions, standalone Windows bootstrap and normal combat lab launch | Governance, prior regressions and native executable open; existing exact PR/main jobs pass as delivery gate | `run-checks.log`, `windows-export.log`, `windows-smoke.log` |

## Proof and DoD

Keep raw outputs, hashes and size, exact commands, candidate SHA and tree, Godot 4.7.2 toolchain, hardware/driver, seed and cadence data. Separate fixed video from real-time cap measurement. Independent Stage B audits full scope, the controlled mutation's failure reason and exact replay. An independent video reviewer inspects actual capture. The report maps every P2 gate scenario to verified evidence and names distinct phase-level requirements. Completion means local T01–T07, independently reviewed scope and DoD with zero open blocker/major, matching evidence and green exact PR/main CI. User asked for software input; report no human feel claim. Rollback removes only the runner entry, probe, manifest and feature records using governed delivery.
