# P2-F10 — Combat debug overlay and telemetry

- **Status:** READY
- **Dependencies:** P2-F01 through P2-F09 PASS.
- **Base:** `0757847844e302ae8a8b0bfd440015e5691c066b`
- **Gate:** [gate.json](../evidence/P2-F10/gate.json)

## Outcome and authority

On the Windows development combat lab, F1 opens a read-only overlay and F1 hides it. A reviewer can match an observed input, action window, target score and hit to the same fixed simulation tick without temporary prints. The same scenario remains playable with the overlay off. A Windows release build denies debug controls, display and telemetry. [Catalog](../FEATURE_CATALOG.md#p2-f10--combat-debug-overlay-and-telemetry) · [Architecture](../ARCHITECTURE.md) · [ADR-0018](../decisions/ADR-0018-p1-f03-hit-and-feedback.md)

## Scope contract

| Path | Deliverable |
| --- | --- |
| `game/debug/combat_debug_overlay.gd` | Opt-in F1 overlay and bounded data/label formatting with release-build guard |
| `tests/scenarios/p2_f10_combat_debug_lab.{gd,tscn}` | Inherited F09 scene, one real selector observation for the existing dummy, injected replay and release negative witness |
| `tests/integration/p2_f10_combat_debug_probe.gd`, `tests/test_runner.gd` | Canonical source matching, toggle, isolation and missing-data assertions |
| New matching Godot script sidecars | Conditional on generation |
| `docs/asset_manifest.csv` | Append original project-owned source and lab provenance |
| This spec, `docs/PROJECT_STATUS.json`, `docs/evidence/P2-F10/{gate.json,readiness-review.md,test-report.md,playtest-report.md,review-report.md,verified-artifacts.json,handoff.md}` | Exact gate and deliverables |
| `docs/features/P2-F11-production-core-automated-tests.md` | Conditional next-feature BLOCKED stub at closure |

Budget one reusable component, one inherited lab, one integration probe, one new selector instance using the existing dummy as its only candidate. Combat never reads overlay state. No changes to earlier scenes, existing gameplay scripts, input mappings, bootstrap, project/export config, CI, accepted ADRs or protected files. No enemy attacks, precision rule implementation, packet/service telemetry, score tuning, debug framework, third-party content, or F11 implementation. Rollback reverts F10 files and leaves the verified F09 lab available. Keep exact archives on rollback.

## State and data contract

- The overlay reads current player/motor state, input tick and bounded queued input, action ID, phase, elapsed or normalized time, queued action, authored active/hit and cancel windows, attack instance, stable receiver IDs and registry count, last query/sample/result counters, receiver health/hits and participant hitstop. Derive windows from current CombatAction and action clock and reuse ActionWindows for hit openness. No action yields explicit empty windows. Respect half-open authored boundaries and preserve the source snapshot. The observed debug selector uses F04 AshTargetSelector with one AshTargetCandidate at dummy 101, configured with the existing camera and player aim. Present its actual selected ID, candidate score, mode or no selection and query count. Never feed selector output into player combat in this feature.
- Incoming precision is a read-only optional diagnostic input. The lab shows an explicitly labeled synthetic incoming window (ticks 60 through 64 inclusive, closes at 65) and its source. An absent source is named unavailable. The fixture exercises display and boundaries without creating enemy attacks, Issen eligibility or simulation side effects. Show the supplied canonical test seed 20261202 and measured render/physics/query counters. Distinguish measured FPS from configured physics rate. No invented scores, frame values or player state.
- Overlay starts hidden. In a debug build F1 physical key press toggles once per non-echo press, with no remapped gameplay input or writes to motor/action/collector. F09 debug readout and diagnostic markers may be hidden by default on this lab and exposed with F1 where needed. The overlay can sample once per physics tick while visible or debug capture is explicitly requested. While hidden and not capturing the reusable component performs no telemetry formatting or polling. Cap debug row/window/ID display to bounded authored sources and a practical 1280×720 readout, with an explicit overflow indicator for truncation. Capture a detached snapshot once, with read-only records where practical, then format labels and debug trace from that same value. No production telemetry retention. Explicit debug replay JSONL is fixed 480 frames of simulation rows plus render cadence observations written by the existing lab pattern. Record actual label text in the debug witness or a label parity sample, not a separate hardcoded demonstration.
- F10 scene inherits F09 normal gameplay. Release build detection uses runtime build identity, not arguments. The F10 overlay and inherited lab debug label/diagnostic markers remain disabled in both normal and replay-attempt release launches. F1 and lab debug reset do nothing, debug options cannot write gameplay telemetry, and normal WASD/J input still works. Exercise the existing Windows preset with both `--export-debug` and `--export-release`. A test-only `--p2-f10-release-proof` on that inherited lab may inject W/J and F1, attempt the existing debug flags, and emit one terminal proof result with build identity, attempts/results and damage. A sanitized, explicitly tagged single-result JSON file is allowed where the release template has no console. It grants no overlay access, records no replay JSONL, and exits after a bounded simulation. The exact executable without that switch opens normally.

## Required tests

| Case ID | Layer | Setup | Expected | Evidence |
| --- | --- | --- | --- | --- |
| P2-F10-T01 | B/C | Compare overlay sampled dictionary and actual label against alternative real player, action, selector and hit snapshots in inherited lab | Player/collector, selected ID/score, action queue and authored half-open windows, registry, hold state and hit readouts match their owners in multiple distinct states | `runner.log` |
| P2-F10-T02 | C/D | Software F1 and repeated/echo, show/hide, ordinary W/J, reset and capture-off path | Starts hidden, flips on eligible press only, readout resets normally, combat state invariant on/off, inactive display performs no gathering | `runner.log` |
| P2-F10-T03 | B/C | Missing and fixture-provided precision sources, before/at/after fixture window, seed and counters, bounded displayed rows | Explicit unavailable or labeled fixture bounds, stable seed and actual counters, no stale or fabricated values | `runner.log` |
| P2-F10-T04 | D/F | Exact native Windows release with debug flag attempts, F1 injection, gameplay W/J and standalone open | Real release identity, debug display/markers/reset disabled, no telemetry file emitted, normal hit still deals 10 and both native launches succeed | `windows-release-export.log`, `windows-release-proof.log`, `windows-release-smoke.log` |
| P2-F10-T05 | D/F | Debug export native software input replay at achieved 30/60/120 caps and overlay off comparison | Same 480-tick combat results across caps and off. All exact enabled traces match fixed telemetry excluding FPS/time. Overlay timing and displayed values agree with source and target selection | `trace-{30,60,120,off}.jsonl`, `replay-comparison.json` |
| P2-F10-T06 | E/F | Independently watch exact native 1280×720 fixed 60 FPS debug movie at toggle, approach, hit, hitstop and precision fixture | Visible, legible label and comparison to actual telemetry; overlay off/on state and same successful hit. Label software input | `playtest-report.md`, `debug-replay.avi`, `debug-replay.jsonl` |
| P2-F10-T07 | A/F | Strict local wrapper, prior canonical groups, conventions and exact native development bootstrap/lab launch | Full regressions and exports remain green; normal lab opens, ESC/quit or bounded verification behaves normally | `run-checks.log`, `windows-export.log`, `windows-smoke.log` |

## Native proof and DoD

Reuse F09 W on ticks 5–19, J on tick 30, input during hold, and one legal hit of 10 at tick 36. Put one F1 press before approach and one around tick 75 to show both visible and hidden in a single movie. Overlay-off comparison uses the same native development executable and input schedule with F1 suppressed, and should preserve the identical combat trace. Fixture fields, active windows, resolved target/score, hit registry and actual readout witnesses must be inspectable near action start, hit, pause and completion. Use at least five consecutive measured one-second bins within 10% at each cap after stabilization and matching 480-tick digests; retain the separate fixed-rate movie. Archive exact SHA/tree, commands, toolchain/hardware, raw logs, both executable fingerprints and witness hashes. Completion requires T01–T07, exact independent Stage B and native visual review, scope and provenance PASS, zero open blocker/major, matching SHA evidence and both exact PR/main workflows. This protocol verifies software keyboard input and visual legibility. Human control feel stays separate.
