# P0-F04 readiness review

- **Feature state:** BLOCKED
- **Readiness verdict:** BLOCKED
- **Method:** Planning self-review and an independent Advisor Sol 6.2 High review of the pending decision. Final readiness sign-off follows the owner decision.
- **Planning baseline:** `e7222c41ea67df21cc368b943e6b582f7cb6d5f8`
- **Implementation candidate:** none

P0-F02 and P0-F03 are PASS. The packet defines the test-only runner, entry point, scope, state and proof. Open findings apply to readiness. They do not record a result for the future candidate.

| Finding | Severity | Disposition and evidence |
| --- | --- | --- |
| P0-F04-R01 | MAJOR | **OPEN.** Existing Governance is governance-only, Bootstrap Smoke does not invoke the runner, and the old QA branch pins P0-F03. The owner accepted [ADR-0007](../../decisions/ADR-0007-p0-f04-isolated-harness-ci.md) and designated `rua-den` as the QA publisher. This finding remains open until the requested actual push-trigger preflight is observed. |
| P0-F04-R02 | MAJOR | **VERIFIED.** The first draft incorrectly classified the P0-F05 spec as protected. It is a required file and does not match the current protected patterns. The actual validator accepts a gate-backed synthetic P0-F04 PASS plus active P0-F05 BLOCKED with a reason and matching existing spec status. The handoff needs no ADR and carries no P0-F05 implementation. |

## Independent review follow-up

The advisor confirmed R01 and R02. The review also reproduced a wrapper exit of 1 with both an import failure and a runner failure in the same invocation. The revised proof checks the prior wrapper stages as well as the exact failed assertion. It now identifies the distinct remote product and QA revisions, covers real QA range validation, and specifies the required evidence, bounded fixture and rollback checks.

In the second read-only review, the advisor closed the original proof-attribution, remote candidate/QA range, test and evidence, fixture boundary, rollback and CI separation findings. The advisor independently verified R02 again. No additional BLOCKER or MAJOR remains. The owner subsequently accepted ADR-0007 and designated `rua-den`. R01 stays open only for the requested push-trigger preflight.

## Local verification

- `python scripts/validate_project.py --all` passed. The installed Windows console executable reported `4.7.2.stable.official.ed1daf0bf` when invoked by absolute path. P0-F03 records official archive and executable verification. The fixture preflight sets `GODOT_BIN` explicitly. [P0-F03 reference record](../P0-F03/reference-environment.md)
- `python scripts/run_checks.py --governance-only --base-ref e7222c4` passed all 25 governance tests.
- A read-only Python probe imported the actual validator and wrapper. In-memory gate and status inputs exercised the proposed handoff. Leaving PASS P0-F04 active, selecting PLANNED P0-F05 as active, and leaving the P0-F05 spec status out of sync each failed. A gate-backed READY-to-PASS plus BLOCKED handoff passed with no protected-path authorization.
- The same probe confirmed the planned QA workflow is protected and denied without pre-existing path authorization. It accepted the exact workflow path when supplied as prior authorization in the fixture. A mocked Godot subprocess verified that the existing Python wrapper invokes `res://tests/test_runner.gd` and propagates success or failure. These probes verify governance and wrapper routing. They do not substitute for real Godot output or hosted CI proof.

## Workflow publication

GitHub identifies the connector account as `rua-den` and reports repository admin and push access. The app registered for that connector exposes `contents: write`, `workflows: write` and `actions: write` in GitHub's app metadata. Verify event delivery by observing the existing Governance run on the exact approval commit, with event `push` and actor `rua-den`. The new QA workflow is a separate post-READY check. [GitHub workflow permission](https://docs.github.com/en/rest/apps/apps)

## Final readiness checkpoint

After Governance verifies the owner push, finalize the reviewed readiness packet and synchronize spec, status and gate to READY. This draft changes only the feature spec, readiness review, gate and proposed ADR. The QA workflow and harness are implementation deliverables after READY.
