# P0-F04 operational smoke report

- **Verdict:** PASS
- **Candidate:** `363bc903c85b7ab715263e7f304b8292be850b19`
- **Operator and date:** Codex verification on 2026-12-02 ICT
- **Local environment:** Windows x64 and verified Godot `4.7.2.stable.official.ed1daf0bf`
- **Hosted environment:** Ubuntu and the same pinned official Godot identity

| Procedure | Observed result |
| --- | --- |
| Open the exact candidate in a clean archive checkout. Run `python scripts/run_checks.py --all --require-godot` with the opt-in switch absent. | Exit 0, one machine-readable PASS summary, only `deterministic_smoke`. |
| Set `AR_TEST_INCLUDE_FAILURE=1` for a separate invocation of the same wrapper. | Exit 1, preceding wrapper stages and default fixture green, only `intentional_failure_sentinel` reported. |
| Remove the switch, start a new process on unchanged source and repeat the normal command. | Exit 0. The default summary matches the first run byte for byte. |
| Verify hosted jobs against the frozen SHA. | [Default](https://github.com/rua-den/ash-requiem/actions/runs/46869434050/job/143419365049) concluded success (wrapper 0). [Intentional failure](https://github.com/rua-den/ash-requiem/actions/runs/46869434050/job/143419364461) concluded failure (wrapper 1) with the expected-failure verification marker. Both retained evidence. |

The wrapper subprocess was the source of the recorded exits. The T03 fault and malformed-script review probe used a disposable copy. Scope includes shell and CI operation for the test harness. Gameplay playtesting is inapplicable. The [test report](test-report.md) contains command lines, exact SHA identities, fixture results and artifacts.
