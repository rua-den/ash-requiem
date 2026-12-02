# P0-F05 Operational Smoke Report

- **Candidate:** `4d7b38ba9ed16328ee1eecba17f09e8f6f0e857f`
- **Status:** PASS
- **Date:** 2026-12-02
- **Player-facing playtest:** not applicable
- **Hosted QA:** https://github.com/rua-den/ash-requiem/actions/runs/46885098475

## Provenance operator reproduction

The final hosted run pins exact candidate `4d7b38ba9ed16328ee1eecba17f09e8f6f0e857f` and reproduces all three operational directions through the canonical validator:

- **accept:** fully documented synthetic permitted intake succeeds;
- **reject:** unsafe license/proof/path/header/ledger/notice/project-owned/metadata variants fail with exact stable diagnostics;
- **remove:** inactive-present fails, removal succeeds, while an unsafe earlier commit remains visible to range validation.

The expected-red job emitted `AR_P0_F05_NEGATIVE_VERIFIED` before intentional exit 1. Infrastructure/assertion mismatch cannot qualify.

## Strict Godot regression

The clean job verified Godot `4.7.2.stable.official.ed1daf0bf` and ran on writable isolated HOME/XDG paths.

Observed PASS:

- 35 Python governance/provenance regressions;
- P0-F04 default harness: one passing deterministic case, zero failures;
- P0-F02 bootstrap: both READY markers;
- P0-F03 convention validator: T01–T07 PASS, summary `PASS cases=7`;
- no literal Godot `ERROR:` or `WARNING:` in canonical wrapper/bootstrap/P0-F03 logs.

The previous ObjectDB snapshot-directory diagnostic came from a superseded cloud environment/candidate and is not used as final evidence.

## Operational verdict

**PASS.** Provenance accept/reject/removal behavior and all affected Godot regressions were reproduced against the exact final candidate.
