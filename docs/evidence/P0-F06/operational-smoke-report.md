# P0-F06 Operational Smoke Report

- **Candidate:** `9edc5b48e4c94d19523ced117a371f8349f07c39`
- **Status:** PREMERGE_PASS / MAIN_PENDING
- **Date:** 2026-12-02 ICT
- **Player-facing playtest:** not applicable
- **Permanent PR CI:** https://github.com/rua-den/ash-requiem/actions/runs/46896895719
- **Controlled-failure QA:** https://github.com/rua-den/ash-requiem/actions/runs/46897224856

## Permanent CI observation

Both permanent jobs ran from exact PR head `9edc5b48e4c94d19523ced117a371f8349f07c39`.

### Linux

The job verified the official Godot archive and exact version, ran the canonical full wrapper against the accepted READY base, reproduced the bounded bootstrap and P0-F03 convention checks, and retained diagnostics for 3 days. All stages succeeded.

### Windows

The job checksum-verified the official Windows editor and export templates, clean-imported the project, exported the existing `Windows Development` preset and launched the exported build outside the editor. It exited 0 and emitted both bootstrap READY markers. Captured Godot logs contain no `ERROR:` or `WARNING:`.

A 7-Zip archive-probing warning occurred during tool extraction only; the archive hashes and required extracted template files were verified and the subsequent Godot stages succeeded.

## Controlled negative observation

The isolated QA job used the same candidate with step-local `AR_TEST_INCLUDE_FAILURE=1`. It failed only after proving the default fixture PASS, the intentional sentinel FAIL and wrapper exit 1, then emitted `AR_P0_F06_NEGATIVE_VERIFIED`. The red conclusion is required proof rather than product CI.

## Product/QA history audit

Product candidate changed only:

- historical `.github/workflows/p0-f02-bootstrap.yml` → permanent `.github/workflows/p0-f06-ci.yml`;
- `docs/EXECUTION_PROTOCOL.md`;
- P0-F06 spec/status work-log metadata.

The QA workflow exists only on `qa/p0-f06-ci` and is absent from the product candidate.

## Remaining operational step

After merge, inspect exact main merge SHA in both unchanged Governance and permanent P0-F06 CI. T01/T04 and final feature/phase completion remain pending until those jobs are green.
