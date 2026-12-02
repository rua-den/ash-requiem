# P0-F05 Operational Smoke Report

- **Candidate:** `88b11f1c6e084a1ce011a6512f5970ded9dd2d24`
- **Status:** IN_PROGRESS
- **Date:** 2026-12-02
- **Player-facing playtest:** not applicable
- **Purpose:** reproduce provenance accept/reject/removal behavior and inspect hosted proof; preserve prior Godot regressions.

## Provenance operational proof

The final isolated QA run [46876225673](https://github.com/rua-den/ash-requiem/actions/runs/46876225673) was inspected against its pinned candidate and QA workflow revision.

Observed:

- clean product job succeeded after validating the QA range and exact product SHA;
- expected-red job failed with exit 1 only after emitting `AR_P0_F05_NEGATIVE_VERIFIED`;
- setup/diagnostic mismatch would have exited 2 and omitted the marker;
- canonical approved intake, repaired staged snapshot and clean range controls passed;
- rejection/removal families emitted their intended stable `PROV_*` diagnostics;
- raw clean and negative logs are retained as GitHub artifacts.

Earlier QA attempts were not counted: one exposed an over-specified duplicate expectation and one exposed an incomplete staged ledger repair. Both were fixture/test-driver defects; the scanner correctly rejected the inconsistent state. The candidate was amended and the complete hosted proof rerun.

## Candidate-specific Godot regression

**PENDING.** @milo has been handed exact candidate `88b11f1c6e084a1ce011a6512f5970ded9dd2d24` and the following required commands:

```text
python scripts/validate_project.py --all --json
python scripts/validate_project.py --base-ref 27d972ab7cc85d6e0035c39e9db77bd5dd1557f9 --json
python scripts/run_checks.py --all --require-godot
GODOT_BIN --headless --path . -- --smoke-test
GODOT_BIN --headless --path . --script res://tests/p0_f03/validate_conventions.gd
```

Required markers are both P0-F02 bootstrap markers, P0-F03 T01–T07 plus `AR_P0_F03_AUTOMATED_SUMMARY PASS cases=7`, and the P0-F04 default harness PASS summary with no unexpected Godot ERROR/WARNING.

**Operational verdict:** PENDING T10. No final manual/operational PASS is claimed yet.
