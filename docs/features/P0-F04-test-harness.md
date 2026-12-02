# P0-F04 — Test harness

- **Phase:** P0
- **Status:** PASS
- **Planning baseline:** `e7222c41ea67df21cc368b943e6b582f7cb6d5f8`
- **Dependencies:** P0-F02 and P0-F03, both PASS
- **Referenced decisions:** ADR-0001 through ADR-0005. [ADR-0007](../decisions/ADR-0007-p0-f04-isolated-harness-ci.md) is owner-accepted.
- **Gate:** [P0-F04 gate](../evidence/P0-F04/gate.json)
- **Readiness review:** [Readiness verdict](../evidence/P0-F04/readiness-review.md)
- **Builder:** Luna 6 High
- **Reviewer:** Advisor Sol 6.2 High for readiness and Codex lead review for implementation and delivery.
- **Updated:** 2026-12-02 ICT

## 1. Outcome

A failing Godot test reliably fails the existing local check command. The same candidate also demonstrates a successful run and an intentionally unsuccessful run in CI. The runner reports a machine-readable result and works with a deterministic fixture scene.

## 2. Definition of Ready

- [x] P0-F02 and P0-F03 are PASS at the planning baseline.
- [x] Catalog acceptance, proposed paths, state ownership, test IDs, proof and rollback are specified below.
- [x] Owner accepted ADR-0007 and designated `rua-den` to publish the QA workflow.
- [x] Verified the designated credential triggers Actions on a GitHub push.
- [x] Verified the governance-valid, closure-only P0-F05 handoff in a synthetic validator scenario.
- [x] Independent review findings are closed and the gate, spec and status agree on READY.

Governance is governance-only, Bootstrap Smoke does not invoke the runner, and the previous Milo QA workflow pins P0-F03. ADR-0007 authorizes the exact branch-only workflow path. The authorized base must already exist before a protected workflow update. Limit the hosted proof to the two test outcomes.

At gated P0-F04 PASS, switch `active_feature` to P0-F05, set its JSON entry to BLOCKED with a blocker to complete its own readiness, and update only the status line in its existing spec. The file is required by governance and outside the protected patterns. The exact transition and its negative controls passed the local validator probe. See the readiness review.

## 3. Catalog contract

Deliver a headless runner, assertion and report format, deterministic test scene support, exit codes, unit and integration directory conventions, one passing fixture and one intentionally failing fixture. CI must observe both outcomes. The normal command must produce a machine-readable summary, and the failing fixture must start disabled.

## 4. Scope Contract

| Path | Purpose |
| --- | --- |
| `tests/test_runner.gd` | One standalone runner at the entry point already discovered by `scripts/run_checks.py`. |
| `tests/unit/intentional_failure.gd` | Original opt-in fixture that deliberately fails one assertion. |
| `tests/integration/deterministic_smoke.gd` and `tests/integration/deterministic_smoke.tscn` | One passing project-owned primitive fixture scene with a built-in BoxMesh, fixed seed/step setup and cleanup assertions. |
| `docs/features/P0-F04-test-harness.md` and feature-local evidence | Readiness, test, scope, review and DoD. |
| `docs/PROJECT_STATUS.json` | Feature state and the later governance-valid handoff. |

Exact engine-generated UIDs for new Godot scripts are optional if needed and accounted for in the path audit. The existing `docs/features/P0-F05-provenance-enforcement.md` status line is conditional and closure-only. The ADR-0007 workflow path is conditional and QA-branch-only, with an owner-accepted ADR already in the push base. All other workflows, governance scripts, `project.godot`, bootstrap, export presets, prior P0-F03 fixtures and production feature code are outside the proposed implementation paths. Budget one runner, two fixtures, one scene, and zero libraries, production nodes or gameplay dependencies.

## 5. Runner and data ownership

The standalone SceneTree owns test selection, fixture lifecycle, assertion collection, summary and exit. A reusable fixture convention instantiates the test scene, supplies an explicit integer seed, steps a bounded scenario, reports observations and frees the instance before runner exit. The primitive scene owns its own state. Reuse P0-F03's local RNG convention and `20261202` for the default fixture. This lets later tests reuse deterministic setup without a general framework. A fixture failure names the case, expectation and observation. The runner emits one `AR_TEST_SUMMARY` line on stdout containing overall status, passed and failed totals, and the per-fixture results. Stable fixture IDs are `deterministic_smoke` and `intentional_failure`. The totals must match those results, and the negative proof identifies `intentional_failure_sentinel` as the sole assertion failure. Exit 0 only when the selected suite ran and all cases passed. Return nonzero for a failed assertion, missing fixture or malformed result.

Proposed negative switch `AR_TEST_INCLUDE_FAILURE=1` applies only to the runner. This lets the existing Python wrapper exercise failure on the exact same Git tree. The default path selects the passing fixture only. The branch-only positive job proves exit 0 and a valid PASS summary. Both jobs require successful governance, regression and Godot editor import stages on the same invocation. The negative job proves exit 1 at the runner stage and verifies the PASS of the default fixture and the single deliberate assertion failure before forwarding the exit. Setup errors, unexpected import errors, missing results and unrelated test failures invalidate the proof. Both retain evidence.

## 6. Proof matrix

