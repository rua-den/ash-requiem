# ADR-0016 — Requalify the skill delivery after PR #21

- **Status:** ACCEPTED
- **Date:** 2026-12-05 ICT
- **Owner/authority:** repository owner
- **Feature/phase:** administrative recovery during P1-F03
- **Supersedes:** none
- **Authorization kind:** maintenance
- **Authorized feature:** P1-F03
- **Authorized paths:** `docs/evidence/maintenance/pr21-recovery.md`
- **Authorized repository:** 1479629739
- **Authorized source ref:** refs/heads/codex/pr21-recovery-evidence
- **Authorized destination ref:** refs/heads/main
- **Authorization planning base:** 034bbb5372bf98932186082d9476a7649db06e11

## Incident and decision

PR #21 integrated candidate `c37869ff5383b049ad83e362c26213bf04246f19` on base `ab7dac833690c72c1437ee64aeff53aaa265f981`. The integration and candidate share tree `25bf79eef3fa44537944fb262407a46ee23591d9`. Both required main workflows rejected the missing distinct-account, exact-head attestations. Windows export and launch succeeded. The prior PR handoff also left native-client and Windows proof open. The current validator requires the original review and owner record to predate integration. [Incident #22](https://github.com/rua-den/ash-requiem/issues/22) · [Original review and evidence handoff](https://github.com/rua-den/ash-requiem/pull/21#issuecomment-7431430562)

Propose the evidence-changing recovery in ADR-0015 §6. The new delivery must independently qualify the integrated 35-path change, record its missing evidence, and obtain fresh approvals before its own merge. The original integration retains its failed run history. A repeat of the two original workflows cannot supply an earlier approval. Any finding that requires changing a tracked implementation or governance file requires a separately scoped decision. [Recovery policy](https://github.com/rua-den/ash-requiem/blob/034bbb5372bf98932186082d9476a7649db06e11/docs/decisions/ADR-0015-skill-system-delivery.md#6-decision-for-failed-required-ci-and-dependent-recovery-a05)

## Scope and affected state

Authorize one evidence report in one atomic candidate on the named fresh branch. It must link independently inspectable raw records and attribute tester, platform, tool versions, commands, results and tested object. Keep raw archives and large logs outside the Git tree. Publish the actual frozen evidence candidate, base and tree in issue #22 and on its PR so the report need not embed its own commit hash.

The operational block covers ordinary releases and starts across the repository. P0 and P1-F01 retain historical PASS. P1-F03 remains tracked READY on main, with P0-F04 PASS. P1-F04 and P1-F05 depend on P1-F03, and phases P2–P7 depend on subsequent phase gates. Recovery changes no feature or phase status. Issue #22 records the dependency requalification and clearance.

## Publication and verification

1. Independently review this proposal against the incident and current governance. Obtain explicit owner acceptance of the exact proposal. Publish the accepted ADR alone as a direct child of the stated planning base. Verify both required main workflows on that publication, then create the unused recovery source at the publication SHA.
2. Audit all 35 paths from the original PR base to candidate, original review findings, all S01–S12 requirements, historical compatibility and valid negative controls. Reproduce the final four review fixes on the unchanged product tree. Include an identity comparison between tested skill bytes and the recovery candidate.
3. Complete B01 for all six Skills on actual Codex, Claude Code and eligible ChatGPT workspace installations. Record client/version, installation and scan where applicable, invocation, intended and near-miss routing, exact-ref file fallback, outputs and archive hashes. Complete B02 with native Windows UTF-8 governance and the inherited-empty-Git-config fixture, two exports per platform and matching Linux/Windows SHA-256 values for all six archives. Verify bounded Godot bootstrap, deterministic smoke, seven convention cases and Windows export/launch on the locked Godot version. Credit historical results only with inspectable raw evidence, exact identity and verified equivalence. A missing client, failed case or unverified record keeps the incident open.
4. Freeze the report and append its actual base, head, tree, full diff and raw evidence links to the incident. An eligible independent reviewer on a distinct GitHub user account must inspect both the original changes and the evidence repair. Apply ADR-0015 §7.4 to the new grant and recovery PR, including the unedited exact-head approval, REST/GraphQL identity and edit-history checks, separate owner attestation, post-attestation CI on the exact head and synthetic merge, and immediate pre-merge recheck. Any candidate change restarts exact-head verification.
5. Verify the recovery merge preserves the reviewed commit and tree. Record both required main workflow successes and the authorization receipt, old/new identities, independent recovery verdict and dependency closure in #22. Obtain separate, attributable owner clearance to close the incident. Reconcile all open incidents before resuming #16 under its own readiness, manual playtest and decision gates.

## Expiry and failure handling

The grant expires on its first integrated use. A changed planning base before publication, reused source, out-of-scope fix, unverifiable original requirement, failed CI or missing eligible reviewer keeps the release blocked. A further repair or rollback requires a fresh prior-base decision. No earlier evidence, failed run or accepted decision may be rewritten.

## Owner acceptance

- Decision: ACCEPTED
- Accepted by: repository owner `rua-den` (GitHub User ID 26972759), explicit acceptance recorded on behalf of the owner.
- Date: 2026-12-05 ICT
- Commit/reference: [owner decision in PR #23](https://github.com/rua-den/ash-requiem/pull/23#issuecomment-7435092225), proposal `7fe676a3777a8c8e01727ac9792509d19c7ea46d`.
- Notes: One evidence report for incident #22 within the scope above. Recovery candidate approval and incident clearance are separate decisions.
