# ADR-0017 — Single-owner evidence recovery for incident #22

- **Status:** ACCEPTED
- **Date:** 2026-12-05 ICT
- **Owner/authority:** repository owner
- **Feature/phase:** administrative recovery during P1-F03
- **Supersedes:** For the single evidence-only PR for incident #22, replaces ADR-0016's delivery route and the distinct-account GitHub APPROVED review and maintenance-receipt requirements it imports from ADR-0015 §7. The alternative in this ADR requires independent AI review, a separate owner attestation and an integration receipt. ADR-0016's acceptance requirements and ADR-0015 §6's CI recovery and clearance requirements continue to apply.
- **Planning base:** `cc104c0f6159095ad0f7eefeff98d4634a6c4ae0`

## Context

PR #21 integrated product candidate `c37869ff5383b049ad83e362c26213bf04246f19` as `034bbb5372bf98932186082d9476a7649db06e11`. Both required main workflows denied the missing pre-merge attestations. The original logs and failed integration remain the incident record. The repository owner has no separate GitHub reviewer available. [Incident #22](https://github.com/rua-den/ash-requiem/issues/22) · [ADR-0016](ADR-0016-pr21-evidence-recovery.md)

PR #19 used an independent AI Advisor session and a separate authenticated owner attestation. Its checker exception is bound to the consumed ADR-0013/0014 grant and PR #19. Applying that checker exception to #22 would require a protected code change. [PR #19 owner decision](https://github.com/rua-den/ash-requiem/pull/19#issuecomment-7374257365) · [PR #19 receipt](https://github.com/rua-den/ash-requiem/pull/19#issuecomment-7383653579)

## Decision and exact scope

Authorize one evidence-only recovery PR in repository `rua-den/ash-requiem` (ID `1479629739`) from the unused same-repository branch `codex/pr21-single-owner-recovery` into `main`. The candidate must be one direct child of the separately published accepted ADR and must add exactly `docs/evidence/maintenance/pr21-single-owner-recovery.md`. The file records the original 35-path delivery, complete acceptance evidence, and stable references to the original incident. The issue and PR carry the review and owner records added after freeze.

The current validator treats the new file as ordinary evidence documentation. It continues to check history, file policy, provenance and project state. This ADR supplies operational authority for this one delivery after owner acceptance. Its review, attestation, exact-file, branch lifetime and reuse checks are performed separately by the independent reviewer, owner and release operator. The existing maintenance validator still requires distinct GitHub accounts for maintenance grants. This decision grants no protected-file changes, changes to the previous 35 paths, validator or workflow changes, status or gate changes, or gameplay work.

Publication permanently retires the unused ADR-0016 delivery authority for #22. Record retirement of `codex/pr21-recovery-evidence` in the incident and verify that no PR or receipt consumed that grant. The validator can still recognize the historical grant at its original base. Any attempt to deliver through that grant after retirement is unauthorized even if its checks are green.

## Publication, evidence and review

