# P0-F01 — Governance and goal lock

- **Phase:** P0
- **Status:** REVIEW
- **Owner/builder:** OpenAI GPT-5.6 Pro
- **Reviewer:** two clean-context review passes plus owner decision
- **Dependencies:** none
- **Referenced ADRs:** ADR-0001, ADR-0002, ADR-0003, ADR-0004
- **Gate evidence:** `docs/evidence/P0-F01/gate.json`
- **Last updated:** 2026-12-02

## Outcome

A clean checkout tells any human, Claude, Codex, or other agent what the game is, what may be worked on, when code may start, how scope is constrained, what proof is required, and what the next legal action is—without chat history.

## Scope Contract

### In scope

- Product/gameplay contracts, roadmap, catalog, architecture boundaries.
- DoR, scope, DoD, execution, test, review, and handoff workflows.
- Claude/Codex instructions.
- Machine-readable status and feature gate.
- Validator, regression tests, hooks, CI range validation, commit policy.
- Conservative third-party policy, empty ledgers, and research-only provenance records.
- Templates and evidence needed to operate the workflow.

### Allowed paths

`README.md`, `AGENTS.md`, `CLAUDE.md`, `.github/**`, `.githooks/**`, `docs/**`, `scripts/**`, and `THIRD_PARTY_NOTICES.md`.

### Forbidden

`project.godot`, `bootstrap/**`, `game/**`, `spikes/**`, assets, plugins, player/input/camera/combat/enemy/animation/UI/audio/style/soul implementation.

### P0-F05 boundary

P0-F01 creates the conservative policy/skeleton needed before files enter. P0-F05 later hardens the policy against the actual Godot tree, imported source, notices, fixtures, and local/CI unknown-file rejection. P0-F01 does not complete P0-F05.

## Definition of Ready

Bootstrap exception: owner approved the Combat Lab and documentation-only scope before the final DoR system existed. Retrospective readiness review is recorded in `readiness-review.md` with zero blockers/majors.

## Stable governance test IDs

| ID | Requirement |
|---|---|
| P0-F01-T01 | Goal, IDs, dependencies, active feature, and status/spec consistency |
| P0-F01-T02 | READY requires a valid readiness gate and planned spec test IDs |
| P0-F01-T03 | PASS gate rejects missing tests, failed review, open findings, or incomplete DoD |
| P0-F01-T04 | Batched PASS transition succeeds only with a valid completion gate |
| P0-F01-T05 | Current canonical/enforcement files are required and protected |
| P0-F01-T06 | Post-bootstrap protected changes require base-preexisting authorization; accepted ADRs are immutable |
| P0-F01-T07 | Remote push range validates each commit and commit subject |
| P0-F01-T08 | Provenance, deletion, malformed status, and production-to-spike bypasses are rejected |

## Definition of Done

- [x] Goal/non-goals, gameplay identity, eight phases, and 55 stable feature IDs exist.
- [x] DoR, Scope Contract, DoD, candidate freeze, review, and batched delivery are defined.
- [x] Agent instructions are synchronized; Codex project instruction is under 8,000 characters.
- [x] Machine gate validates readiness/completion verdicts, test IDs, candidate identity, scope/review/DoD markers, and finding counts.
- [x] Batched completion no longer requires fake state commits.
- [x] Canonical docs/scripts/hooks/CI/templates are required/protected.
- [x] Same-push ADR self-authorization is blocked after bootstrap; accepted ADRs are immutable.
- [x] Remote range validates commit subjects and every commit’s state/policy.
- [x] P0-F01/P0-F05 provenance ownership is explicit.
- [x] No Godot/gameplay file is introduced.
- [ ] Final candidate test report identifies the candidate and all required IDs pass.
- [ ] Two clean-context reviews have zero open BLOCKER/MAJOR.
- [ ] Remote CI for the delivered range succeeds.
- [ ] Gate/evidence/status are synchronized for owner decision.

## Exact next action

Freeze the governance candidate, create evidence tied to its SHA, push candidate plus evidence once, verify remote CI, conduct two clean-context reviews, and report to the owner. Do not start P0-F02 implementation.
