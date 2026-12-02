# P0-F01 — Governance and goal lock

- **Phase:** P0
- **Status:** TESTING
- **Owner/builder:** OpenAI GPT-5.6 Pro
- **Reviewer:** clean-context self-review with owner-visible evidence
- **Dependencies:** none
- **Referenced ADRs:** `docs/decisions/ADR-0001-governance-and-clean-project.md`
- **Allowed paths:** `README.md`, `AGENTS.md`, `CLAUDE.md`, `THIRD_PARTY_NOTICES.md`, `docs/**`, `scripts/**`, `.githooks/**`, `.github/**`
- **Created:** 2026-12-02
- **Last updated:** 2026-12-02

## Purpose and PASS contract

P0-F01 creates the source of truth and enforcement layer. A clean checkout must identify the immutable Combat Lab goal, active phase/feature, legal transition, required evidence, prohibited scope, protected-change path, and third-party rules without chat history.

Local hooks and remote CI must reject invalid status, illegal transitions, unsupported PASS claims, missing enforcement files, unapproved protected modifications/deletions, unsafe provenance, and production dependencies on disposable spikes.

## Scope

In scope: canonical planning and gameplay contracts; 8 phases and 55 features; Claude/Codex instructions; machine status; ADR/evidence templates; validator, check runner, hooks, installers, CI, PR template, provenance controls, tests, and evidence.

Out of scope: Godot/gameplay code, production combat decisions, GDQuest/Axis file import, GitHub branch-protection administration, and speculative future systems.

## Locked rules

- Goal ID is `AR-CLV1`.
- One execution-active feature is allowed by default.
- Flow is `PLANNED → READY → IN_PROGRESS → TESTING → REVIEW → FIXING → TESTING → REVIEW → PASS`.
- Feature PASS requires test evidence, review evidence, zero blockers, and a verified commit.
- Phase PASS requires all non-deferred features and a gate report.
- Deferral and protected-plan changes require owner-accepted ADRs.
- Unknown license means reject; GDQuest art is excluded; Axis is black-box reference only.
- Production source may not depend on `res://spikes/`.

## Authority map

| State | Authority |
|---|---|
| goal/non-goals | `docs/PROJECT_CHARTER.md` |
| gameplay relationships | `docs/GAMEPLAY_CONTRACT.md` |
| ordered scope/gates | `docs/ROADMAP.md`, `docs/FEATURE_CATALOG.md` |
| current state | `docs/PROJECT_STATUS.json` |
| enforcement | `scripts/validate_project.py`, `scripts/validate_commit_message.py` |
| local checks | `.githooks/` after installer |
| remote checks | `.github/workflows/governance.yml` |
| proof | `docs/evidence/` |

## Required negative coverage

Malformed JSON; unknown IDs; unmet dependencies; multiple active features; status/spec mismatch; unsupported feature/phase PASS; illegal transition; unsupported deferral; protected edit/deletion without ADR; missing enforcement file; unsafe provenance; production-to-spike dependency; invalid commit scope; and local hooks bypassed before push/PR.

## Remote enforcement fix under test

Review finding `P0-F01-R04` showed that the first CI version checked only the final tree. The fix now accepts `--base-ref`, verifies ancestry, walks every commit in `base..HEAD`, validates each transition and changed path including deletions, reads changed ADRs at that commit, enforces protected-file policy after P0-F01 PASS, and receives PR-base or push-before SHA from Actions.

## Acceptance checklist

- [x] Canonical docs, Claude/Codex instructions, status model, templates, hooks, installers, CI, and provenance controls exist.
- [x] Initial clean checkout passed 18/18 tests.
- [x] Formal review report exists.
- [x] Remote range enforcement is implemented.
- [ ] Workflow log proves base SHA use.
- [ ] Expanded clean-checkout suite passes.
- [ ] `P0-F01-R04` is VERIFIED.
- [ ] Final evidence records the verified commit.
- [ ] PASS transition activates P0-F02 as READY.

## Evidence

- Test report: `docs/evidence/P0-F01/test-report.md`
- Review report: `docs/evidence/P0-F01/review-report.md`
- Initial tested commit: `f2577b31502b84c6f23ed4b5c795814183ff30bb`
- Remote-enforcement implementation: `bb6872ea20a258f1e4515f247fc503302ea00eae`
- Final verified commit: pending

## Work log

### 2026-12-02 — TESTING

Formal review moved the feature through FIXING after finding missing remote base-diff enforcement. The implementation now validates commit ranges and protected diffs remotely. CI must show `--base-ref`, pass the expanded suite, and then the feature returns to REVIEW.
