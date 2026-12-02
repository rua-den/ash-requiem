# P0-F04 test report

- **Report status:** PASS
- **Candidate:** `363bc903c85b7ab715263e7f304b8292be850b19`
- **Accepted READY base:** `4319298672fdcba1954b328c11f075237326b6f6`
- **Validation date:** 2026-12-02 ICT
- **Runtime:** Official Godot `4.7.2.stable.official.ed1daf0bf` on local Windows x64 and both hosted Ubuntu jobs.

## Required cases

| Case | Verdict | Evidence |
| --- | --- | --- |
| P0-F04-T01 | PASS | Canonical wrapper, negative switch absent. Exit 0 and one summary with `deterministic_smoke` PASS and three assertions. |
| P0-F04-T02 | PASS | Canonical wrapper with the opt-in switch. Exit 1, all earlier stages green, one default PASS and one failing assertion from the intentional fixture. |
| P0-F04-T03 | PASS | In a separate exact-source archive, moved only the required scene out of the copied project. The wrapper exited 1 with `fixture_missing` and the missing `.tscn` path. Fresh default on unchanged source exited 0 with no intentional fixture selected. |
| P0-F04-T04 | PASS | Two independent default wrapper processes emitted byte-identical summaries. Seed `20261202`, three BoxMesh positions `[-0.7694,-0.0518,-0.6671]`. The runner checks that the scene has been freed before recording a passing result. A direct headless runner completed in 241 ms under the 30 s bound. |
| P0-F04-T05 | PASS | Separate hosted jobs reported GitHub success and verified intentional failure on the same product SHA, with exact revision and retained evidence as shown below. |
| P0-F04-T06 | PASS | Full-tree, staged and exact-range governance passed, including 25 governance regression tests. The standalone bounded bootstrap printed both markers and exited 0. The P0-F03 convention validator printed T01–T07 PASS and exited 0. Path, dependency and provenance review passed. |

## Local commands and observed results

Local runs used the official SHA-512-verified Windows runtime, an explicit `GODOT_BIN`, `PYTHONUTF8=1` and `PYTHONDONTWRITEBYTECODE=1`. The execution archive used the exact GitHub candidate. The range audit ran in Git on the same candidate.

```text
python scripts/validate_project.py --staged
python scripts/validate_project.py --all
python scripts/run_checks.py --governance-only --base-ref 4319298672fdcba1954b328c11f075237326b6f6
python scripts/run_checks.py --all --require-godot
GODOT_BIN --headless --path . --script res://tests/test_runner.gd
GODOT_BIN --headless --path . -- --smoke-test
GODOT_BIN --headless --path . --script res://tests/p0_f03/validate_conventions.gd
```

Enabled `AR_TEST_INCLUDE_FAILURE=1` only for the intentional run, and cleared it for the fresh default run. Both source archives were disposable. In the second controlled review probe, restored the missing scene and replaced the copied opt-in script with a `RefCounted` script lacking `run_fixture()`. The wrapper exited 1 with `fixture_malformed`, default fixture PASS and no Godot error/warning. No fault-injection copy was used as hosted QA evidence.

The standalone regressions printed `ASH_REQUIEM_BOOTSTRAP_READY`, `ASH_REQUIEM_BOOTSTRAP_FRAME_READY` and `AR_P0_F03_AUTOMATED_SUMMARY PASS cases=7` in their respective runs. Both exited 0. Local runtime capture included raw stdout and stderr, exact exits and wall time.

## Hosted T05 verification

[QA run](https://github.com/rua-den/ash-requiem/actions/runs/46869434050) was triggered by the `rua-den` push to `qa/p0-f04-harness`. The actual QA range `4319298672fdcba1954b328c11f075237326b6f6` → `ddb067e29638457cb481d91017bdf9cea017d689` was validated before the ref update. Its complete diff adds the one workflow authorized by ADR-0007. The product candidate ref was verified at `363bc903c85b7ab715263e7f304b8292be850b19` before publishing the QA revision. Both checked-out product SHAs in the logs match that full value. Both jobs verified the official Linux Godot archive checksum and recorded the locked engine version.

| Job | Wrapper and GitHub conclusion | Verified result | Retained evidence |
| --- | --- | --- | --- |
| [Default](https://github.com/rua-den/ash-requiem/actions/runs/46869434050/job/143419365049) | Exit 0 · success | One fixture PASS. `AR_P0_F04_DEFAULT_SUITE_VERIFIED`. | [Artifact](https://github.com/rua-den/ash-requiem/actions/runs/46869434050/artifacts/15595629250) |
| [Intentional failure](https://github.com/rua-den/ash-requiem/actions/runs/46869434050/job/143419364461) | Exit 1 · failure | Default PASS and exactly one `intentional_failure_sentinel` with `expected 7, observed 6`. `AR_P0_F04_EXPECTED_FAILURE_VERIFIED`. | [Artifact](https://github.com/rua-den/ash-requiem/actions/runs/46869434050/artifacts/15597067967) |

In both GitHub logs the same invocation passed governance, governance regression tests and editor import. The default runner stage passed. The negative runner was the only failed stage and contained no Godot warning or error. Both artifact upload steps succeeded. The default job ran `python scripts/run_checks.py --all --require-godot`. The intentional job ran `AR_TEST_INCLUDE_FAILURE=1 python scripts/run_checks.py --all --require-godot`.

```text
AR_TEST_SUMMARY {"failed":0,"passed":1,"results":[{"assertions":3,"failures":[],"id":"deterministic_smoke","positions":[-0.7694,-0.0518,-0.6671],"seed":20261202,"status":"PASS","steps":3}],"status":"PASS"}
AR_TEST_SUMMARY {"failed":1,"passed":1,"results":[{"assertions":3,"failures":[],"id":"deterministic_smoke","positions":[-0.7694,-0.0518,-0.6671],"seed":20261202,"status":"PASS","steps":3},{"assertions":1,"failures":[{"code":"intentional_failure_sentinel","message":"expected 7, observed 6"}],"id":"intentional_failure","status":"FAIL"}],"status":"FAIL"}
```

The two summary lines above came from separate jobs. The aggregate red run establishes the expected negative control. The product PR and main retain their own required Governance checks.
