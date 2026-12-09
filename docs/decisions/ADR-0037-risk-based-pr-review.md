# ADR-0037 — Require independent review by PR risk

- **Status:** ACCEPTED
- **Date:** 2026-12-09 ICT
- **Owner:** ASH REQUIEM repository owner

## Decision

Small, low-risk PRs can merge when required PR CI passes for the current head and base. The author checks the complete diff and summarizes its scope and verification in the PR description. That check is sufficient for review. A separate reviewer, review report and second approval cycle are optional for these PRs.

A small PR has one bounded purpose and an easily audited diff. Examples include ordinary documentation corrections, isolated test changes that preserve acceptance and coverage, and localized fixes that restore documented behavior without changing a shared or authoritative gameplay contract. Eligible Tier L presentation patches use this route with their existing replay and visual evidence checked by the author.

Independent review is required for substantial changes and any governance change. This includes new features, cross-system refactors, changes to authoritative combat behavior or shared contracts, and changes to protected files, ADRs, CI, acceptance rules or release controls. Classify by the effect of the full diff. If a PR mixes scopes or its risk is unclear, obtain independent review. A small diff can still carry substantial risk.

## Delivery

For a small PR, put the scope and verification in the PR description, check that all required GitHub checks succeeded for the exact delivery, then merge through the ordinary PR route. If the head or base changes, recheck scope and current CI. Verify required CI on the merged commit. Existing requirements for scope, tests and native evidence, feature readiness/completion records where applicable, and CI quarantine continue to apply. Where an eligible small PR needs a review field in an existing evidence format, use an explicitly labeled SELF-REVIEW with the actual evidence.

This decision updates the reviewer requirement in ADR-0032's Tier L rule and the repository's Review Protocol, Execution Protocol and release procedures to the extent they require an independent reviewer for an eligible small PR. Existing governance authorization and protected-delivery reviews still apply. This policy takes effect after this decision's independently reviewed PR is merged and its required main CI passes.

## Owner authorization

The repository owner directed this standing policy on 2026-12-09 ICT in the ASH REQUIEM Codex conversation: small PRs may merge on green CI, and independent review is required for substantial changes or governance.
