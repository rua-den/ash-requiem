# Feature / change

- **Feature ID:**
- **Task mode:** PLANNING/REVIEW | IMPLEMENTATION | FIX | PHASE_GATE
- **Status transition:**
- **Catalog entry:**
- **Feature spec:**
- **Candidate/reviewed commit:**
- **Related ADRs:**

## Definition of Ready

Implementation changes require every item below.

- [ ] Dependencies are PASS.
- [ ] Feature packet has no placeholder/contradiction.
- [ ] Outcome and acceptance summary are observable.
- [ ] Scope Contract is complete.
- [ ] Test/playtest/performance/provenance plans are complete.
- [ ] Readiness review has zero open BLOCKER/MAJOR.
- [ ] Spec/status both say READY before implementation began.

For docs-only/planning work, explain why implementation readiness is not applicable:

## Outcome

What single acceptance outcome does this change prove?

## Scope Contract

### In-scope behavior/deliverables

- ...

### Allowed paths

- `...`

### Conditional paths and justification

| Path | Reason | Approval/evidence |
|---|---|---|
| | | |

### Forbidden paths / explicit non-goals

- ...

### Change budget / architecture boundaries

- ...

## Complete changed-file scope audit

| Changed path | ALLOWED / CONDITIONAL_JUSTIFIED / OUT_OF_SCOPE / FORBIDDEN | Basis/resolution |
|---|---|---|
| | | |

- [ ] No future-phase behavior is hidden inside an allowed directory.
- [ ] No unrelated refactor/speculative framework is bundled.
- [ ] Scope was not rewritten after implementation to fit the diff.

## Changes

- ...

## Test and playtest evidence

- Test report:
- Required case-ID result set:
- Playtest/operational report:
- Benchmark/build/logs:
- Exact commands:
- Tested candidate:

## Definition of Done audit

- [ ] Intended outcome demonstrated.
- [ ] Every in-scope behavior/deliverable complete.
- [ ] Full diff passes scope audit.
- [ ] Non-goals/forbidden paths absent.
- [ ] Mandatory automated tests pass.
- [ ] Required manual validation passes.
- [ ] Affected regressions pass.
- [ ] Architecture/state ownership correct.
- [ ] Required observability/performance evidence exists.
- [ ] Provenance/notices complete.
- [ ] Evidence identifies reviewed candidate and is not stale.
- [ ] Review has zero open BLOCKER/MAJOR.
- [ ] Blocking fixes are retested and verified.
- [ ] Spec/status/handoff synchronized.
- [ ] Governance and project checks pass.

Feature-specific DoD:

- [ ] ...

## Review evidence

- Review report:
- Review type:
- Scope-audit verdict:
- DoD verdict:
- Open BLOCKER: 0
- Open MAJOR: 0
- Remaining MINOR/known issues:

## Governance

- [ ] Active feature and dependencies are truthful in `PROJECT_STATUS.json`.
- [ ] Protected changes include owner-accepted ADR.
- [ ] Third-party files have manifest/provenance/notices before use.
- [ ] Production does not depend on `spikes/`.
- [ ] `python scripts/validate_project.py --all` passes.
- [ ] `python scripts/run_checks.py --all` passes when applicable.
- [ ] Delivery is batched; no state-only/per-file commit noise.

## Risk, rollback, and handoff

- Main risks:
- Rollback/disable path:
- Current state after delivery:
- Exact next legal action:
