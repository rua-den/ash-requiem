# Execution Protocol — Plan → Code → Test → Review → Fix → PASS

**Status:** protected workflow

`docs/FEATURE_WORKFLOW.md` is the canonical definition of feature readiness, scope contract, and Definition of Done. This protocol defines state transitions, delivery behavior, exceptions, and handoff.

## 1. Core rule

Only one feature may be execution-active by default. Parallel work requires explicit owner authorization, non-overlapping scope, separate evidence, and an integration plan.

A feature’s logical state does not have to be committed or pushed every time it changes.

## 2. State machine

```text
PLANNED
  ↓ complete feature packet + readiness review
READY
  ↓ implementation begins
IN_PROGRESS
  ↓ candidate frozen and testable
TESTING
  ↓ mandatory tests pass
REVIEW
  ├─ no BLOCKER/MAJOR + DoD complete → delivery/PASS
  └─ findings → FIXING → TESTING → REVIEW
```

Exceptional states:

- `BLOCKED`: dependency, decision, license proof, tool, or testability is missing.
- `DEFERRED`: removed from current phase only through an owner-accepted ADR.

Forbidden transitions include implementation before READY, direct implementation-to-PASS jumps, PASS with unresolved blocking findings, and later-phase work before dependencies pass.

## 3. Task mode

### Planning/review/docs-first

- Inspect and improve plans, scope contracts, DoR, DoD, tests, review rules, evidence plans, and contradictions.
- Do not write gameplay code.
- Keep the active production feature unchanged unless readiness is explicitly approved.

### Implementation

- Confirm one active feature.
- Confirm dependencies are PASS.
- Confirm Definition of Ready and readiness review pass.
- Implement only accepted scope.

## 4. Required pre-work report

Before editing, report:

- task mode;
- feature ID and outcome;
- dependency status;
- Definition of Ready result;
- in-scope behavior/deliverables;
- allowed, conditional, and forbidden paths;
- non-goals and change budget;
- expected tests/playtest/evidence;
- reviewer and main risks.

Run:

```bash
python scripts/validate_project.py --all
```

## 5. Feature packet lock

Create or complete `docs/features/<feature-id>-<slug>.md` from the template.

A feature may become `READY` only when:

- no placeholder or contradiction remains;
- catalog, spec, ADRs, architecture, tests, provenance, and status agree;
- scope and DoD are concrete and auditable;
- readiness review has zero open BLOCKER/MAJOR;
- spec and status both say READY.

## 6. Narrow implementation

While `IN_PROGRESS`:

- keep one working vertical/operational thread;
- add tests with behavior;
- preserve debug visibility;
- record decisions and constraints;
- place future ideas in backlog;
- stop for material scope change rather than hiding it in code or spec edits.

## 7. Candidate freeze

Before `TESTING`:

- freeze feature additions;
- record candidate identity;
- list all changed files;
- compare the full diff with path scope;
- verify explicit non-goals and forbidden systems remain absent;
- confirm evidence can be tied to this candidate.

After freeze, only bug/test/evidence fixes are allowed unless the feature returns to readiness review.

## 8. Test

Run all feature-mandated layers as applicable:

1. governance validation;
2. unit/integration tests;
3. deterministic scenarios and regressions;
4. import/startup/build/export smoke;
5. render-rate/timing matrix;
6. performance checks;
7. manual playtest;
8. provenance/static checks.

Record exact commands, environment, case IDs, results, failures/fixes, artifacts, and limitations under `docs/evidence/<feature-id>/`.

Automated tests prove invariants. They do not prove subjective combat feel, camera comfort, telegraph readability, or fairness.

## 9. Review

Move to `REVIEW` only after mandatory tests pass.

Review the complete feature packet and full diff against:

- charter/gameplay contract;
- catalog/spec/ADRs;
- scope contract and non-goals;
- architecture/state ownership;
- test/playtest evidence;
- performance/provenance;
- universal and feature-specific DoD.

Use `BLOCKER`, `MAJOR`, `MINOR`, and `NOTE`. Conditional PASS is forbidden.

## 10. Fix loop

Any open BLOCKER or MAJOR moves the feature to `FIXING`.

For each finding:

1. record root cause;
2. add regression coverage when feasible;
3. apply the smallest correct fix;
4. rerun direct and affected tests;
5. refresh evidence;
6. reviewer verifies on the fix candidate;
7. repeat DoD audit.

Do not weaken criteria to close a finding.

## 11. Batched delivery

The owner permits direct pushes to `main`.

Normal flow:

1. work locally without intermediate pushes;
2. create/amend candidate commit;
3. test and review candidate;
4. fix and amend/squash;
5. complete evidence, DoD, status, and handoff;
6. run all available checks;
7. push once.

Rules:

- Do not push merely to record `IN_PROGRESS`, `TESTING`, `REVIEW`, or `FIXING`.
- Never create one commit per file or per state transition.
- Prefer one atomic commit per completed feature or approved documentation package.
- If evidence must reference an exact candidate SHA, candidate plus evidence/status commits may be pushed together once.
- CI should normally run once per delivered feature/package.
- A superseded CI run should be cancelled where supported.
- Remote CI failure invalidates PASS and requires a verified follow-up fix.

Commit format:

```text
type(Px-Fyy): imperative summary
```

## 12. PASS

A feature may become PASS only after the full DoD audit in `FEATURE_WORKFLOW.md` passes.

PASS is invalid when any of these is true:

- mandatory checkbox is incomplete;
- full diff was not scope-audited;
- a non-goal or forbidden path was implemented;
- mandatory test/playtest is missing, skipped, flaky, stale, or failing;
- evidence points to another candidate;
- BLOCKER/MAJOR remains open;
- fix was not retested/reviewed;
- provenance is incomplete;
- required local or remote check fails.

## 13. Phase gates

When all non-deferred phase features pass:

1. run integrated phase scenarios;
2. rerun required earlier regressions;
3. review cohesion, scope drift, architecture, provenance, and known issues;
4. fix and repeat when required;
5. create phase gate report;
6. mark phase PASS;
7. select only the next dependency-safe feature;
8. complete its feature packet and readiness review before code.

## 14. BLOCKED and DEFERRED

A blocker record states:

- what is missing;
- why guessing is unsafe;
- evidence gathered;
- smallest required decision/action;
- downstream impact;
- safe remaining work, if any.

Deferral requires an owner-accepted ADR describing removed value, replacement or deletion, dependency repairs, and synchronized roadmap/status changes.

## 15. Protected and scope changes

- Clarification: update spec/work log before continuing.
- Minor adjustment: update scope, tests, and review plan; obtain readiness-review acknowledgement.
- Material change: stop and obtain owner-accepted ADR.

An AI may propose an ADR. It may not approve one for the owner.

## 16. Handoff

```text
Feature/state:
Definition of Ready/Done result:
Candidate or tested commit:
Changed files and scope-audit result:
Commands/tests/playtests and results:
Review findings/fixes:
Risks/blockers:
Exact next action:
```

Unfinished work may remain local. Do not create a CI run merely to publish a handoff.

## 17. Drift recovery

When drift is detected:

1. stop implementation;
2. identify the last honest PASS;
3. compare current changes with accepted scope;
4. remove or backlog unapproved work;
5. restore truthful status;
6. add missing tests/evidence;
7. obtain ADR when required;
8. resume only after readiness/governance pass.
