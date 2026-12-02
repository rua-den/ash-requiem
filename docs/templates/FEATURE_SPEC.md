# <FEATURE-ID> — <Feature title>

- **Phase:**
- **Status:** PLANNED
- **Owner/builder:**
- **Reviewer:**
- **Dependencies:**
- **Referenced ADRs:**
- **Created:**
- **Last updated:**

## 1. Outcome and purpose

### Intended outcome

Describe one player-visible or project-operational outcome in observable terms.

### Why now

Explain why this feature is the next legal dependency-safe step.

### Acceptance summary

One paragraph stating what must be demonstrably true for PASS.

## 2. Definition of Ready

All items must be complete before implementation.

- [ ] Every dependency is PASS.
- [ ] Catalog deliverables, mandatory proof, and PASS condition are copied/reconciled below.
- [ ] Intended outcome is observable and unambiguous.
- [ ] In-scope behavior and concrete deliverables are complete.
- [ ] Allowed, conditional, and forbidden paths are defined.
- [ ] Explicit non-goals and change budget are defined.
- [ ] Architecture/state ownership is defined.
- [ ] Test IDs and expected evidence are defined.
- [ ] Manual playtest/smoke plan is defined or justified as not required.
- [ ] Performance and provenance requirements are defined.
- [ ] Rollback is defined.
- [ ] No placeholder, contradiction, “TBD”, or hidden future-phase dependency remains.
- [ ] Readiness review has zero open BLOCKER/MAJOR findings.
- [ ] Feature spec and `PROJECT_STATUS.json` both say READY.

### Readiness review

- **Reviewer:**
- **Review date:**
- **Verdict:** READY | CHANGES_REQUIRED | BLOCKED
- **Open findings:**
- **Evidence/report:**

## 3. Catalog contract

- **Catalog deliverables:**
- **Catalog mandatory proof:**
- **Catalog PASS when:**

A feature spec may make this stricter. It may not weaken it without an accepted ADR.

## 4. Scope Contract

### 4.1 In-scope behavior

Describe inputs/conditions, state changes, outputs/feedback, failures, cleanup, and reset behavior.

- ...

### 4.2 Concrete deliverables

List expected code, scenes, resources, tests, evidence, decisions, or build artifacts.

- ...

### 4.3 Path contract

#### Allowed paths

Use exact paths or narrow globs.

- `...`

#### Conditional paths

Each edit needs an explicit reason in the work log and review.

| Path/glob | Allowed only when | Required evidence/approval |
|---|---|---|
| | | |

#### Forbidden paths/subsystems

- `...`

### 4.4 Explicit non-goals

List nearby work that must not be implemented.

- ...

### 4.5 Change budget

State complexity limits, such as no new singleton/plugin/framework, no external dependency, no unrelated migration, no final art, or bounded per-frame work.

- ...

### 4.6 Architecture touch points

| Component/path | Responsibility changed | Why it belongs here | New dependency/interface |
|---|---|---|---|
| | | | |

### 4.7 Scope-change rule

- Clarification: update spec/work log before continuing.
- Minor adjustment: update scope/tests/review and obtain readiness-review acknowledgement.
- Material change: stop and obtain owner-accepted ADR.

Never rewrite scope after implementation merely to legitimize accidental work.

## 5. Preconditions and required environment

- Required engine/tools:
- Required assets/data and provenance status:
- Required prior regressions:
- Required hardware/input/build environment:
- Additional preconditions:

## 6. Design and behavior contract

Define:

- inputs/commands;
- states and legal transitions;
- timing basis;
- target/eligibility rules;
- interruption/cancel rules;
- failure behavior;
- cleanup/reset;
- player/debug feedback;
- deterministic assumptions.

Link protected documents instead of rewriting them inconsistently.

## 7. State ownership and architecture

| Responsibility/state | Authoritative owner | Consumers | Persistence/lifetime | Debug representation |
|---|---|---|---|---|
| | | | | |

List touched components and explain why responsibility belongs there.

## 8. Data contract

For each resource/data type define:

- fields and types;
- valid ranges/defaults;
- validation errors;
- migration/versioning if relevant;
- debug representation;
- ownership and mutation rules.

## 9. Edge and failure cases

Cover all relevant cases:

- startup and normal completion;
- interruption during each phase;
- target death/disable/invalidation;
- scene reset/restart;
- pause/hitstop interaction;
- invalid or missing data;
- repeated/held/mash input;
- wall/arena boundary;
- render-rate/timing differences;
- multi-enemy interaction;
- cleanup after failure;
- feature-specific high-risk regressions.

## 10. Debug and observability

State which values, windows, IDs, scores, transitions, errors, and logs must be visible. Observability is part of DoD when required by the feature.

## 11. Implementation plan

