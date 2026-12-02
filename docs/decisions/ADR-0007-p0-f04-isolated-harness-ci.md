# ADR-0007 — Authorize isolated CI proof for the P0-F04 test harness

- **Status:** ACCEPTED
- **Date:** 2026-12-02
- **Owner/authority:** repository owner
- **Feature/phase:** P0-F04 / P0
- **Authorized feature:** P0-F04
- **Authorized paths:** `.github/workflows/p0-f04-harness-qa.yml`
- **Supersedes:** none
- **Superseded by:** none

## Context

P0-F04 must prove that CI observes both a passing suite and a deliberate assertion failure. At baseline `e7222c41ea67df21cc368b943e6b582f7cb6d5f8`, Governance runs `run_checks.py --governance-only` and Bootstrap Smoke runs import, startup and export. The old Milo QA workflow pins P0-F03. The existing GitHub workflows cannot furnish P0-F04 test-runner results on the same candidate without changes. The validator protects `.github/workflows/**`, and ADR-0005 applies only to the P0-F02 workflow. See the [draft readiness review](../evidence/P0-F04/readiness-review.md).

## Options considered

- **Dedicated branch-only GitHub Actions workflow.** Uses the working hosted QA pattern and keeps the expected red run separate from the product PR. Requires one exact-path authorization and a publisher with permission to write workflows.
- **Extend a permanent workflow.** Starts permanent CI work assigned to P0-F06 and brings an intentional red job into a workflow used for delivery. Declined.
- **Use local results or the old QA run.** The results would provide no hosted evidence for a P0-F04 candidate. Declined.

A push trigger can run a branch-only workflow. Manual dispatch would require the workflow file to exist on the default branch. [GitHub Actions trigger rules](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#workflow_dispatch)

## Decision

Authorize a single push-triggered workflow on the exact branch `qa/p0-f04-harness`. The workflow belongs only on the QA branch. It never enters the P0-F04 delivery commit, a product PR or `main`. Publish from a workflow-write credential that can trigger Actions on push. Use a read-only Actions job token inside the jobs, official GitHub actions, and the repository's canonical check command. Verify the official `Godot_v4.7.2-stable_linux.x86_64.zip` against `SHA512-SUMS.txt` and confirm `4.7.2.stable.official.ed1daf0bf` before executing the wrapper.

Use two independent jobs on `ubuntu-latest`, each pinned to the same full, frozen P0-F04 **product** commit. Each job verifies the checkout SHA, runs `python scripts/run_checks.py --all --require-godot` with the verified engine, and retains the exact command, engine version, stdout/stderr, parsed summary, wrapper exit code and job URL. The jobs record both the product SHA and the separate QA workflow revision. On both jobs require the wrapper's governance validation, governance regression tests, and Godot editor import stages to pass in the same invocation. Inspect the captured stage logs for unexpected Godot errors.

| QA job | Fixture selection | Required outcome |
| --- | --- | --- |
| Default suite | Negative switch absent | Wrapper exits 0, its runner stage passes, one valid PASS summary lists only the passing default fixture, and GitHub concludes success. |
| Intentional failure | Step-local `AR_TEST_INCLUDE_FAILURE=1` | Wrapper exits 1 and reports failure at the runner stage. One valid FAIL summary lists exactly the default fixture as PASS and the intentional fixture as FAIL with the documented deliberate assertion as its sole failure. GitHub concludes failure after the original exit is propagated. |

The negative job emits an explicit verification marker only after verifying the checkout, required prior-stage PASS markers, runner-stage failure, exact JSON case set and assertions, and wrapper exit. The built-in job token is for job access, not for the push that starts the run. A setup, import, timeout or unrelated assertion failure does not satisfy the negative case. Both jobs retain evidence even if a command fails. Keep the job failure visible and use separate jobs so the negative result cannot cancel the positive test. The aggregate QA run can be red by design. Product PR and `main` delivery checks still require success.

## Scope and delivery

- The permission applies only to the single workflow path on the QA branch under active P0-F04. It covers no protected edit on `main` and no changes to existing workflows, checks, branch rules, tokens, engine, assets, game code or protected documentation.
- Record owner acceptance and the reviewed READY packet in a docs-only base delivery. Seed the remote QA branch directly at that accepted `main` commit, before adding any workflow. Verify the remote ref and exact prior-base ADR. Keep a publisher with workflow-write access whose pushes trigger Actions. General repository push permission alone does not establish workflow-write access.
- After READY, implement within the feature scope and freeze the candidate. An authorized product-ref publisher makes the frozen code candidate reachable on `codex/p0-f04-candidate` for validation. Confirm the branch's remote tip is the exact full candidate SHA before publishing a QA update that pins it. Only the completed code and evidence package enters `main`. Keep workflow commits on the separate QA history.
- Fetch the actual remote QA tip, review the full candidate update against it, require a fast-forward and a diff restricted to the single authorized workflow path, and run `python scripts/validate_project.py --base-ref <actual-remote-qa-tip>` on the QA head before pushing. Record both SHAs and the result. A moved ref requires a fresh check. A change to the product candidate invalidates both hosted job results. Publish the new candidate, verify its remote SHA, update the QA pin in a fast-forward, and rerun both jobs.
- Use hosted proof only for the pinned candidate. Publish product evidence and verify the normal required Governance CI on the PR and `main` separately.
- The proposed P0-F05 handoff changes the required spec status line and project status with the gated P0-F04 PASS. It lies outside this ADR authorization.

## Validation and rollback

Validate every QA range against its actual remote before SHA. The hosted canonical command checks the product checkout. It does not replace validation of the QA workflow revision. Retain that range result, the job IDs, and the summaries for both verified conclusions. A red product check or unverified negative cause blocks closure. If this isolated path stops working, retain existing evidence, stop using the QA workflow and obtain a replacement decision before changing the proof route. Any protected cleanup follows the same base-authorization rule. Permanent CI design remains in P0-F06.

## Owner acceptance

- Decision: ACCEPTED
- Accepted by: repository owner (GitHub `rua-den`)
- Date: 2026-12-02 ICT
- Reference: Explicit owner approval of ADR-0007 in the 2026-12-02 P0-F04 readiness session, following independent review of draft `4264e94`. The owner designated `rua-den` to publish the QA branch and requested a push-trigger preflight before READY.
