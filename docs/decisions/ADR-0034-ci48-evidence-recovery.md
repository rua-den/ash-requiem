# ADR-0034 — Evidence recovery for CI incident #48

- **Status:** ACCEPTED
- **Date:** 2026-12-08 ICT
- **Owner/authority:** repository owner
- **Feature/phase:** governance recovery during P3-F02
- **Planning base:** `70c446f1dd0a18dd4ce3e6662aa87e81824c7694`
- **Incident:** [#48](https://github.com/rua-den/ash-requiem/issues/48)
- Decision: ACCEPTED

## Context

The ADR-0032 candidate and integrated commit are both `b08debfa0ff590c81755bf841f55af72d377ef0e`, tree `78395ab59611e338502d8bf31839c72de9d5f3cf`, with sole parent `58e5c12bff3c0a54d55de58e3861fb048f253604`. The integration was a direct push. The required [Governance run](https://github.com/rua-den/ash-requiem/actions/runs/47879909606) and [Runtime and Windows run](https://github.com/rua-den/ash-requiem/actions/runs/47879909303) failed range authorization with “missing or ambiguous single-use PR; source must never be reused.” The Windows export and launch job passed in the latter run. The subsequent main push of the ADR-0033 proposal passed its own range.

The failure arose in delivery authorization and persists in the historical record. [ADR-0033](ADR-0033-adr-0032-out-of-gate-integration.md) is a proposal and supplies no authority or incident clearance. ADR-0015 §6 governed the opening of #48 and continues to govern its closure.

## Proposed decision

Use an evidence-changing recovery under ADR-0015 §6. Retain all Git objects and original CI conclusions. On publication, retire the original ADR-0032 delivery source `refs/heads/codex/governance-parallel-lanes-impl`. Prohibit updating it, opening a PR from it or reusing its grant. Retaining the remote ref at the failed integration SHA is permitted as a historical pointer. Authorize one evidence-only PR in `rua-den/ash-requiem` (repository ID `1479629739`) from the unused branch `refs/heads/codex/ci48-evidence-recovery` into `refs/heads/main`. The only candidate path is a new file at `docs/evidence/maintenance/ci48-evidence-recovery.md`. Use the ordinary evidence path and its existing CI. This decision grants no protected edits, validator or workflow edits, status or gate changes, gameplay changes, retroactive approval of the original push, or general exception to future maintenance delivery.

### Publication and candidate

1. Independently review the exact proposal and disposable validation rehearsal. Obtain explicit owner acceptance of that exact proposal. Publish the accepted ADR as the sole change in a direct child of the planning base. Record the publication commit and ADR blob in #48 and verify both required main workflows. If main moves before publication, recheck the planning base and obtain renewed approval.
2. Before publication and again before freezing the candidate, record both source refs and their live SHA or verified absence, all-state same-repository PR history for both refs, and the existing ADR-0032 and #48 CI and receipt records. Require the retired source to be absent or unchanged at `b08debfa0ff590c81755bf841f55af72d377ef0e`, with no associated PR, reuse or valid delivery receipt. Require the proposed recovery source and any prior recovery PR or receipt to be absent before creating the branch. Freeze one evidence-only commit directly on the accepted publication commit. Record the candidate SHA, parent, tree, report blob and exact additive diff in #48 and the PR. Verify that protected and gameplay files are byte-identical to the accepted publication.
3. The report reconstructs the original base, candidate, integration, 17-path scope and original PR omission. Include raw failure links, the later green run boundary, before-and-after protected path audit, and the check results below. State precisely which release steps and attestations were absent and preserve the two failed conclusions.

### Review, tests and clearance

4. Independently audit the original 17-path diff against ADR-0032 and its invariants. Verify the original base/parent/tree and compare the original product bytes to the evidence-only recovery candidate. Run `python scripts/validate_project.py --all` and `python scripts/run_checks.py --all --require-godot` on the frozen recovery candidate. Reproduce the lane and claim regressions, and verify actual Windows export and launch CI. Any substantive defect or need for code changes stops this route and requires a new scoped recovery decision.
5. Require a separate clean-context reviewer who did not author the recovery candidate. Preserve the genuine independent session URI or a complete, reviewable transcript, with a SHA-256 digest of the complete review output. Record reviewer identity, review mode, tool/model or human review environment, and review times. Bind the verdict and its zero open BLOCKER/MAJOR findings to #48, the repository ID, PR number, accepted ADR path and blob, base, head, tree and report blob. If the owner relays the review, label the relay and link the actual independent artifact. The authenticated owner inspects the artifact and separately approves the exact candidate in an attributable record binding the same identities, review record ID and digest. Keep both records unedited and in chronological order. Both required PR workflows must pass in attempts started after the review and owner approval. Before merge, recheck the independent artifact digest, review and approval records, both source refs and their all-state PR histories, prior receipts, live base/head and the exact diff.
6. Preserve the reviewed commit as the second merge parent and verify the integrated tree. Require both main push workflows on the integration SHA. Record the original failures, exact candidate and integration identity, ADR and report blobs, review and approval records, PR and main run links, verified tree and independent recovery verdict in #48. The owner separately accepts the integration receipt and closes the issue or explicitly delegates closure.

### Scope, expiry and dependency state

The authorization expires at the first integration of this recovery PR, on a change to the approved recovery base, or upon detecting movement or reuse of the retired source, any previous or additional PR from either source, or a conflicting receipt. The one authorized recovery PR is the sole permitted PR from the new source. A candidate change invalidates existing review and approval. Missing evidence, failed checks or a missing owner clearance keep #48 open. P3-F02 remains tracked READY with its gate intact. Ordinary P3 starts and releases remain paused, including P3-F02 and its dependency closure through P3-F08 and phases P4–P7. On valid clearance, P3-F02 may resume its existing scope and must satisfy its own T01–T05 and release checks.

## Proposal validation

Before owner acceptance, rehearse the ADR publication, single-file evidence candidate, synthetic merge and push shapes in a disposable repository using the current validator. Exercise denial for protected edits, edits to accepted ADRs, a changed planning base and stale or forced events. Separately exercise the release checks for old-source movement or a PR, prior use of the new source, a conflicting receipt, and mismatched review artifact identity or digest. Verify the exact path separately from ordinary documentation CI. Preserve actual results and obtain independent review before publication.

## Owner acceptance

- Accepted by: Repository owner `rua-den` in the ASH REQUIEM Codex chat.
- Date: 2026-12-08 ICT
- Commit/reference: Reviewed proposal `eea357c41ad15fa55fc06ed9eccacea1888d929a`, blob `fb342f7566f90a68cb70a2bdfb3eaf1f884054f8`, and [owner decision relayed in #48](https://github.com/rua-den/ash-requiem/issues/48#issuecomment-7504583158).

Proposal review, acceptance of the recovery authority, exact-candidate approval and final incident clearance are separate records.
