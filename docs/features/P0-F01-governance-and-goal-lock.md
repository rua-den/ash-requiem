# P0-F01 — Governance and goal lock

- **Phase:** P0
- **Status:** PASS
- **Owner/builder:** OpenAI GPT-5.6 Pro
- **Reviewer:** two clean-context review passes plus owner closure instruction
- **Dependencies:** none
- **Referenced ADRs:** ADR-0001, ADR-0002, ADR-0003, ADR-0004
- **Gate evidence:** `docs/evidence/P0-F01/gate.json`
- **Verified candidate:** `4f282633ea59f0a621b46f6273b640ab1f0dd6f1`
- **Remote validation head:** `567f1dc54cd7f1c5ec374005fb1d9b65dc72bfe4`
- **Last updated:** 2026-12-02

## Outcome

A clean checkout tells any human, Claude, Codex, or other agent what ASH REQUIEM v1 is, what may be worked on, when code may start, how scope is constrained, what proof is required, and what the next legal action is—without chat history.

## Scope Contract

### In scope

- Product/gameplay contracts, roadmap, catalog, and architecture boundaries.
- Definition of Ready, Scope Contract, Definition of Done, execution, test, review, and handoff workflows.
- Claude/Codex instructions.
- Machine-readable status and feature gate.
- Validator, regression tests, hooks, CI range validation, and commit policy.
- Conservative third-party policy, empty ledgers, and research-only provenance records.
- Templates and evidence needed to operate the workflow.

### Allowed paths

`README.md`, `AGENTS.md`, `CLAUDE.md`, `.github/**`, `.githooks/**`, `docs/**`, `scripts/**`, and `THIRD_PARTY_NOTICES.md`.

### Forbidden

`project.godot`, `bootstrap/**`, `game/**`, `spikes/**`, assets, plugins, and player/input/camera/combat/enemy/animation/UI/audio/style/soul implementation.

### P0-F05 boundary

P0-F01 creates the conservative policy and skeleton needed before files enter. P0-F05 later hardens that policy against the actual Godot tree, imported source, notices, fixtures, and local/CI unknown-file rejection. P0-F01 does not complete P0-F05.

## Definition of Ready

Bootstrap exception: the owner approved the Combat Lab and documentation-only scope before the final DoR system existed. The retrospective readiness review records zero blockers and zero major findings.

## Stable governance test IDs

| ID | Requirement |
|---|---|
| P0-F01-T01 | Goal, IDs, dependencies, active feature, and status/spec consistency |
| P0-F01-T02 | READY requires a valid readiness gate and planned spec test IDs |
| P0-F01-T03 | PASS gate rejects missing tests, failed review, open findings, or incomplete DoD |
| P0-F01-T04 | Batched PASS succeeds only with a valid completion gate |
| P0-F01-T05 | Current canonical/enforcement files are required and protected |
| P0-F01-T06 | Post-bootstrap protected changes require base-preexisting authorization; accepted ADRs are immutable |
| P0-F01-T07 | Remote push range validates every commit and commit subject |
| P0-F01-T08 | Provenance, deletion, malformed status, and production-to-spike bypasses are rejected |

## Definition of Done

- [x] Goal/non-goals, gameplay identity, eight phases, and 55 stable feature IDs exist.
- [x] DoR, Scope Contract, DoD, candidate freeze, review, and batched delivery are defined.
- [x] Agent instructions are synchronized; the Codex project instruction is under 8,000 characters.
- [x] Machine gate validates readiness/completion verdicts, test IDs, candidate identity, scope/review/DoD markers, and finding counts.
- [x] Batched completion no longer requires fake state commits.
- [x] Canonical docs/scripts/hooks/CI/templates are required and protected.
- [x] Same-push ADR self-authorization is blocked after bootstrap; accepted ADRs are immutable.
- [x] Remote range validation checks commit subjects and every commit’s state/policy.
- [x] P0-F01/P0-F05 provenance ownership is explicit.
- [x] No Godot or gameplay file was introduced.
- [x] Candidate test report identifies the candidate and all required test IDs pass.
- [x] Two contract-first reviews have zero open BLOCKER or MAJOR findings.
- [x] Remote CI run `46815529996` succeeded for the delivered range with 25/25 regression tests.
- [x] Gate, evidence, status, and handoff are synchronized.

## PASS evidence

- Readiness: `docs/evidence/P0-F01/readiness-review.md`
- Machine gate: `docs/evidence/P0-F01/gate.json`
- Test report: `docs/evidence/P0-F01/test-report.md`
- Review: `docs/evidence/P0-F01/review-report.md`
- Remote CI observation: `docs/evidence/P0-F01/final-ci-observation.md`

## Exact next action

P0-F01 is closed. The only legal implementation candidate is `P0-F02 — Clean Godot bootstrap`, and that feature must remain limited to its READY scope. No player, input system, combat, camera system, enemy, animation, UI, audio, style, or soul implementation is authorized.
