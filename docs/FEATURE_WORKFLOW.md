# Feature Workflow — Readiness, Scope Contract, and Definition of Done

**Status:** canonical feature-delivery contract

This document answers three questions for every feature:

1. **May work start?** — Definition of Ready.
2. **What exactly may change?** — Scope Contract.
3. **What must be true before PASS?** — Definition of Done.

It complements `FEATURE_CATALOG.md`, the active feature spec, `EXECUTION_PROTOCOL.md`, `TEST_STRATEGY.md`, and `REVIEW_PROTOCOL.md`. It does not replace product scope or architecture decisions.

## 1. Feature packet

Every feature is represented by one coherent packet:

| Artifact | Purpose |
|---|---|
| Catalog entry | Stable ID, dependency, deliverables, mandatory proof, high-level PASS condition |
| Feature spec | Implementation-ready contract, scope boundaries, tests, DoD, rollback |
| Project status | Current phase/feature state and evidence links |
| Accepted ADRs | Material decisions and approved scope/architecture changes |
| Test evidence | Exact commands, cases, environments, failures, fixes, and results |
| Playtest evidence | Human observations for feel/readability/timing when required |
| Review evidence | Scope, correctness, architecture, provenance, and DoD verdict |
| Handoff | Exact current state and next legal action |

Chat history, memory, and verbal summaries are not part of the authoritative packet.

## 2. Definition of Ready

A feature may move from `PLANNED` to `READY` only when all items below are true.

### 2.1 Dependency readiness

- Every catalog dependency is `PASS`.
- Required earlier phase gates remain valid.
- No unresolved upstream finding invalidates the feature assumptions.

### 2.2 Outcome readiness

The spec defines:

- one clear player-visible or project-operational outcome;
- why the feature exists now;
- a concise acceptance summary that can be demonstrated;
- feature-specific success and failure conditions.

“Implement system X” alone is not an outcome. State what becomes observably possible and how success is recognized.

### 2.3 Scope readiness

The spec contains a complete Scope Contract:

- in-scope behavior;
- concrete deliverables;
- allowed paths;
- conditional paths;
- forbidden paths;
- explicit non-goals;
- architecture touch points;
- change budget and complexity constraints;
- third-party/provenance constraints.

### 2.4 Test readiness

The spec defines before code:

- stable test case IDs;
- happy path, boundaries, failures, interruption, cleanup, reset, and regression coverage;
- manual playtest script when the feature affects camera, targeting, timing, readability, enemy behavior, tuning, or feel;
- required performance evidence;
- exact evidence files expected at completion.

### 2.5 Operational readiness

- Required tools and legal assets are available.
- State ownership and debug visibility are defined.
- Rollback is defined.
- Builder and reviewer roles are named or intentionally unassigned.
- No placeholder, contradiction, “TBD”, or hidden future-phase dependency remains.

### 2.6 Readiness review

A clean-context reviewer checks the complete spec against the catalog, charter, gameplay contract, architecture, ADRs, tests, and provenance policy.

Readiness verdicts:

- `READY`: zero open `BLOCKER` or `MAJOR`; implementation may start.
- `CHANGES_REQUIRED`: spec is incomplete or ambiguous; remain `PLANNED`.
- `BLOCKED`: missing dependency, decision, legal proof, tool, or testability.

No implementation begins before the spec and `PROJECT_STATUS.json` both say `READY`.

## 3. Scope Contract

The active feature spec is a contract, not a suggestion.

### 3.1 Outcome boundary

Define the smallest coherent outcome the feature must deliver. The outcome must be narrow enough to test and review independently but meaningful enough to advance the vertical slice.

### 3.2 In-scope behavior

List every behavior that must exist. Use observable language:

- what input or condition occurs;
- what state changes;
- what output or feedback appears;
- what failure behavior is expected;
- what cleanup/reset behavior is required.

### 3.3 Deliverables

List concrete files, scenes, resources, tests, evidence, decisions, or build artifacts expected from the feature. Deliverables are a ceiling, not permission to add adjacent systems.

### 3.4 Path contract

Classify repository paths:

#### Allowed paths

Paths expected to change for the feature. Prefer exact paths or narrow globs.

#### Conditional paths

Paths that may change only when the spec names a specific reason. Every conditional-path edit must be explained in the work log and reviewed.

Examples:

- shared test helper needed by a new scenario;
- asset manifest for an approved project-owned file;
- a canonical doc changed through an accepted ADR.

#### Forbidden paths

Paths or subsystems the feature must not touch. Include future-phase systems and known scope traps.

If no path is listed, it is not automatically allowed. The builder must justify it before editing.

Until machine path enforcement exists, the builder and reviewer manually compare the complete diff with this path contract. The scope audit is mandatory evidence.

### 3.5 Explicit non-goals

State tempting nearby work that must not be implemented. Non-goals protect the project against “while already here” expansion.

### 3.6 Change budget

Record constraints appropriate to the feature, such as:

- one character/weapon/enemy variant;
- no new singleton or plugin;
- no public generic framework;
- no new external dependency;
- maximum acceptable per-frame query/allocation pattern;
- no migration of unrelated code;
- no final art or content production.

A change budget is a complexity boundary, not a target to consume.

### 3.7 Architecture touch points

Name each existing component the feature may change and why responsibility belongs there. New components must have a current acceptance need.

### 3.8 Scope-change classification

Before expanding work, classify the proposal:

#### Clarification

Makes accepted behavior more precise without changing outcome, dependency, path boundary, architecture, proof, or non-goal.

Action: update spec/work log before continuing.

#### Minor scope adjustment

Changes implementation detail within the same outcome and architecture boundary; may add or alter tests but does not change product intent or phase dependency.

Action: update scope/test/review sections and obtain readiness-review acknowledgement before continuing.

#### Material scope change

Changes any of:

- product behavior or gameplay pillar;
- feature/phase dependency;
- protected architecture or state authority;
- allowed/forbidden subsystem boundary;
- proof burden or PASS meaning;
- explicit non-goal;
- third-party/license policy;
- platform or content scope.

Action: stop implementation and obtain an owner-accepted ADR. Update every affected canonical file before resuming.

Never rewrite scope after implementation merely to legitimize accidental changes.

## 4. End-to-end feature flow

## Step 0 — Select the next legal feature

Read `PROJECT_STATUS.json`, dependency graph, phase order, and open findings. Do not select work by convenience alone.

Output:

- chosen feature ID;
- dependency check;
- exact reason it is next;
- confirmation no later-phase work is being activated.

## Step 1 — Build the feature packet

Create or complete the feature spec from `docs/templates/FEATURE_SPEC.md`. Link catalog, ADRs, architecture, tests, and provenance requirements.

Output: complete draft feature packet.

## Step 2 — Readiness review

Review Definition of Ready and Scope Contract before code.

Output:

- readiness verdict;
- open ambiguities or blockers;
- final accepted file scope and DoD.

Only a `READY` verdict permits implementation.

## Step 3 — Implement narrowly

Move logically to `IN_PROGRESS` and implement only accepted scope.

Rules:

- preserve an end-to-end playable or operational thread;
- add tests alongside behavior;
- keep debug visibility current;
- record surprising constraints;
- put future ideas in backlog;
- stop when material scope changes appear.

## Step 4 — Freeze the candidate

When all planned behavior is present:

- stop adding features;
- record the candidate commit/worktree identity;
- produce a full changed-file list;
- perform the builder scope audit;
- verify no accidental non-goal or future-phase work exists.

Only bug fixes, test fixes, and evidence updates are allowed after candidate freeze unless the spec re-enters readiness review.

## Step 5 — Test

Move logically to `TESTING` and execute the feature test matrix plus affected regressions.

Testing must distinguish:

- automated invariant proof;
- manual playtest for subjective/player-facing qualities;
- performance/build evidence at specified gates;
- provenance/static checks.

Record exact commands, environment, case IDs, results, failures, fixes, artifacts, and known limitations.

## Step 6 — Implementation review

Move logically to `REVIEW` only after mandatory testing passes.

Reviewer audits:

- acceptance reproduction;
- scope contract and full diff;
- non-goals/forbidden paths;
- correctness and edge cases;
- architecture/state ownership;
- tests and evidence integrity;
- performance and provenance;
- universal and feature-specific DoD.

Verdicts:

- `PASS`: no open `BLOCKER` or `MAJOR`, all mandatory proof valid.
- `CHANGES_REQUIRED`: fixable blocking finding or stale/missing evidence.
- `BLOCKED`: cannot safely resolve without an external decision/dependency/proof.

Conditional PASS is forbidden.

## Step 7 — Fix, retest, and rereview

Any `BLOCKER` or `MAJOR` moves the feature to `FIXING`.

For each finding:

1. record root cause;
2. add regression coverage when feasible;
3. make the smallest correct fix;
4. rerun direct and affected tests;
5. refresh evidence;
6. reviewer verifies the fix;
7. return to DoD audit.

Do not weaken criteria to obtain PASS.

## Step 8 — Definition of Done audit

Complete every universal DoD item and every feature-specific acceptance item. Each checked item must point to behavior, test, playtest, review, artifact, or documented non-applicability.

Unchecked mandatory items prevent PASS.

## Step 9 — Prepare batched delivery

Normal delivery unit: one completed feature or one approved documentation package.

- amend/squash noisy local commits;
- prefer one atomic commit;
- when evidence must reference an exact candidate SHA, use candidate commit plus evidence/status commit, pushed together once;
- run all available checks before push;
- ensure status and handoff are truthful;
- do not push intermediate workflow states.

## Step 10 — Remote verification

Push once. Remote CI validates the delivered commit range.

If CI passes, delivery is confirmed.

Before integration, failed required CI blocks release and returns the unmerged candidate to its legal fixing/retest loop. After integration, follow ADR-0015 section 6: quarantine the exact integrated SHA, block ordinary starts/releases and dependents, preserve historical status/evidence, and require independently verified recovery plus recorded owner clearance. Only proven infrastructure-only recovery on the unchanged SHA may use an identical-SHA rerun without a follow-up push; code/evidence repair requires a fresh prior-base owner decision and reviewed delivery. Unknown or unavailable evidence is not PASS.

Never ignore a failed required check because local tests passed.

## Step 11 — Close and activate the next feature

After PASS:

- freeze feature evidence;
- update status and handoff;
- leave future ideas in backlog;
- select only the next dependency-safe feature;
- write/complete its spec and readiness review before implementation.

## 5. Universal Definition of Done

Every feature must satisfy this table. A feature spec may add stricter criteria but may not remove these without an accepted ADR.

| Area | Required condition |
|---|---|
| Dependencies | All dependencies remain PASS and no earlier invariant is knowingly broken |
| Outcome | Acceptance summary is demonstrably true |
| Scope completeness | Every in-scope behavior and deliverable is complete |
| Scope fidelity | Full diff matches allowed/conditional paths; forbidden paths and non-goals remain absent |
| Correctness | Happy path, boundaries, failure, interruption, cleanup, reset, and relevant multi-entity cases behave as specified |
| Automated tests | All mandatory feature cases and affected regressions pass |
| Manual validation | Required playtest/smoke scenarios pass with recorded observations |
| Architecture | Responsibility, state authority, data flow, and spike/production boundaries match accepted contracts |
| Observability | Required debug state, IDs, timing windows, logs, and errors are inspectable |
| Performance | Feature-specific budgets/measurements pass or are explicitly not required by spec |
| Provenance | Every new external/project-owned asset or imported source is documented and allowed |
| Documentation | Spec, ADRs, data contracts, known limitations, and handoff match implementation |
| Review | Formal report exists with zero open BLOCKER or MAJOR findings |
| Fix verification | Every blocking fix has direct and affected retest evidence and reviewer verification |
| Evidence integrity | Test/playtest/review evidence identifies the reviewed candidate and is not stale |
| Status | Spec and `PROJECT_STATUS.json` agree; blockers are empty; next action is explicit |
| Delivery | Local checks pass; batched commit history is understandable; required remote CI passes |

## 6. Feature-specific Definition of Done

