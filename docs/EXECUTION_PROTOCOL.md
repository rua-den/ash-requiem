# Execution Protocol — Plan → Code → Test → Review → Fix → PASS

**Status:** protected workflow

This protocol implements the owner’s preferred development loop while minimizing noisy commits, unnecessary CI runs, and long-term direction drift.

## 1. Core rule

Only one feature may be execution-active by default. Parallel work requires explicit owner authorization, non-overlapping file scope, and an integration plan.

A feature’s logical state does not have to be committed or pushed every time it changes.

## 2. State machine

```text
PLANNED
  ↓ dependencies PASS + complete spec
READY
  ↓ work begins
IN_PROGRESS
  ↓ implementation is testable
TESTING
  ↓ mandatory tests pass
REVIEW
  ├─ no BLOCKER/MAJOR → PASS preparation
  └─ findings → FIXING → TESTING → REVIEW
```

Exceptional states:

- `BLOCKED`: a dependency, decision, legal proof, tool, or testability requirement is missing.
- `DEFERRED`: removed from the current phase only through an owner-accepted ADR.

Forbidden transitions include direct implementation-to-PASS jumps, PASS with unresolved blocking findings, and later-phase production work before dependency gates pass.

## 3. Determine task mode

Before editing, determine what the user requested.

### Planning/review mode

- Inspect plans, status, evidence, risks, and contradictions.
- Update documentation or governance only when requested.
- Do not write gameplay code.
- Do not silently activate a production feature.

### Implementation mode

- Confirm the single active feature.
- Confirm every dependency is `PASS`.
- Confirm the feature spec is complete and unambiguous.
- Implement only the accepted scope.

## 4. Read and restate

Read:

1. `AGENTS.md` or `CLAUDE.md`;
2. charter and gameplay contract;
3. plan review;
4. current status;
5. roadmap and feature catalog;
6. active feature spec;
7. referenced accepted ADRs;
8. architecture, test, review, and provenance rules.

Run:

```bash
python scripts/validate_project.py --all
```

Before implementation, restate:

- feature ID and intended user-visible outcome;
- dependencies;
- in-scope and explicit non-goals;
- expected file scope;
- automated tests;
- manual playtest when required;
- review focus and material risks.

## 5. Lock the feature spec

Create or complete `docs/features/<feature-id>-<slug>.md` from the template.

The spec must define purpose, dependencies, behavior, non-goals, architecture touch points, state ownership, edge cases, observability, tests, playtest script, acceptance checklist, file scope, rollback, and work log.

A feature may become `READY` only when placeholders and contradictions are resolved.

Material scope changes after `READY` require a documented spec revision. Protected direction changes require an accepted ADR.

## 6. Implement narrowly

Move logically to `IN_PROGRESS` and implement only the active feature.

Rules:

- keep a working vertical thread instead of building disconnected framework layers;
- add tests with implementation;
- preserve debug visibility for stateful behavior;
- record surprising constraints and decisions;
- put future ideas in `docs/BACKLOG.md`;
- do not alter canonical documents to disguise an implementation shortcut;
- do not add external material before provenance approval.

When an uncovered architectural decision is material, stop and write an ADR rather than burying the decision in code.

## 7. Test

Move logically to `TESTING` when all planned behavior can be exercised.

Run, as applicable:

1. governance validation;
2. unit and integration tests;
3. deterministic scenario and regression tests;
4. headless import/startup smoke;
5. render-rate/timing matrix;
6. performance checks;
7. manual playtest script;
8. Windows export smoke at its specified gate.

Automated tests prove invariants. They do not prove that combat feels good. Camera, targeting, timing, readability, and game-feel features require recorded human playtest evidence.

Record exact commands, environment, results, failures, fixes, limitations, and artifacts under `docs/evidence/<feature-id>/`.

## 8. Review

Move logically to `REVIEW` only after mandatory tests pass.

Review against:

- feature spec;
- charter and gameplay contract;
- accepted ADRs;
- architecture boundaries;
- test strategy;
- third-party policy;
- allowed scope and non-goals.

Classify findings:

- `BLOCKER`: unsafe, illegal, corrupting, fundamentally wrong, or untestable.
- `MAJOR`: acceptance failure, likely regression, serious architecture breach, or missing mandatory proof.
- `MINOR`: bounded quality issue that does not invalidate acceptance.
- `NOTE`: observation or future idea.

Builder and reviewer should be separate sessions when possible. A self-review must use a fresh context and be labeled `SELF-REVIEW`.

## 9. Fix and retest

Any `BLOCKER` or `MAJOR` moves the feature to `FIXING`.

For every blocking finding:

1. record root cause;
2. add/update a regression test when feasible;
3. make the smallest correct fix;
4. rerun the direct test;
5. rerun affected suites;
6. rerun governance;
7. update evidence;
8. return to `REVIEW`.

Do not weaken acceptance criteria merely to close a finding.

## 10. Batched delivery policy

The owner permits direct pushes to `main`.

The normal delivery flow is:

1. work locally without intermediate pushes;
2. create or amend a local candidate commit;
3. test and review the candidate;
4. fix and amend/squash locally;
5. update evidence and truthful status;
6. run all available checks;
7. push once.

Rules:

- Do not push merely to record `IN_PROGRESS`, `TESTING`, `REVIEW`, or `FIXING`.
- Never create one commit per file or per state transition.
- Prefer one atomic commit per completed feature or approved documentation package.
- If evidence must reference an exact tested candidate SHA, two local commits may be pushed together once: candidate, then evidence/status.
- CI should normally run once per delivered feature/package.
- An accidental superseding push should cancel the older CI run where supported.
- If CI fails, inspect logs, fix locally, rerun checks, then make the smallest follow-up push.

Commit format:

```text
type(Px-Fyy): imperative summary
```

## 11. PASS

A feature may be marked `PASS` only when:

- all acceptance criteria are complete;
- mandatory automated tests pass;
- mandatory playtest evidence exists;
- review exists;
- no unresolved `BLOCKER` or `MAJOR` remains;
- fixes are retested;
- evidence and status agree;
- governance and project checks pass.

A screenshot, video, verbal assurance, or single successful run is not sufficient.

## 12. Phase gates

When all phase features pass:

1. run the roadmap’s integration scenarios;
2. rerun required earlier regressions;
3. review cohesion, scope drift, architecture, provenance, and risk;
4. fix and repeat if necessary;
5. create the phase gate report;
6. mark the phase PASS;
7. set the first dependency-safe next feature READY.

A phase gate validates the integrated product, not merely the existence of feature reports.

## 13. BLOCKED and DEFERRED

A blocker record must state what is missing, why guessing is unsafe, evidence gathered, smallest required decision, downstream impact, and any safe remaining work.

Deferral requires an owner-accepted ADR describing why the feature is no longer required, how its value is replaced or removed, dependency changes, and roadmap/status updates.

## 14. Protected changes

Protected goals, gameplay pillars, phase gates, architecture boundaries, licensing policy, and PASS rules change only through an owner-accepted ADR with synchronized updates and clean governance validation.

An AI may propose an ADR. It may not approve one for the owner.

## 15. Handoff

At session end record:

```text
Feature/state:
Candidate or tested commit:
Files changed:
Commands/tests and results:
Review findings/fixes:
Risks/blockers:
Exact next action:
```

Unfinished work may remain local. Do not create a CI run merely to publish a handoff.

## 16. Drift recovery

When drift is detected:

1. stop implementation;
2. identify the last honest PASS;
3. compare changes with active scope;
4. move unapproved ideas to backlog or revert them;
5. restore truthful status;
6. add missing tests/evidence;
7. write an ADR if required;
8. resume only after governance passes.