Use ordered, reviewable steps. Keep one end-to-end thread working. Identify disposable versus production work and do not include future-phase features.

1. ...

## 12. Candidate freeze and scope audit

Before testing:

- [ ] Feature additions are frozen.
- [ ] Candidate identity is recorded.
- [ ] Complete changed-file list is captured.
- [ ] Every changed path is allowed or conditionally justified.
- [ ] No forbidden path/subsystem changed.
- [ ] Explicit non-goals remain absent.
- [ ] No accidental future-phase behavior or speculative framework exists.

- **Candidate commit/worktree:**
- **Changed-file list/evidence:**
- **Builder scope-audit result:** PASS | FAIL
- **Conditional-path explanations:**

## 13. Automated test matrix

| Case ID | Acceptance/DoD item | Layer | Setup | Action | Expected result | Evidence |
|---|---|---|---|---|---|---|
| <ID>-T01 | | unit/integration/scenario/static/build | | | | |

Minimum coverage where relevant:

- happy path;
- each meaningful boundary;
- invalid input/data;
- interruption;
- cleanup/reset;
- dependency interaction;
- high-risk regression;
- performance/readability case.

## 14. Manual playtest or operational smoke plan

Required for camera, targeting, timing, feel, readability, enemy behavior, tuning, export, or workflows that cannot be fully asserted.

- **Build/candidate:**
- **Tester:**
- **Hardware/input:**
- **Scenario:**
- **Duration/repetitions:**
- **Comparison variants:**
- **Rubric/measurements:**
- **Pass conditions:**
- **Stop/failure conditions:**

Write `Not required` only with a specific machine-verifiability justification.

## 15. Performance and resource budget

Define relevant limits and measurement method:

- per-frame work/queries;
- allocations;
- node/object counts;
- startup/build/export budget;
- frame-time or latency target;
- measurement scenario and artifact.

Use `Not required` only with justification.

## 16. Provenance

List every new project-owned and external file/source. External material must already have manifest/provenance/license proof before use.

| File/source | Owner/author | License/status | Manifest/provenance entry |
|---|---|---|---|
| | | | |

## 17. Rollback plan

Explain how to revert or disable the feature without damaging passed dependencies. State data/scene migration rollback when relevant.

## 18. Definition of Done

### 18.1 Universal DoD

- [ ] Dependencies remain PASS.
- [ ] Intended outcome and acceptance summary are demonstrated.
- [ ] Every in-scope behavior and deliverable is complete.
- [ ] Full diff passes path/scope audit.
- [ ] Explicit non-goals and forbidden paths remain absent.
- [ ] Mandatory automated cases pass.
- [ ] Required manual playtest/operational smoke passes.
- [ ] Affected regressions pass.
- [ ] Architecture/state ownership matches accepted contracts.
- [ ] Required debug/observability exists.
- [ ] Required performance evidence passes or is validly not required.
- [ ] Provenance validation and notices are complete.
- [ ] Spec, ADRs, docs, and handoff match behavior.
- [ ] Test/playtest/review evidence identifies the reviewed candidate and is not stale.
- [ ] Review report exists.
- [ ] Zero open BLOCKER or MAJOR findings remain.
- [ ] Every blocking fix is retested and reviewer-verified.
- [ ] `PROJECT_STATUS.json` is truthful and synchronized.
- [ ] Governance and all available project checks pass.
- [ ] Required remote CI passes after delivery.

### 18.2 Feature-specific DoD

Copy every catalog/ADR/feature-specific acceptance item here. Do not remove universal items.

- [ ] ...

### 18.3 DoD audit

| DoD item | Evidence | Result |
|---|---|---|
| | | PASS/FAIL/N/A with justification |

- **Auditor/reviewer:**
- **Audit date:**
- **Verdict:** COMPLETE | INCOMPLETE | BLOCKED

## 19. Evidence

- Test report:
- Playtest/smoke report:
- Review report:
- Benchmark/logs/artifacts:
- Scope-audit evidence:
- Candidate/tested commit:
- Delivery commit:
- Remote CI run:

## 20. Review sign-off

- **Review type:** INDEPENDENT | HUMAN | SELF-REVIEW
- **Reviewer:**
- **Reviewed candidate:**
- **Open BLOCKER:**
- **Open MAJOR:**
- **Open MINOR:**
- **Verdict:** PASS | CHANGES_REQUIRED | BLOCKED
- **Recommended next state:** PASS | FIXING | BLOCKED

## 21. Work log

### YYYY-MM-DD — Agent/session

- Task mode/state:
- Definition of Ready/Done status:
- Scope changes/decisions:
- Changes:
- Commands/tests/playtests:
- Findings/fixes:
- Risks/blockers:
- Exact next action:
