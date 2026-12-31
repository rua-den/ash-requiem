# P0-F06 Test Report

- **Feature:** P0-F06 — CI and Windows export smoke
- **Candidate:** `9edc5b48e4c94d19523ced117a371f8349f07c39`
- **Accepted READY base:** `44bf0d14678c8857488f66b1c0357464e06816f1`
- **Delivered main merge:** `605893028ec4233e82ab6db82b6a2736ed25fc0c`
- **Report status:** PASS
- **Date:** 2026-12-02 ICT
- **Product PR:** #7
- **Candidate PR Governance:** https://github.com/rua-den/ash-requiem/actions/runs/46896895671
- **Candidate permanent CI:** https://github.com/rua-den/ash-requiem/actions/runs/46896895719
- **Completion-head Governance:** https://github.com/rua-den/ash-requiem/actions/runs/46897870888
- **Completion-head permanent CI:** https://github.com/rua-den/ash-requiem/actions/runs/46897870904
- **Isolated negative QA:** https://github.com/rua-den/ash-requiem/actions/runs/46897224856
- **Main Governance:** https://github.com/rua-den/ash-requiem/actions/runs/46898200826
- **Main permanent CI:** https://github.com/rua-den/ash-requiem/actions/runs/46898200793

## Frozen candidate proof

Permanent PR CI checked out exact product head `9edc5b48e4c94d19523ced117a371f8349f07c39` in both Linux and Windows jobs rather than GitHub's synthetic PR merge ref.

Linux candidate proof:

- official Godot `4.7.2.stable.official.ed1daf0bf`;
- canonical range validation from accepted READY base;
- governance validation PASS;
- **35 Python governance/provenance tests PASS**;
- P0-F04 default harness `AR_TEST_SUMMARY` PASS;
- both P0-F02 bootstrap READY markers;
- P0-F03 T01–T07 and `AR_P0_F03_AUTOMATED_SUMMARY PASS cases=7`;
- zero unexpected Godot `ERROR:` / `WARNING:` in captured Godot logs;
- 3-day Linux artifact `p0-f06-linux-46896895719`, id `15612521251`.

Windows candidate proof:

- exact candidate checkout;
- official editor and export-template SHA-512 verification;
- exact locked Godot version;
- clean import and `Windows Development` export;
- exported build launch outside the editor, exit 0;
- both bootstrap READY markers;
- zero Godot `ERROR:` / `WARNING:` in import/export/launch logs;
- 3-day build/log artifact `p0-f06-windows-46896895719`, id `15613835058`.

The 7-Zip tool emitted a non-Godot archive-probing warning while successfully extracting the verified TPZ. This warning is outside the Godot logs and did not affect the verified hashes, required files, export or launch.

## Controlled failure proof

QA revision `39dd98296286c652be873d991fef64a1c591795c` differs from the accepted READY base only by the ADR-authorized branch-only `.github/workflows/p0-f06-ci-qa.yml` and pins exact candidate `9edc5b48e4c94d19523ced117a371f8349f07c39`.

Run 46897224856 verified:

- QA range and exact product SHA;
- locked Godot checksum/version;
- governance and Python regression stages PASS;
- headless import/startup PASS;
- `deterministic_smoke` PASS;
- `intentional_failure` FAIL with exactly `intentional_failure_sentinel` / `expected 7, observed 6`;
- canonical wrapper exit 1 at the automated-test stage;
- `AR_P0_F06_NEGATIVE_VERIFIED` emitted only after all exact checks;
- hosted job conclusion FAILURE by design;
- 3-day artifact `p0-f06-negative-46897224856`, id `15611694965`.

A setup failure, wrong assertion, unexpected success, timeout or unrelated Godot diagnostic exits 2 without the marker and cannot qualify.

## Main delivery proof

PR #7 was merged with a merge commit, preserving candidate `9edc5b48e4c94d19523ced117a371f8349f07c39` in history. Main SHA `605893028ec4233e82ab6db82b6a2736ed25fc0c` then independently triggered both required permanent workflows.

Main Governance run 46898200826: **PASS**.

Main P0-F06 CI run 46898200793: **PASS**.

Linux main job:

- exact main SHA checkout `605893028ec4233e82ab6db82b6a2736ed25fc0c`;
- locked Godot version;
- governance validation PASS;
- 35 Python tests PASS;
- P0-F04 harness PASS;
- both bootstrap markers;
- P0-F03 7-case summary PASS;
- 3-day Linux artifact `p0-f06-linux-46898200793`, id `15612467246`, digest `sha256:bf2c315aa916de5d51b2afe4b31d06efd64c156ae4c0ba6dcbf26efebb293f8b`.

Windows main job:

- exact main SHA checkout `605893028ec4233e82ab6db82b6a2736ed25fc0c`;
- locked editor/templates verified;
- import/export/launch PASS;
- both bootstrap markers;
- 3-day Windows artifact `p0-f06-windows-46898200793`, id `15615675747`, digest `sha256:dd63798736f8a829ce4d4839c6d7424bdb5a97cc5d17f366c5bb3c2b417bb526`.

## Case matrix

| Case | Result | Final evidence |
| --- | --- | --- |
| P0-F06-T01 | PASS | Candidate, completion-head and main Governance runs all green. |
| P0-F06-T02 | PASS | Exact-head Linux permanent CI: locked engine, 35 tests, harness/bootstrap/P0-F03 regressions. |
| P0-F06-T03 | PASS | Exact-head Windows checksum/import/export/external-launch smoke. |
| P0-F06-T04 | PASS | PR exact-head identity and actual main-push identity both observed with no path filter. |
| P0-F06-T05 | PASS | Marker-verified expected-red QA run. |
| P0-F06-T06 | PASS | `contents: read`, no secrets/write perms, official actions, checksummed downloads, 3-day artifacts. |
| P0-F06-T07 | PASS | Permanent commands and `docs/EXECUTION_PROTOCOL.md` local equivalents agree. |
| P0-F06-T08 | PASS | Historical P0-F02 workflow retired; Governance unchanged; no QA workflow/gameplay/third-party payload in product history. |

**Passed case IDs:** P0-F06-T01, P0-F06-T02, P0-F06-T03, P0-F06-T04, P0-F06-T05, P0-F06-T06, P0-F06-T07, P0-F06-T08.
