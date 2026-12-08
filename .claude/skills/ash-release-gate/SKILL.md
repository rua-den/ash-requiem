---
name: ash-release-gate
description: "Determine ASH REQUIEM release eligibility, exact owner/reviewer attestations, required PR and main CI, integration receipt, one-use grant consumption and CI recovery. Use before merging or declaring PASS and after integration, including quarantine clearance. Do not bypass gates, merge unapproved work or use stale evidence."
---

# Ash Release Gate

## When to use

Use for release decision, owner attestation, authorized merge, post-integration verification, or failed required CI recovery. Use after independent review; not for code fixes or replacing missing test evidence.

## Required inputs and tools

Need verified candidate and full diff, independent review record, owner authorization, real required CI jobs/logs, actual PR and main refs, accepted prior-base grant and remote issue history. Read `repo:docs/GOVERNANCE_ENFORCEMENT.md`, `repo:docs/EXECUTION_PROTOCOL.md`, `repo:docs/FEATURE_WORKFLOW.md`, `repo:docs/decisions/ADR-0015-skill-system-delivery.md`. Use trusted read-only API/CLI for checks; writes/merge only when explicitly authorized. GraphQL read access is needed for the ADR-0015 operational review-integrity gate.

## Procedure

1. Re-run ash-governance discovery: all pages of open `AR-CI-QUARANTINE ` issues, required main CI since checkpoint, current PR CI and relevant closed receipts. If any unknown/open/invalid incident, stop ordinary release. Only the separately authorized recovery delivery may proceed under the pause.
2. Verify exact base/head/tree, complete paths, readiness, mandatory test/manual/native proof, independent PASS with zero open BLOCKER/MAJOR, DoD COMPLETE and owner authority. Recheck no stale evidence or consumed grant. A failed pre-merge attestation gate is unresolved, not automatically a code defect.
3. For maintenance use immutable grant path@blob, same repository, exact authorization base, unique lifetime source/PR, one atomic candidate and exact scope. The default human route requires an eligible distinct-account APPROVED PullRequestReview with `AR_INDEPENDENT_REVIEW`; reconcile its REST record to the authenticated GraphQL PullRequestReview node at attestation and immediately pre-merge (identity/body hash/commit/submittedAt, null lastEditedAt, false includesCreatedEdit, zero edits), then require the separate owner comment. An accepted new maintenance grant may explicitly opt into the exact `- **Authorized review mode:** solo-advisor` route. Solo has no PullRequestReview requirement: it requires two separate owner-authenticated REST IssueComments, `AR_ADVISOR_REVIEW` then `AR_OWNER_APPROVAL`, each reconciled to GraphQL IssueComment nodes with matching author/body/timestamps, null lastEditedAt, false includesCreatedEdit and zero `userContentEdits.totalCount`; markers bind exact grant/repository/PR/base/head/tree, reviewer, exact model `gpt-6.2-sol`, ordered UTC review timestamps, and the same artifact hash plus optional session. Every solo report must contain one `AR_ADVISOR_ARTIFACT_BEGIN`/final `AR_ADVISOR_ARTIFACT_END` block whose complete UTF-8 bytes match the artifact hash and contain Scope/Checks/Findings headings. Unknown, duplicate, historical or feature-grant uses are denied. ADR-0035 is the one-use bootstrap exception. PR #19's older single-owner record is not reusable. Do not manufacture review or owner approval.
4. Rerun actual required PR workflows after attestation; verify both exact product head and synthetic merge receipts and required PASS jobs. Immediately before merge repeat REST/GraphQL check and compare no-edit metadata, body hash, latest review, owner record and live refs. If changed, require newly submitted independent review, new owner attestation and CI. Do not merge on a green check alone.
5. Merge only if authorized and all gates pass; preserve reviewed commit and verify main parent/tree mapping. Check actual required main CI and receipts; record integration SHA, reviewed SHA, all run URLs and grant consumption. Do not declare completion before post-integration proof.
6. If integrated required CI fails or is unverifiable, open/maintain a single exact-SHA quarantine issue and link affected PR/commit, preserve original failure/run/attempt, blocked dependency closure and actor/date. Stop ordinary starts/releases; keep historical tracked PASS unchanged. For independently proven infrastructure-only cause, rerun all required workflows on the identical integrated SHA, retain cause and results, owner confirms receipt and closes incident. No empty push. If any tracked change required, fresh prior-base recovery ADR, frozen actual repair, independent review, owner, PR/main CI and dependency requalification before clearance. Missing evidence blocks. Follow ADR-0015 section 6, no global PASS reversal.

## Scope and stop conditions

Never approve or merge for owner without explicit authority, bypass missing review metadata, change permissions or hooks, edit accepted ADRs, use consumed grant or treat an issue closure alone as clearance. Do not change a historical PASS to FIXING automatically. An edited or superseded review needs a new attestation and fresh CI; an unavailable record blocks release.

## Validation and Definition of Done

Exact scope and identity, complete mandatory evidence, independent PASS, review integrity observations at both checkpoints, separate owner approval, actual post-attestation PR CI, exact merge and main CI receipt. Verify live source lifetime and no replay. CI recovery requires separately recorded owner clearance and every related gate/incident cleared.

## Deliverable and handoff

Record eligibility or named blocker, exact base/head/tree/PR, grant and review/owner IDs, raw review hash/metadata observation links, all required CI, merge SHA/receipt, quarantine issue and dependency closure where relevant. Send missing tests to QA, findings to builder, decision to owner, successful release to handoff. No silent completion.
