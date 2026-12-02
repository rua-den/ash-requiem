# P0-F05 Operational Smoke Report

- **Candidate:** `5b6aea213b9362afe0674ad7d564c74b62b997fe`
- **Status:** PENDING_T10
- **Date:** 2026-12-02
- **Player-facing playtest:** not applicable

## Provenance behavior and hosted inspection

Final isolated QA run [46877619597](https://github.com/rua-den/ash-requiem/actions/runs/46877619597) pins exact product candidate `5b6aea213b9362afe0674ad7d564c74b62b997fe` through QA revision `f54cdd97b500844f48da915971a49351bc995b7d`.

Observed:

- clean product job succeeded;
- expected-red job emitted all planned positive/negative markers, then `AR_P0_F05_NEGATIVE_VERIFIED`, then intentionally exited 1;
- setup/diagnostic mismatch would exit 2 and cannot qualify;
- approved intake, repaired staged state, clean range, worktree/index separation, source-reference validity and explicit attribution treatment are all exercised by the canonical validator;
- raw evidence artifacts are `15602215406` and `15600192858`.

Earlier QA failures were retained as fix/retest history and are not counted as acceptance evidence.

## T10 Godot regression

A superseded-candidate Linux run with official Godot 4.7.2 functionally passed governance, P0-F04 harness, bounded bootstrap and P0-F03 convention validation, but editor import emitted:

`ERROR: Could not create ObjectDB Snapshots directory`

Therefore it is not strict T10 proof.

The exact candidate `5b6aea213b9362afe0674ad7d564c74b62b997fe` requires a fresh run on an environment with writable Godot user-data/profiler paths:

```text
python scripts/validate_project.py --all --json
python scripts/validate_project.py --base-ref 27d972ab7cc85d6e0035c39e9db77bd5dd1557f9 --json
python scripts/run_checks.py --all --require-godot
GODOT_BIN --headless --path . -- --smoke-test
GODOT_BIN --headless --path . --script res://tests/p0_f03/validate_conventions.gd
```

Expected: 30 Python regressions PASS, P0-F04 default harness PASS, both P0-F02 bootstrap markers, P0-F03 T01–T07 plus summary PASS, and zero unexpected Godot ERROR/WARNING.

**Operational verdict:** PENDING T10.
