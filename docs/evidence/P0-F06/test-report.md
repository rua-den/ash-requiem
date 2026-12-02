# P0-F06 Test Report

- **Feature:** P0-F06 — CI and Windows export smoke
- **Final candidate:** `5cc20b6cc123f629f057e67965776f7cd284fecc`
- **Accepted permanent-CI READY base:** `44bf0d14678c8857488f66b1c0357464e06816f1`
- **ADR-0010 repair base:** `ab38fdbe0025f66576f93d18ece04297c973710d`
- **Delivered final main merge:** `0e517909fcd08ba568111ba1a640324d61349c14`
- **Report status:** PASS
- **Date:** 2026-12-02 ICT

## Final candidate proof

The original workflow candidate was superseded when the first P0 phase closure exposed a state-dependent governance regression test. ADR-0010 authorized only the repair of `test_phase_pass_requires_features`. Final candidate `5cc20b6cc123f629f057e67965776f7cd284fecc` contains the permanent P0-F06 CI snapshot plus that narrow regression repair.

Final candidate hosted proof:

- Governance PR run [46900165179](https://github.com/rua-den/ash-requiem/actions/runs/46900165179): PASS.
- Permanent P0-F06 PR run [46900165222](https://github.com/rua-den/ash-requiem/actions/runs/46900165222): PASS.
- Linux artifact `p0-f06-linux-46900165222`, id `15614732870`, digest `sha256:c9df9952f318780f40044a0118f17754984acbf7521e09477cc465bcd4fab65e`.
- Windows artifact `p0-f06-windows-46900165222`, id `15615597313`, digest `sha256:607d4d4c23076a666b7dba2ef2248e036b9957a56e404b436f06de65d75c8bd8`.

Linux on exact candidate:

- official Godot `4.7.2.stable.official.ed1daf0bf`;
- protected-range governance PASS from ADR-0010 base;
- full governance/provenance regression suite PASS, including the repaired phase-pass test;
- P0-F04 deterministic default harness PASS;
- both P0-F02 bootstrap READY markers;
- P0-F03 T01–T07 plus summary PASS;
- no unexpected Godot `ERROR:` or `WARNING:` in captured Godot logs.

Windows on exact candidate:

- exact candidate checkout;
- official editor and export-template SHA-512 verification;
- clean import;
- existing `Windows Development` export;
- exported executable launch outside editor, exit 0;
- both bootstrap READY markers;
- no unexpected Godot `ERROR:` or `WARNING:` in captured Godot logs.

The known 7-Zip archive-probing warning occurs in the extraction tool, outside Godot logs, after checksum verification and before successful extraction.

## Final controlled-failure proof

QA revision `6741c8e7bd5d0e072b667980ee2c94ea1c3fe927` keeps QA-history validation anchored at the accepted P0-F06 READY base while validating the repaired **product** candidate from ADR-0010 base `ab38fdbe0025f66576f93d18ece04297c973710d`.

Run [46900692968](https://github.com/rua-den/ash-requiem/actions/runs/46900692968):

- QA workflow range PASS;
- exact final candidate `5cc20b6cc123f629f057e67965776f7cd284fecc` checkout PASS;
- candidate governance/Python/import stages PASS;
- `deterministic_smoke` PASS;
- `intentional_failure` FAIL with exactly `intentional_failure_sentinel` / `expected 7, observed 6`;
- canonical wrapper exit 1;
- `AR_P0_F06_NEGATIVE_VERIFIED` emitted only after exact verification;
- hosted job conclusion FAILURE by design;
- artifact `p0-f06-negative-46900692968`, id `15614713192`, digest `sha256:69dcf8081517a4514be924f4ef92efca7d3cc9742a4a0cde77e2b387d6929e0a`.

QA run 46900486446 is deliberately **not** acceptance evidence: it validated the repaired product candidate from the older pre-ADR base, so Governance failed first and no real verification marker qualified. That failed attempt demonstrated the marker gate correctly rejects the wrong failure.

## Final main delivery proof

PR #10 preserved final candidate history and merged as `0e517909fcd08ba568111ba1a640324d61349c14`.

- Main Governance [46900922078](https://github.com/rua-den/ash-requiem/actions/runs/46900922078): PASS.
- Main permanent P0-F06 CI [46900922433](https://github.com/rua-den/ash-requiem/actions/runs/46900922433): PASS.
- Linux artifact `p0-f06-linux-46900922433`, id `15616055331`, digest `sha256:d130ccfc4c6db14f6dfd2896e1d471d595f85737f4c8435affa5f635b019c62d`.
- Windows artifact `p0-f06-windows-46900922433`, id `15614628423`, digest `sha256:f32b928ceb3003314545d4bd0e48f43a2e3915431f060ff42f7d9a80ce65c3b3`.

Main Linux/Windows reproduced the same locked engine, default harness, bootstrap/P0-F03 regressions, Windows export/launch and clean Godot diagnostics.

## Case matrix

| Case | Result | Final evidence |
| --- | --- | --- |
| P0-F06-T01 | PASS | Final candidate PR Governance + main Governance green. |
| P0-F06-T02 | PASS | Final exact-head Linux permanent CI green. |
| P0-F06-T03 | PASS | Final exact-head Windows export/launch green. |
| P0-F06-T04 | PASS | Exact PR head and actual main merge SHA both observed under no-path-filter permanent CI. |
| P0-F06-T05 | PASS | Final marker-verified expected-red QA 46900692968. |
| P0-F06-T06 | PASS | Read-only permissions, official actions/downloads, checksum verification, 3-day artifacts. |
| P0-F06-T07 | PASS | Hosted commands match durable `docs/EXECUTION_PROTOCOL.md` local equivalents. |
| P0-F06-T08 | PASS | Historical P0-F02 workflow retired; Governance unchanged; no QA workflow/gameplay/third-party payload in product history. |

**Passed case IDs:** P0-F06-T01, P0-F06-T02, P0-F06-T03, P0-F06-T04, P0-F06-T05, P0-F06-T06, P0-F06-T07, P0-F06-T08.
