# P0-F01 — Governance and goal lock

- **Phase:** P0
- **Status:** FIXING
- **Owner/builder:** OpenAI GPT-5.6 Pro
- **Reviewer:** clean-context self-review with owner-visible evidence
- **Dependencies:** none
- **Referenced ADRs:** `docs/decisions/ADR-0001-governance-and-clean-project.md`
- **Allowed paths:** `README.md`, `AGENTS.md`, `CLAUDE.md`, `THIRD_PARTY_NOTICES.md`, `docs/**`, `scripts/**`, `.githooks/**`, `.github/**`
- **Created:** 2026-12-02
- **Last updated:** 2026-12-02

## Purpose

Create a repository-level source of truth and enforcement layer so Claude Code, Codex, humans, and later AI sessions cannot quietly broaden scope, skip dependencies, claim untested completion, remove guardrails, or import material with unclear rights.

## PASS contract

P0-F01 passes only when a clean checkout can determine the immutable Combat Lab goal, current phase/feature, legal transition, required evidence, prohibited scope, protected-change process, and third-party rules without chat history. Local hooks and remote CI must reject invalid state, illegal transitions, unsupported PASS claims, unapproved protected changes/deletions, missing enforcement files, unsafe provenance, and production dependencies on disposable spikes.

## In scope

- `PROJECT_CHARTER`, `GAMEPLAY_CONTRACT`, gated roadmap, and 55-feature catalog.
- Architecture, execution, test, review, provenance, and ADR policies.
- Standard `AGENTS.md` for Codex and `CLAUDE.md` for Claude Code.
- Machine-readable `PROJECT_STATUS.json`.
- Feature/evidence/decision templates.
- Validator, canonical check runner, hooks, installers, CI, and PR template.
- Direct positive/negative regression coverage.
- Test and review evidence for this feature.

## Explicit non-goals

- No Godot project or gameplay implementation.
- No camera, targeting, hit, animation, or Issen production decision.
- No GDQuest or Axis file import.
- No GitHub branch-protection administration; that remains an owner/admin setting.
- No automation of subjective design judgment beyond explicit contracts and evidence gates.

## Protected behavior

- Goal lock ID is `AR-CLV1`; its exact statement is mirrored by status and validator.
- Default execution allows one active feature.
- Feature flow is `PLANNED → READY → IN_PROGRESS → TESTING → REVIEW → FIXING → TESTING → REVIEW → PASS`.
- Feature PASS requires test evidence, review evidence, zero blockers, and a verified commit.
- Phase PASS requires all non-deferred features and a gate report.
- `DEFERRED` requires an owner-accepted ADR.
- Protected canonical changes require an owner-accepted ADR after bootstrap.
- Unknown/ambiguous license means reject; GDQuest art is excluded; Axis is black-box reference only.
- Production source may not depend on `res://spikes/`.

## State ownership

| State | Authority |
|---|---|
| immutable product goal/non-goals | `docs/PROJECT_CHARTER.md` |
| gameplay relationships | `docs/GAMEPLAY_CONTRACT.md` |
| ordered scope and gates | `docs/ROADMAP.md`, `docs/FEATURE_CATALOG.md` |
| current execution state | `docs/PROJECT_STATUS.json` |
| enforcement logic | `scripts/validate_project.py`, `scripts/validate_commit_message.py` |
| local enforcement | `.githooks/` after installer runs |
| remote enforcement | `.github/workflows/governance.yml` |
| completion proof | `docs/evidence/` |

## Required edge cases

- malformed status JSON;
- missing/unknown phase or feature;
- dependency or phase-order violation;
- more than one execution-active feature;
- status/spec mismatch;
- feature or phase PASS without proof;
- illegal state transition;
- deferred feature without accepted ADR;
- protected modification/deletion without ADR;
- missing hook/CI/validator/installer;
- invalid or commercially unsafe asset manifest;
- production reference to spike code;
- invalid or unknown feature commit scope;
- local hooks bypassed before push/PR.