Feature-specific DoD is the union of:

1. catalog `Deliverables`;
2. catalog `Mandatory proof`;
3. catalog `PASS when`;
4. active feature spec acceptance checklist;
5. accepted ADR consequences;
6. mandatory test/playtest/performance/provenance requirements.

No single list overrides the others by omission. The stricter applicable requirement wins unless an accepted ADR changes it.

## 7. Phase Definition of Done

A phase may pass only when:

- every non-deferred feature is PASS;
- each deferral has an owner-accepted ADR and repaired dependencies;
- integrated phase scenarios pass;
- earlier phase invariants are rechecked;
- architecture/provenance/backlog drift is reviewed;
- open MINOR findings are resolved or explicitly tracked and accepted;
- phase gate report and verified commit exist;
- required CI/build/export checks pass.

A collection of feature reports is not enough; the phase must work as an integrated product slice.

## 8. Documentation-first rule

When the active task is planning, review, or governance:

- do not create gameplay code;
- do not silently mark a production feature `READY`;
- improve contradictions, scope contracts, DoR, DoD, evidence plans, and review rules first;
- keep status truthful;
- deliver the documentation package as one reviewed commit/push when complete.

## 9. Manual enforcement disclosure

The current governance validator enforces goal lock, dependencies, state transitions, required evidence paths, provenance, and several architecture rules. It does not yet semantically understand every scope statement or checkbox.

Therefore these remain mandatory manual gates until machine support exists:

- full-diff comparison to allowed/conditional/forbidden paths;
- confirmation every mandatory DoD item is supported by evidence;
- semantic detection of future-phase behavior hidden inside an allowed directory;
- judgment that subjective feel/readability criteria are genuinely satisfied.

Agents must not claim these checks are automated when they are not.

## 10. Minimal feature handoff

```text
Feature/state:
Definition of Ready result:
Scope contract summary:
Candidate/tested commit:
Changed files and scope-audit result:
Test/playtest results:
Review findings and fix verification:
Definition of Done result:
Risks/blockers:
Exact next action:
```

## ADR-0015 evidence and operational closure

New PASS records use the canonical exact-identity templates and explicit mandatory case results. Evidence and status must resolve at the same exact snapshot. Prior unchanged historical tuples are preserved, not a source for new completion claims. Use the QA/review/release Skills in [the Skill index](skills/INDEX.md) and the separately owner-approved CI quarantine/recovery policy in ADR-0015 section 6. A repository-wide pause blocks ordinary feature starts and releases, including transitive dependents. Only a separately authorized recovery may proceed; never rewrite historical PASS solely to clear the operational gate.

For forward completion, a `NOT_REQUIRED` manual result must be explicitly permitted by the actual feature spec. In its `## 11. Manual validation` (or `## Manual validation`) section record `- **Manual validation:** NOT_REQUIRED` and a nonempty `- **Manual justification:** <specific machine-verifiability reason>`; gate reason must match. A mandatory manual feature, physical operational smoke, or explicit human/manual Layer E test case cannot be waived by that marker. Use PASS with actual required manual case evidence instead. New status evidence lists contain exactly the distinct role reports in the gate: test, review/scope/DoD, manual and canonical gate. Put supplementary artifact references in the appropriate report, not as unrelated status links. Legacy exact tuples retain their approved historical supplements.

Manual-case classification follows the declared `Case ID` and `Layer` headers, not fixed column positions. Use a complete, unique case matrix for forward completion. Both the current six-column template and the earlier case/layer/setup/expected layout are supported; any designated Layer E (including combined layers), explicit manual, physical or playtest case needs a matching PASS row in the manual report. A malformed or incomplete case matrix cannot justify a waiver.

Forward manual-case proof must be nonempty, visible and cover exactly the gate's required case IDs. A raw ID hidden in a comment/fence or mentioned outside a case row is not a declared case. Named or inline-formatted Layer E, combined codes (including comma-separated codes), and explicit human/manual/physical/playtest layers require manual PASS coverage. Machine-only cases with an explicit consistent opt-out remain eligible for NOT_REQUIRED.