1. Independently review the exact proposed ADR and its validator rehearsal. Record explicit owner acceptance of the proposed commit in a GitHub discussion. Publish the accepted ADR as the only change in a direct child of the planning base. Record its commit and blob in #22 and verify both required push workflows. If the planning base moves before publication or the publication commit stops being the recovery base, obtain fresh authority before proceeding.
2. Complete the proof carried forward from ADR-0016, including the original 35-path scope audit and four follow-up fixes, S01–S12, locked runtime and Windows checks, archive parity, and native Skill tests on Codex, Claude Code and an eligible ChatGPT workspace. Reuse existing raw evidence only after checking its original identity, output and equivalence. Keep client misses visible. A missing workspace, unresolved acceptance item or fix that changes the authorized file set keeps the incident open. A change to the proof burden requires a separate owner decision before implementation.
3. Verify the named branch is unused by checking the live ref and all-state PR history. Create it from the accepted ADR publication commit. Freeze the single report commit. Verify the same-repository source and destination, the sole parent, the exact changed path and addition, the candidate tree, the original product paths and bytes, and the unchanged validator/workflows. Record the actual base/head/tree, the report's Git blob ID, a link to the report at the frozen commit, and raw evidence links in #22 and the recovery PR.
4. Start a clean AI Advisor session with the frozen repository refs and evidence. The reviewer must be separate from the builder, read the original and recovery diffs and raw evidence, reproduce applicable tests and publish a complete verdict with zero open BLOCKER/MAJOR before approval. Preserve the genuine session URI or a complete, reviewable transcript, with digest, tool/model and timing. The review record must bind the incident, repository ID, PR number, accepted ADR path and blob, base, head, tree and report blob. If the review is relayed through the owner account, label the relay, link the actual independent output, and record its SHA-256. A GitHub comment can carry the review. The separate session and preserved output establish the review's provenance.
5. The owner inspects the exact diff, independent output and public review record and separately approves that exact candidate in an attributable, unedited GitHub comment. If an operator relays this approval, record the owner's explicit instruction and its source verbatim. Bind the approval to the incident, repository, PR, ADR blob, base, head, tree, review ID and body digest. Confirm live comment authorship, the authenticated owner ID `26972759` and owner association, creation/update timestamps, matching body hash and chronology. Where available, check GraphQL edit history for both comments. If the evidence is ambiguous or changes, gather a fresh review and fresh owner approval. Require successful attempts of both actual PR workflows started after both records exist. Check Governance on the synthetic merge and runtime on the exact PR head. Immediately before merge, recheck live refs, review and owner records, independent artifact digests and the single-file diff. Use the merge method that preserves the reviewed commit as the second parent and the exact candidate tree.
6. Verify live main SHA, both parents and tree after merge, and both required main workflows on that exact SHA. Append an integration receipt to #22 with review and approval links and digests, original failure runs, authorization blob, report blob and its commit-pinned link, pre- and post-merge run links, dependency closure and independent recovery verdict. This receipt is an operational record. The existing ordinary documentation CI path does not emit a maintenance authorization receipt. The owner separately accepts this integration receipt and closes #22 or explicitly delegates closure. Keep original failure records intact. Later edits cannot replace the report blob cited by the receipt. Any correction to accepted recovery evidence requires a new recovery decision.

## Stop conditions and expiry

The authority is spent by the first integration of the authorized recovery PR. Any previous/future use of the named source, unexpected path, stale approval, edited or unverifiable review/owner record, missing mandatory evidence, failing CI, or unverified integration keeps #22 open. Candidate edits invalidate the exact-SHA review and approval. Before merge, verify one live PR for the source across all states and the absence of any previous recovery receipt or merge consuming this decision. Do not widen the change after a failed check.

Preserve the tracked product state. P1-F03 is READY on main and operationally blocked during the incident. After valid clearance, resume #16 under its disposable spike scope. Reconcile the manifest, fix and retest T05/T07, satisfy the 30/60/120 FPS matrix, manual playtest and T11, and obtain the feature's owner-accepted gameplay decision and required review/CI before merge. The single-owner mechanism applies only to this recovery.

## Validation plan

Before owner acceptance, rehearse the publication, one-file candidate, synthetic merge and push shapes with the current validator in a disposable repository. Use explicit simulated event files for hosted shapes. Test refusal for protected edits, edits to an accepted ADR, stale or forced event ranges and an attempted use of the named ADR-0016 maintenance route. Log which checks are automated and which require the reviewer and release operator. The rehearsal proves compatibility of this shape with the existing validator. The real review, owner approval and required CI must still run on the eventual candidate.

## Owner acceptance

- Decision: ACCEPTED
- Accepted by: repository owner `rua-den` (GitHub User ID 26972759), explicit acceptance recorded on behalf of the owner.
- Date: 2026-12-05 ICT
- Commit/reference: [owner decision in PR #24](https://github.com/rua-den/ash-requiem/pull/24#issuecomment-7437442579), proposal `6ec6cf3550e40e7ca57d16a6d043645a44fa9ab4`.
- Notes: One evidence-only recovery delivery for #22. Exact-candidate approval and incident clearance are separate decisions.
