# ADR-0022 — Authorize P1-F02 targeting spike delivery

- **Status:** ACCEPTED
- **Date:** 2026-12-05
- **Owner/authority:** Repository owner
- **Feature/phase:** P1-F02 / P1
- **Authorization kind:** feature
- **Authorized feature:** P1-F02
- **Authorized paths:** `docs/PROJECT_STATUS.json`; `docs/asset_manifest.csv`

## Context

Main `8fa7a928e665250783d39bbb439f51630abd7d7a` hands off P1-F02 as BLOCKED. P1-F01 is PASS, PR #26 is merged and both required main checks pass. The ash-governance procedure requires prior-base authority for gameplay and status. The validator checks legal status transitions and provenance records. There is no accepted P1-F02 feature grant.

## Proposed decision

Authorize the disposable targeting-intent spike described in the P1-F02 Stage A spec. Publish this accepted grant separately on main and verify both workflows before READY changes. Allow status changes for P1-F02 readiness, evidence and final PASS, the matching P1 phase note, and the P1-F05 BLOCKED planning handoff. Allow only four original provenance rows for the scoped scene, rules, controller and probe in the manifest. The scope of this owner decision includes the matching P1-F05 spec stub at P1-F02 completion, with no synthesis or implementation.

The grant authorizes a comparison and approves P1-F02's T09 proof method: declare intent before scripted native keyboard and Godot joypad events, record matched rendered sequences in counterbalanced order, and require independent visual review of the synchronized output using the four spec criteria. This provides repeatable native player-intent observations for the comparison. Physical-device ergonomics and player preference remain outside the evidence claim. An inconclusive review blocks completion. Numerical values and policies in the Stage A spec are experimental hypotheses. Use the measured results to prepare a separate targeting ADR for owner acceptance before PASS. Production behavior remains subject to its own feature and authority.

The final status commit changes the active feature to P1-F05. This ADR covers that single BLOCKED planning handoff as part of P1-F02 completion. After the trials on the local experimental SHA/tree, submit the separate evidence-backed targeting ADR for owner acceptance. Publish that owner-accepted ADR separately on main and verify both workflows before rebasing the product commits onto that main. Freeze the rebased product SHA/tree, rerun T01–T10 and obtain a fresh independent review. The test, playtest, scope and implementation review reports bind the rebased product, and the release check audits the final PR head across product and evidence/status commits.

## Alternatives and tradeoffs

A published narrow grant makes the next READY and provenance edits independently verifiable. Broad authorization would extend beyond the named status and provenance files and the reviewed disposable spike. Skipping manifest or status would fail governance and readiness. Use the authorized scope through P1-F02 delivery only. CI protection, test burden, existing dependencies, prior evidence and the governance validator remain as established.

## Verification and rollback

Validate the accepted publication, then rerun Stage A on the real prior base. Run P1-F02-T01–T10, native rendered input, independent review, separate evidence-backed targeting decision and exact PR/main workflows. A delivered rollback requires a separate prior-base status/manifest grant, removal of the spike and its manifest entries, a receipt preserving prior evidence, P1-F02 state correction and a blocked successor handoff. Supersede this ADR if the approved boundary changes.

## Owner decision

- Decision: ACCEPTED
- Accepted by: Repository owner, `rua-den`
- Date: 2026-12-05 ICT
- Commit/reference: In the P1-F02 Codex session, the owner explicitly approved ADR-0022 at reviewed proposal `4721de320f99ac96ebb850bb63f74864fc20d36b`, ADR blob `10e3c2fcf7831904d06a5f049d069e026953a03d`, and authorized its standalone main publication, required CI, scoped implementation and conditional final merge.