| Case | Layer | Setup and action | Expected result | Evidence |
| --- | --- | --- | --- | --- |
| P0-F04-T01 | B/F | Run `python scripts/run_checks.py --all --require-godot` on the pinned engine without the opt-in switch. | Wrapper exit 0 and one valid JSON summary with only the passing fixture. | Test report with stdout, parsed summary and exit. |
| P0-F04-T02 | B/F | Run the same command with `AR_TEST_INCLUDE_FAILURE=1` for this process only. | Prior wrapper stages pass, default fixture passes, only the named intentional assertion fails, and the runner stage and wrapper exit 1. | Test report with stage markers, parsed summary and exit. |
| P0-F04-T03 | B/F | Use a disposable candidate copy with the default scene fixture missing. Then repeat the normal command from the unchanged candidate in a new process with the switch absent. | Missing fixture is diagnosed as nonzero and cannot be counted as the intentional assertion. Restored default exits 0 without the intentional fixture. | Test report identifies the controlled copy, diagnostic and both exits. |
| P0-F04-T04 | C/D | Run the default canonical wrapper from T01 twice in fresh processes with seed `20261202`. | Matching fixture results, verified scene cleanup and bounded exit in both runs. | Test report with stable outputs and cleanup assertion. |
| P0-F04-T05 | F | Authorized QA jobs pin the same reachable product SHA, after real QA range validation under ADR-0007. | Default job success and intentional job failure with exact proof. Product delivery checks are separate. | Test report with product SHA, validated QA range, job URLs, version, summaries and exits. |
| P0-F04-T06 | A/F | Run staged or range governance as applicable, the pinned P0-F02 startup and P0-F03 validator commands below, and audit paths and provenance. | Canonical checks, both bootstrap markers, P0-F03 T01–T07 and scope review are green. | Test and review reports with commands, markers and scope audit. |

Before code, set `GODOT_BIN` explicitly to the standard console executable from the SHA-512-verified official `Godot_v4.7.2-stable_win64.exe.zip` and confirm `--version` prints `4.7.2.stable.official.ed1daf0bf`. On Windows use:

```powershell
& $env:GODOT_BIN --headless --path . -- --smoke-test
& $env:GODOT_BIN --headless --path . --script res://tests/p0_f03/validate_conventions.gd
```

Expect exit 0, both `ASH_REQUIEM_BOOTSTRAP_READY` and `ASH_REQUIEM_BOOTSTRAP_FRAME_READY` in the first, and `AR_P0_F03_AUTOMATED_SUMMARY PASS cases=7` in the second. The wrapper's editor import stage does not replace the standalone bounded bootstrap. The fault injection in T03 belongs only in a disposable local copy, outside QA and the delivered candidate.

## 7. Operational validation and review

Reproduce the default, intentional-failure and restored-default invocations at a shell on the pinned engine. Inspect the JSON and confirm the recorded exit applies to the wrapper. Inspect the two CI job conclusions and log markers. Use separate processes and apply the negative switch only to the negative invocation. Record SHA, environment, exact invocations, exits, summary and job URLs in `docs/evidence/P0-F04/operational-smoke-report.md`. Gameplay playtest is inapplicable to this tooling feature. Shell reproduction and hosted proof remain mandatory. Review fixture/reset behavior and confirm the runner has no production dependency.

## 8. Implementation order and rollback

After READY, implement the passing path through the existing wrapper, add the failing fixture, freeze the candidate, publish the validation ref, then run the local and hosted proof matrix. The deterministic scene uses bounded fixture steps with a local RNG, independent of render pacing. Direct fixture commands must terminate within 30 seconds on the reference setup. QA jobs have a 10-minute wall-clock timeout. Any timeout invalidates that proof. All original project-owned fixtures live under the test tree and have no production scene dependency. Export configuration and packaging stay outside this feature.

Before delivery, abandon or repair the candidate as a single scoped package and rerun P0-F02/P0-F03. Required PR CI failure stops merge. If required CI fails after a PASS packet was published, record the invalidated claim, stop dependent work, and obtain recovery under the canonical governance process. The current validator does not permit a literal PASS-to-FIXING transition. Retain the QA evidence and use a prior accepted authorization if protected cleanup is required.

## 9. Definition of Done

Both dependencies pass, all six cases pass, CI proves both conclusions on the frozen candidate, operational reproduction succeeds, the normal suite excludes the intentional failure, and the documented scope/provenance/architecture audit and independent review close all blockers and major findings. Record candidate-bound proof in `docs/evidence/P0-F04/test-report.md`, `docs/evidence/P0-F04/operational-smoke-report.md` and `docs/evidence/P0-F04/review-report.md`. Complete the gate and the closure-only P0-F05 handoff.

The expected red QA run is evidence for T05. The gate's `remote_ci` tracks required Governance delivery checks on the product PR and `main`, using `PENDING_AT_PUSH` only while the required delivery runs await verification. A harness-only change does not trigger the path-filtered Bootstrap workflow on push. T06 uses the pinned local bootstrap and convention regression commands above.

## 10. Completion and handoff

- **Product candidate:** `363bc903c85b7ab715263e7f304b8292be850b19`
- **QA workflow revision:** `ddb067e29638457cb481d91017bdf9cea017d689`
- [Test evidence](../evidence/P0-F04/test-report.md)
- [Operational evidence](../evidence/P0-F04/operational-smoke-report.md)
- [Scope, review and DoD](../evidence/P0-F04/review-report.md)

The owner-approved implementation was tested through the existing Python wrapper. P0-F04 ran the complete local matrix and both verified outcomes in isolated hosted QA. The closure snapshots the exact product candidate and hands P0-F05 to planning as BLOCKED. Verify required Governance on the delivery PR and main, then complete P0-F05's readiness packet before implementation.
