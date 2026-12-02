# P0-F01 — Governance and goal lock

- **Phase:** P0
- **Status:** REVIEW
- **Owner/builder:** OpenAI GPT-5.6 Pro
- **Reviewer:** clean-context self-review with owner-visible evidence
- **Dependencies:** none
- **Referenced ADRs:** `docs/decisions/ADR-0001-governance-and-clean-project.md`, `docs/decisions/ADR-0002-batched-delivery.md`
- **Allowed paths:** `README.md`, `AGENTS.md`, `CLAUDE.md`, `THIRD_PARTY_NOTICES.md`, `docs/**`, `scripts/**`, `.githooks/**`, `.github/**`
- **Created:** 2026-12-02
- **Last updated:** 2026-12-02

## Purpose

Create a repository source of truth and an enforceable workflow so future Claude Code, Codex, human, or other AI sessions cannot quietly expand scope, skip dependencies, claim untested completion, remove guardrails, or import unclear third-party material.

## Acceptance contract

A clean checkout must reveal, without chat history:

- immutable Combat Lab goal and prohibited scope;
- current phase and active feature;
- legal dependencies and state transitions;
- exact plan → code → test → review → fix → PASS flow;
- architecture and provenance boundaries;
- how protected decisions change;
- how work is batched to avoid noisy pushes and repeated CI runs.

Machine validation, hooks, and CI must reject invalid status, illegal transitions, unsupported PASS claims, missing enforcement files, unsafe provenance, production dependencies on disposable spikes, and unapproved protected changes once governance is locked.

## In scope

- Charter, gameplay contract, reviewed plan, roadmap, feature catalog.
- Architecture, execution, test, review, and third-party policies.
- `AGENTS.md`, `CLAUDE.md`, and Codex project instruction.
- Machine-readable status, feature/phase dependency graph, templates.
- Validator, check runner, hooks/installers, CI, and PR template.
- Positive and negative governance regression tests.
- Evidence and ADRs for the initial workflow.
- Batched-delivery policy: no state-only pushes; normally one push per feature/package.

## Explicit non-goals

- No Godot project bootstrap.
- No player, camera, combat, enemy, scene, animation, audio, or gameplay code.
- No final camera, targeting, hit-detection, animation, Issen, or soul-system decision.
- No imported GDQuest or Axis file.
- No branch-protection administration through this feature.
- No reduction of test/review quality merely to reduce CI runs.

## Locked rules

- Goal ID remains `AR-CLV1`.
- Eight phases and stable feature IDs remain the v1 dependency map.
- One execution-active feature is the default.
- Logical flow is `PLANNED → READY → IN_PROGRESS → TESTING → REVIEW → FIXING → TESTING → REVIEW → PASS`.
- State changes do not require pushes.
- Direct `main` push is permitted after local checks and review.
- Normally one push per completed feature/package; one atomic commit preferred.
- Feature PASS requires acceptance, tests, review, evidence, zero blockers, and a verified candidate/commit.
- Phase PASS requires all non-deferred features and a gate report.
- Protected changes and deferrals require owner-accepted ADRs.
- Unknown license means reject; GDQuest art is excluded; Axis is black-box reference only.
- Production may not depend on `res://spikes/`.

## Review findings incorporated

1. Frequent state commits/pushes caused avoidable CI runs.
2. The eight-phase direction is sound and remains unchanged.
3. Fifty-five feature IDs are acceptance units, not push units.
4. P1 must treat animation provenance and attack-motion ownership as first-class spike evidence.
5. P2 must grow as a playable vertical thread, not a framework-first build.
6. Automated invariants and subjective playtest evidence must remain distinct.
7. Full Windows export/performance work belongs at defined feature/phase gates, not every docs push.

See `docs/PLAN_REVIEW.md` and ADR-0002.

## Acceptance checklist

- [x] Goal/non-goals and gameplay identity are explicit.
- [x] Eight-phase roadmap and stable feature catalog exist.
- [x] Claude/Codex repository instructions exist.
- [x] Codex project instruction is below 8,000 characters.
- [x] Machine-readable status and validator exist.
- [x] Hooks, installers, CI, and regression tests exist.
- [x] Provenance policy and ledgers exist.
- [x] Protected-change ADR process exists.
- [x] Batched delivery and one-push policy are documented consistently.
- [x] Plan review explicitly addresses animation, framework risk, automation limits, and gate-cost control.
- [ ] Current reviewed package passes remote governance CI.
- [ ] Final owner-visible review has no unresolved BLOCKER or MAJOR finding.
- [ ] PASS status and evidence are synchronized.

## Evidence

- Test evidence: `docs/evidence/P0-F01/test-report.md`
- Review evidence: `docs/evidence/P0-F01/review-report.md`
- Latest plan review: `docs/PLAN_REVIEW.md`
- Current delivery package: one documentation/governance commit; no gameplay code

## Work log

### 2026-12-02 — Initial governance

Created canonical documents, status model, validator, hooks, CI, provenance policy, tests, and evidence.

### 2026-12-02 — Plan and delivery review

- Kept the eight-phase product plan.
- Added explicit animation and vertical-thread safeguards.
- Replaced state-by-state pushing with batched delivery.
- Added a Codex project instruction under the requested character limit.
- Added CI concurrency cancellation.
- Moved feature to `REVIEW`.
- Exact next action: verify the single batched commit in CI and obtain owner acceptance before starting `P0-F02`.
