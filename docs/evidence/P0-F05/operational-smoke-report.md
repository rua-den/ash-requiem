# P0-F05 Operational Smoke Report

- **Candidate:** `569d7d03775bd5066a3dbf8004b153eb735f0e5b`
- **Status:** PENDING_T10
- **Date:** 2026-12-02
- **Player-facing playtest:** not applicable

## Provenance behavior and hosted inspection

The final isolated run [46876808968](https://github.com/rua-den/ash-requiem/actions/runs/46876808968) was inspected against product candidate `569d7d03775bd5066a3dbf8004b153eb735f0e5b` and QA revision `fefb5dae072f58426cb80afc89c45a5a8da970c2`.

- clean job succeeded;
- expected-red job emitted every planned positive/negative marker, then `AR_P0_F05_NEGATIVE_VERIFIED`, then propagated exit 1;
- no infrastructure/setup failure was accepted as negative proof;
- snapshot separation now explicitly proves worktree deletion/symlink behavior differs from the unchanged index;
- raw logs are retained in artifacts `15602195005` and `15600506957`.

## T10 Godot regression

@milo ran an earlier candidate/current-pre-fix head on Linux with official Godot 4.7.2. Governance, range validation, P0-F04 harness, bounded bootstrap and P0-F03 convention validator all functionally passed, but editor import printed:

`ERROR: Could not create ObjectDB Snapshots directory`

The direct bootstrap and P0-F03 runs did not emit that error. Because T10 requires no unexpected Godot ERROR/WARNING, that environment result is retained as diagnostic evidence only, not PASS.

A fresh handoff requests exact candidate `569d7d03775bd5066a3dbf8004b153eb735f0e5b` on an environment with writable Godot user-data/profiler paths. Required commands are:

```text
python scripts/validate_project.py --all --json
python scripts/validate_project.py --base-ref 27d972ab7cc85d6e0035c39e9db77bd5dd1557f9 --json
python scripts/run_checks.py --all --require-godot
GODOT_BIN --headless --path . -- --smoke-test
GODOT_BIN --headless --path . --script res://tests/p0_f03/validate_conventions.gd
```

Expected: 30 Python regressions PASS, P0-F04 default harness PASS, both P0-F02 bootstrap markers, P0-F03 T01–T07 plus summary PASS, and zero unexpected Godot ERROR/WARNING.

**Operational verdict:** PENDING T10.
