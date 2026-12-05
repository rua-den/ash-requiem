# ADR-0020 — PR #16 closure handoff to P1-F04 planning

- **Status:** ACCEPTED
- **Date:** 2026-12-05
- **Owner/authority:** Repository owner
- **Feature/phase:** P1-F03 closure / P1
- **Supersedes:** none

## Context

The existing validator requires `active_feature` to belong to the active phase and have an active status. A PASS feature cannot remain active. Every other unfinished P1 feature is currently PLANNED and lacks a spec. A validator-valid BLOCKED handoff needs a spec whose status matches and a recorded blocker. Genesis of a closure-only placeholder is outside P1-F03's original allowed paths.

P1-F04 is the direct dependent of P1-F03 in the catalog. The project previously used a matching BLOCKED planning handoff for P0-F03 and P0-F04 closure.

## Decision

Authorize one additional deliverable within the completed PR #16 package: `docs/features/P1-F04-issen-input-and-timing-spike.md`, a short BLOCKED planning record with the catalog dependency, catalog outcome, and pending readiness packet and review. Add this exact conditional path to the P1-F03 scope record.

In that same completion commit, set P1-F03 to PASS with its complete gate, set `active_feature` to `P1-F04`, and change P1-F04 from PLANNED to BLOCKED with the matching spec and explicit readiness blocker. Keep the phase IN_PROGRESS. This handoff operates only on the fully reviewed PR #16 completion package and carries planning authority only. P1-F04 starts implementation after its normal readiness and owner process.

## Validation and expiry

Record owner acceptance and publish the decision before using it. Run the existing complete, staged and range validators. The implementation reviewer must confirm that PR #16 adds only the exact handoff record beyond P1-F03's approved paths and that the status restriction remains in force. PR #16 remains blocked on its own review, T10 and CI. The authorization expires when PR #16 closes.

## Owner acceptance

- Decision: ACCEPTED
- Accepted/rejected by: Repository owner, rua-den
- Date: 2026-12-05 ICT
- Commit/reference: The repository owner confirmed the ADR-0020 handoff and authorized continuation in the PR #16 Codex task. Proposal SHA-256 a2db575ea7af477419003fdc864b3a91f0bf8bc8aab8845ef119f792ea56223f.
