# P0-F05 draft readiness review

- **Feature state:** BLOCKED
- **Readiness verdict:** BLOCKED
- **Method:** Planning self-review against current policy, protected patterns, implementation and read-only probes. Final clean-context readiness review is pending.
- **Baseline:** `5c8b76af9a6240fae192bafdbe5ec44b525e0e31`
- **Implementation candidate:** none

| Finding | Severity | Disposition |
| --- | --- | --- |
| P0-F05-R01 | MAJOR | **OPEN.** No accepted ADR at the base targets P0-F05's protected Python or QA paths. The [one exact authorization draft](../../decisions/ADR-0008-p0-f05-provenance-validator-and-qa.md) is ready for owner decision and publisher designation. |
| P0-F05-R02 | NOTE | **REPRODUCED.** Current checker accepts an APPROVED synthetic asset with `license=Unknown` and affirmative rights, misses an unregistered `.gd`, and ignores missing ledger/notice records. These are concrete future regression controls. No repository source or data was introduced for the probe. |
| P0-F05-R03 | NOTE | **VERIFIED FOR PLANNING.** P0-F06 can be active BLOCKED with a matching new spec and blocker. The path and status are outside protected patterns. The real P0-F05 PASS still requires its completion gate and the reviewed one-commit handoff. |

## Baseline checks

- `python scripts/validate_project.py --all` passed. `python scripts/run_checks.py --governance-only` passed all 25 regression tests at the planning base.
- A disposable synthetic tree confirmed the gaps noted in R02 using the actual baseline `validate_asset_manifest` function. Its old result was an empty error list despite the unsafe inputs.
- The actual protected-path matcher identifies all seven proposed paths as protected, including both new Python filenames matched by existing patterns. It excludes the manifest, provenance ledger, notices, feature specs and status. No existing accepted ADR authorizes P0-F05.
- The validator and approved P0-F04 handoff leave P0-F05 active and BLOCKED, with P0-F01/F02/F03/F04 all PASS. A synthetic gated P0-F05 PASS with P0-F06 active BLOCKED and a matching spec passed. The exact protected candidate passes while P0-F05 is active under a synthetic prior authorization. Combining the protected edit with the P0-F06 activation in the same commit was rejected. Keep the product candidate and closure metadata in separate commits. The planning packet retains the formal P0-F01 dependency and uses the available Godot and harness work for regression.
- Existing product Governance invokes the canonical wrapper and will use the hardened validator on the finished product. It has no deliberate-failure lane today. Prior P0-F04 QA demonstrates the isolated branch pattern, with authorization scoped to P0-F04 only.

## Readiness checkpoint

Check the proposed scanner boundaries, same-snapshot policy and exact CI evidence in the [spec](../../features/P0-F05-provenance-enforcement.md). The readiness gate lists ten planned cases. Obtain owner acceptance and publisher designation, verify the accepted authorization before any protected edit, and complete final readiness review before setting READY. This is planning evidence only.
