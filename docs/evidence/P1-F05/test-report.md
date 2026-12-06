# P1-F05 Test Report

- **Feature:** P1-F05
- **Report status:** PASS
- **Tested candidate/commit:** `e02fb59815809d27b564b4d87e2ed824094d48e8`
- **Date/time:** 2026-12-06 ICT
- **Tester/agent:** Codex native QA
- **Engine version:** `4.7.2.stable.official.ed1daf0bf`
- **Platform:** Native Windows Godot and Ubuntu WSL governance

## 1. Candidate and test setup

The [synthesis](production-boundary.md) is the sole product delta from the READY parent `035285efc3f4fa1f9b5e28bd7239b7d66dffa1d2`. Product tree `d0461a73c4d02eaaef07faeac28843f807e91d70` was exported into a clean directory before import. The accepted base is `66191c0798d850cf1cd55c2ec5f9fe7a161e5010`. Raw logs are in `D:/temp/ash-p1-f05-qa/e02fb59`. The four historical native playtests remain at their original witnesses.

## 4. Commands and artifacts

```text
git archive --format=zip e02fb59815809d27b564b4d87e2ed824094d48e8
GODOT_BIN --headless --path . --editor --import
GODOT_BIN --headless --path . -- --smoke-test
GODOT_BIN --headless --path . --script res://tests/test_runner.gd
GODOT_BIN --headless --path . --script res://tests/p0_f03/validate_conventions.gd
GODOT_BIN --headless --path . --script res://spikes/camera/camera_probe.gd
GODOT_BIN --headless --path . --resolution 1280x720 --script res://spikes/targeting/targeting_probe.gd
GODOT_BIN --headless --path . --script res://spikes/hitfeel/hitfeel_probe.gd
GODOT_BIN --headless --path . --script res://spikes/issen/issen_probe.gd
PYTHONUTF8=1 python3 -B scripts/run_checks.py --governance-only --base-ref 66191c0798d850cf1cd55c2ec5f9fe7a161e5010
git diff --check 66191c0798d850cf1cd55c2ec5f9fe7a161e5010 e02fb59815809d27b564b4d87e2ed824094d48e8
```

The scope check used Git tree listings, tracked text reads, ancestry checks, unchanged ADR blob IDs and an exact full-range path diff. Two local diagnostic attempts surfaced a missing Git path separator and an inventory parser assumption. The corrected comparison passed against the same candidate. See `scope-inputs-verified.log`.

## 5. Mandatory case results

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
| --- | --- | --- | --- | --- | --- | --- |
| P1-F05-T01 | A | Four exact PASS witnesses, accepted ADRs and verified ancestry | Status, gates, ancestors, design ADR blobs and baseline CI reconcile | PASS | Four witnesses and four design ADRs | `scope-inputs-verified.log`, [readiness](readiness-review.md), [synthesis](production-boundary.md#1-decisions-and-witnesses) |
| P1-F05-T02 | A/D | Consistent camera, selector, hit/clock and Issen authority and ownership | Independent cross-review reconciled the four decisions and their carry-forward scope | PASS | All four decision sets | [Review](review-report.md) |
| P1-F05-T03 | A | Each tracked spike path classified and isolated | 18 of 18 paths match the inventory. Zero production/bootstrap spike references or provenance changes | PASS | Four directories and runtime roots/config | `scope-inputs-verified.log`, [inventory](production-boundary.md#3-disposable-inventory) |
| P1-F05-T04 | D/F | Historical proofs preserved and all locked native regression probes pass | Import/bootstrap passed. Deterministic runner 1, conventions 7, camera 56, targeting 10, hit-feel 8 and Issen 7 pass. Headless hit-feel repeats 100 unique attacks and single receiver hits. Historical injected Issen evidence retains 36 steady 5 Hz cases with zero unintended True | PASS | One clean native pass per suite and exact historical witnesses | `import.log`, `bootstrap.log`, `deterministic.log`, `conventions.log`, `camera.log`, `targeting.log`, `hitfeel.log`, `issen.log`, [hit playtest](../P1-F03/playtest-report.md), [Issen playtest](../P1-F04/playtest-report.md) |
| P1-F05-T05 | A | Every P2 risk has an owner and phase evidence can close with five witnesses | P2-F01–F11 and later risks mapped. All five witnesses are reachable. P2-F01 handoff is BLOCKED for readiness | PASS | Eleven P2 features and five phase witnesses | [Phase gate](../P1/phase-gate-report.md), [P2 proof matrix](production-boundary.md#4-production-ownership-and-proof) |
| P1-F05-T06 | A/F | Exact product checks and review pass, then exact remote CI gates delivery | Candidate governance and 114 regressions pass. Completion range and independent review are required before PR. Required PR and integrated main CI are release gates recorded in the delivery receipt | PASS | 114 governance tests and an exact candidate review | `governance-wsl.log`, [review](review-report.md), [gate](gate.json) |

## 6. Manual validation and retained proof

This documentation-only synthesis creates no new interactive behavior. It cross-reviews the four accepted native playtest reports and reruns existing locked headless runtime checks.

The native inputs already captured on the four spike witnesses retain their original claims. The P1-F05 native run is a regression of their committed headless probes.

## 15. Verdict

- **Verdict:** PASS

This verdict covers the candidate test run. Required exact PR and integrated main CI remain release gates until verified.