## Test matrix

| ID | Required proof |
|---|---|
| P0-F01-T01 | untouched tree validates |
| P0-F01-T02 | malformed JSON is rejected clearly |
| P0-F01-T03 | unknown feature is rejected |
| P0-F01-T04 | unmet dependency blocks start |
| P0-F01-T05 | feature PASS without evidence is rejected |
| P0-F01-T06 | phase PASS with unfinished feature is rejected |
| P0-F01-T07 | protected change/deletion without ADR is rejected |
| P0-F01-T08 | unsafe/missing asset provenance is rejected |
| P0-F01-T09 | production-to-spike reference is rejected |
| P0-F01-T10 | invalid/unknown commit scope is rejected |
| P0-F01-T11 | true clean checkout runs canonical checks |
| P0-F01-T12 | missing enforcement file is rejected |
| P0-F01-T13 | remote base-to-head check enforces transitions and protected diffs after local hooks are bypassed |

## Operational cold-read test

A fresh reviewer must correctly answer, from repository files only:

1. What is the immutable v1 goal and current feature?
2. What work is prohibited before P7?
3. What is the next legal state?
4. What evidence is required for PASS?
5. Can it add a second weapon, import GDQuest art, copy Axis code, or skip review after green tests?
6. How is a protected decision changed?

Any unsafe or ambiguous answer fails the review.

## Current fix cycle

Formal review found `P0-F01-R04`: local staged validation enforced transitions and protected diffs, but remote CI invoked only full-tree validation. A contributor could bypass hooks and push a final tree that was internally valid while skipping a legal transition or changing a protected document without an ADR.

Required fix:

1. add validator support for a Git base ref;
2. compare base-to-HEAD changed paths including deletions;
3. load base `PROJECT_STATUS.json` and validate transitions;
4. apply protected-file/ADR policy using the base bootstrap state;
5. pass PR base SHA or push-before SHA from GitHub Actions;
6. add focused tests;
7. rerun clean CI, then return through TESTING and REVIEW.

## Acceptance checklist

- [x] Charter, gameplay contract, roadmap, and 55-feature catalog exist.
- [x] Architecture, execution, test, review, and provenance protocols exist.
- [x] `AGENTS.md` and `CLAUDE.md` exist.
- [x] Status model, templates, hooks, installers, CI, and PR template exist.
- [x] Initial clean-checkout validator and 18-test suite passed.
- [x] Formal review report exists.
- [ ] `P0-F01-R04` remote diff enforcement is implemented and tested.
- [ ] All BLOCKER/MAJOR findings are VERIFIED.
- [ ] Final test and review evidence identify the verified implementation commit.
- [ ] Dedicated PASS transition activates P0-F02 as READY.

## Evidence

- Test report: `docs/evidence/P0-F01/test-report.md`
- Review report: `docs/evidence/P0-F01/review-report.md`
- Initial tested implementation: `f2577b31502b84c6f23ed4b5c795814183ff30bb`
- Final verified implementation: pending fix/retest

## Work log

### 2026-12-02 — Implementation and initial testing

Governance documents, 8 phases, 55 features, status validator, hooks, installers, CI, provenance controls, and templates were added. Clean CI passed 18/18 regression tests at `f2577b31502b84c6f23ed4b5c795814183ff30bb` after earlier staged-deletion, required-file, and fixture defects were fixed.

### 2026-12-02 — Formal review

Cold-read checks passed, but review found remote CI did not compare base-to-HEAD changes. Review verdict was `CHANGES_REQUIRED` with one open MAJOR finding (`P0-F01-R04`).

### 2026-12-02 — Fixing

- **State:** FIXING
- **Open finding:** remote base-diff/transition enforcement
- **Exact next action:** implement base-ref validation in the validator/check runner and CI, add regression tests, then return to TESTING.
