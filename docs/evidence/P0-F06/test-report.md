# P0-F06 Test Report

- **Feature:** P0-F06 — CI and Windows export smoke
- **Candidate:** `9edc5b48e4c94d19523ced117a371f8349f07c39`
- **Accepted READY base:** `44bf0d14678c8857488f66b1c0357464e06816f1`
- **Report status:** PREMERGE_PASS / MAIN_PENDING
- **Date:** 2026-12-02 ICT
- **Product PR:** #7
- **PR Governance:** https://github.com/rua-den/ash-requiem/actions/runs/46896895671
- **Permanent P0-F06 CI:** https://github.com/rua-den/ash-requiem/actions/runs/46896895719
- **Isolated negative QA:** https://github.com/rua-den/ash-requiem/actions/runs/46897224856

## Frozen candidate proof

The permanent workflow checked out exact PR head `9edc5b48e4c94d19523ced117a371f8349f07c39` in both Linux and Windows jobs rather than the synthetic PR merge ref.

Linux observed:

- official Godot `4.7.2.stable.official.ed1daf0bf`;
- canonical range validation from accepted READY base;
- governance validation PASS;
- **35 Python governance/provenance regression tests PASS**;
- P0-F04 default harness `AR_TEST_SUMMARY` PASS with one deterministic fixture and zero failures;
- P0-F02 bounded bootstrap both READY markers;
- P0-F03 T01–T07 plus `AR_P0_F03_AUTOMATED_SUMMARY PASS cases=7`;
- no literal Godot `ERROR:` or `WARNING:` in captured Godot logs;
- 3-day Linux artifact `p0-f06-linux-46896895719`, id `15612521251`.

Windows observed:

- exact candidate checkout;
- official editor and export-template SHA-512 verification;
- exact Godot version `4.7.2.stable.official.ed1daf0bf`;
- clean import and `Windows Development` export;
- exported build launch outside the editor with exit 0;
- both bootstrap READY markers;
- no Godot `ERROR:` or `WARNING:` in import/export/launch logs;
- 3-day build/log artifact `p0-f06-windows-46896895719`, id `15613835058`.

The template extraction tool printed a non-Godot archive-probing warning before successful extraction. It is not present in the captured Godot import/export/launch logs and does not satisfy or violate the Godot diagnostic criterion.

## Controlled failure proof

QA revision `39dd98296286c652be873d991fef64a1c591795c` differs from the accepted READY base only by `.github/workflows/p0-f06-ci-qa.yml` and pins exact product candidate `9edc5b48e4c94d19523ced117a371f8349f07c39`.

Run 46897224856:

- QA range validation PASS;
- exact candidate checkout PASS;
- official Godot checksum/version PASS;
- governance validation PASS;
- governance regression tests PASS;
- headless import/startup PASS;
- default `deterministic_smoke` PASS;
- `intentional_failure` FAIL with exactly `intentional_failure_sentinel` / `expected 7, observed 6`;
- wrapper exit 1;
- `AR_P0_F06_NEGATIVE_VERIFIED` emitted only after exact verification;
- hosted job conclusion FAILURE by design;
- 3-day artifact `p0-f06-negative-46897224856`, id `15611694965`.

A setup, wrong assertion, unexpected success, timeout or Godot error would exit 2 without the marker and cannot qualify.

## Case matrix

| Case | Premerge result | Evidence |
| --- | --- | --- |
| P0-F06-T01 | PARTIAL | PR Governance PASS; completion-head/main Governance still pending. |
| P0-F06-T02 | PASS | Exact-head Linux permanent CI PASS. |
| P0-F06-T03 | PASS | Exact-head Windows export/launch PASS. |
| P0-F06-T04 | PARTIAL | PR exact-head trigger/identity PASS; main-push trigger/identity pending delivery. |
| P0-F06-T05 | PASS | Marker-verified expected-red QA run. |
| P0-F06-T06 | PASS | read-only permissions, official actions/downloads, 3-day artifacts, no committed build. |
| P0-F06-T07 | PASS | permanent commands match `docs/EXECUTION_PROTOCOL.md` local equivalents. |
| P0-F06-T08 | PASS | old P0-F02 workflow retired, Governance unchanged, no QA workflow/gameplay/third-party payload in product diff. |

**Passed before merge:** P0-F06-T02, T03, T05, T06, T07, T08.

T01 and T04 require the final delivery/main observations and therefore are not claimed PASS yet.
