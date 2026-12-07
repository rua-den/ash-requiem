# <FEATURE-ID> — <Feature title>

- **Phase:**
- **Status:** PLANNED
- **Owner/builder:**
- **Reviewer:**
- **Dependencies:**
- **Referenced ADRs:**
- **Gate evidence:** `docs/evidence/<FEATURE-ID>/gate.json`
- **Created:**
- **Last updated:**

## 1. Outcome and purpose

Define one observable player-facing or operational outcome and why it is the next legal step.

## 2. Definition of Ready

- [ ] Dependencies PASS.
- [ ] Outcome/acceptance summary is demonstrable.
- [ ] Scope contract is complete.
- [ ] State ownership/architecture is explicit.
- [ ] Stable test IDs and manual validation are defined.
- [ ] Performance/provenance/rollback are defined.
- [ ] No placeholder, contradiction, or hidden dependency remains.
- [ ] Readiness review has zero BLOCKER/MAJOR.
- [ ] `gate.json` readiness verdict is READY.
- [ ] Spec/status both say READY.

## 3. Catalog contract

Copy/link catalog deliverables, mandatory proof, and PASS condition without weakening them.

## 4. Scope Contract

### In-scope behavior

Use observable input/state/output/failure/cleanup language.

### Concrete deliverables

List expected files, scenes, resources, tests, evidence, decisions, and artifacts.

### Allowed paths

Use exact paths or narrow globs.

### Conditional paths

| Path | Allowed reason | Required acknowledgement/evidence |
|---|---|---|

### Forbidden paths/subsystems

List future-phase and known scope traps.

### Explicit non-goals

List tempting nearby work that must remain absent.

### Lane ownership (ADR-0032)

- Owned paths (exact files or `dir/**`; no hub or protected paths):
- Hub claims (from `SHARED_HUB_FILES`; prefer one-line registrations):
- Other active lanes and why their paths do not overlap:
- Owner start record (required when another lane is active):

### Change budget

State complexity/dependency/query/allocation/content boundaries.

### Architecture touch points

| Component | Responsibility changed | Why here | New dependency/interface |
|---|---|---|---|

## 5. Design, state, and data contracts

Define states/transitions, timing basis, authority, inputs/outputs, target/eligibility, errors, cleanup, validation, debug representation, and migration.

## 6. Edge and failure cases

Cover interruption, invalidation, reset, pause/hitstop, invalid data, repeated input, boundaries, frame rates, multi-entity behavior, and feature-specific risks.

## 7. Debug and observability

List required state, IDs, windows, scores, logs, and actionable errors.

## 8. Implementation plan

Ordered narrow steps; identify disposable versus production code; exclude future work.

## 9. Candidate freeze and scope audit

- [ ] Candidate identity recorded.
- [ ] Complete changed-file list captured.
- [ ] Every path allowed or conditionally justified.
- [ ] Forbidden paths/non-goals absent.
- [ ] No semantic future work hidden under allowed paths.

## 10. Automated test matrix

| Case ID | Acceptance/DoD item | Layer | Setup/action | Expected | Evidence |
|---|---|---|---|---|---|
| <FEATURE-ID>-T01 | | | | | |

## 11. Manual validation

Define environment, steps, repetitions, rubric, comparison variants, and stop conditions. Use NOT_REQUIRED only with justification.

## 12. Performance and provenance

State budget/measurement and every project-owned/external file/source/license requirement.

## 13. Rollback

Describe clean disable/revert without breaking passed dependencies.

## 14. Definition of Done

Include universal DoD plus feature-specific catalog/spec/ADR criteria. Every checked item needs evidence.

## 15. Evidence

- Gate JSON:
- Readiness report:
- Test report:
- Manual validation:
- Review/scope/DoD report:
- Candidate commit:
- Remote CI:

## 16. Work log and handoff

Record state, changes, commands/results, findings/fixes, risks, scope changes, and exact next action.
