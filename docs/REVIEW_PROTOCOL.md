# Review Protocol — ASH REQUIEM Combat Lab v1

**Status:** protected

Review is a product, scope, and correctness gate—not a style ritual. A reviewer determines whether a feature was ready to start, stayed inside its Scope Contract, proves its acceptance contract, satisfies Definition of Done, and introduces no hidden drift, debt, legal risk, or regression.

## 1. Review stages

Every feature has two distinct review stages.

### Stage A — Readiness review

Occurs before implementation.

Purpose:

- validate Definition of Ready;
- remove ambiguity before code;
- approve outcome, scope, paths, non-goals, architecture touch points, test plan, playtest, provenance, rollback, and DoD.

Verdicts:

- `READY`: zero open BLOCKER/MAJOR; implementation may start.
- `CHANGES_REQUIRED`: feature remains PLANNED.
- `BLOCKED`: missing dependency, decision, legal proof, tool, or testability.

### Stage B — Implementation/DoD review

Occurs after the candidate is frozen and mandatory tests pass.

Purpose:

- reproduce acceptance;
- audit full diff against scope;
- inspect correctness, architecture, tests, evidence, performance, provenance, and handoff;
- verify every universal and feature-specific DoD item.

Verdicts:

- `PASS`
- `CHANGES_REQUIRED`
- `BLOCKED`

A conditional PASS is forbidden.

## 2. Reviewer independence

Preferred order:

1. separate reviewer agent/model/session with no implementation context except repository evidence;
2. separate human reviewer;
3. same agent in a clean context, explicitly labelled `SELF-REVIEW`.

The builder may explain decisions but may not suppress or close findings without evidence.

## 3. Required review inputs

The reviewer reads:

- `PROJECT_CHARTER.md`;
- `GAMEPLAY_CONTRACT.md`;
- `PLAN_REVIEW.md`;
- `FEATURE_WORKFLOW.md`;
- `PROJECT_STATUS.json`;
- catalog entry and active feature spec;
- relevant accepted ADRs;
- `ARCHITECTURE.md`;
- test/playtest/benchmark/provenance evidence;
- complete changed-file list and full diff;
- previous open findings.

Reviewing only selected files or only the diff without the contract is invalid.

## 4. Readiness review checklist

The reviewer verifies:

- dependencies are PASS;
- feature is the next legal step;
- intended outcome is observable;
- acceptance summary is demonstrable;
- catalog requirements are reconciled;
- in-scope behavior and deliverables are complete;
- allowed/conditional/forbidden paths are precise;
- non-goals and change budget block obvious drift;
- architecture/state ownership is explicit;
- test IDs cover required scenarios;
- manual playtest/smoke is defined where needed;
- performance/provenance/rollback are defined;
- DoD is complete;
- no placeholder, contradiction, hidden future dependency, or untestable criterion remains.

Any missing mandatory item is at least MAJOR.

## 5. Implementation review dimensions

### 5.1 Goal and scope

- Does the change advance only its own lane's feature, and nothing that belongs to another lane or a later phase?
- With parallel lanes, was the candidate rebased on the latest integrated main and fully retested, with evidence naming the post-rebase SHA?
- Did implementation start from a valid READY packet?
- Does every changed path fit allowed or justified conditional scope?
- Did forbidden paths or future-phase behavior appear?
- Were non-goals preserved?
- Was the spec changed after implementation to excuse accidental work?
- Is status truthful?

### 5.2 Gameplay contract

- Does behavior preserve player intent, readability, authored commitment, and offense/precision balance?
- Are timing and target rules explicit?
- Does a shortcut undermine later required behavior?
- Are failure states understandable?

### 5.3 Correctness and edge cases

- Are state transitions complete?
- What happens on interruption, target death, scene reset, pause/hitstop, invalid data, repeated input, and boundary cases?
- Could one attack double-hit?
- Is deterministic behavior preserved?
- Is cleanup complete after failure or restart?

### 5.4 Architecture

- Is responsibility placed in the correct component?
- Did code couple combat to art hierarchy, UI, or spike code?
- Is authoritative state singular and inspectable?
- Was a generic framework introduced without current need?
- Are dependencies and signals clear?
- Does P2 preserve an end-to-end vertical thread?

### 5.5 Tests and evidence

- Does every required test ID have a result?
- Do tests prove acceptance rather than implementation details only?
- Are mandatory manual qualities actually playtested?
- Is the tested candidate the reviewed candidate?
- Are failures, seeds, environments, tolerances, fixes, and limitations recorded?
- Is any mandatory test flaky, skipped, weakened, or stale?

### 5.6 Performance

- Is expensive work bounded and justified?
- Are per-frame searches, allocations, physics queries, and debug work controlled?
- Is required evidence present?
- Are optimizations evidence-driven rather than speculative?

### 5.7 Legal and provenance

- Is every new external/project-owned file registered before use?
- Do terms allow intended commercial use?
- Are notices/source references preserved?
- Did excluded GDQuest art or Axis material enter the repository?

### 5.8 Operability and handoff

- Can the next agent understand current state and next action?
- Are debug tools adequate?
- Are errors actionable?
- Are docs/status/evidence synchronized with behavior?

### 5.9 Definition of Done

For every universal and feature-specific DoD item, the reviewer records:

- supporting evidence;
- PASS/FAIL/N/A;
- justification for N/A;
- stale or missing proof.

A general “looks good” cannot replace this audit.

## 6. Full-diff scope audit

The reviewer must compare the complete diff with the path contract.

For every changed path, classify:

- `ALLOWED`
- `CONDITIONAL_JUSTIFIED`
- `OUT_OF_SCOPE`
- `FORBIDDEN`

The review report must list all conditional/out-of-scope/forbidden paths and resolution.

Semantic drift inside an allowed directory still counts as scope drift. Examples:

- player logic hidden under `bootstrap/`;
- future soul code hidden in a generic combat utility;
- unrelated refactor inside an allowed shared file;
- framework hooks with no current acceptance consumer.

Lane ownership (ADR-0032) is machine-checked only at path level. This manual audit stays mandatory.

For an explicitly owner-accepted maintenance grant, the default human route requires a distinct eligible GitHub `APPROVED` PullRequestReview and separate owner comment; REST identity/body/time must be reconciled with the authenticated GraphQL PullRequestReview node at attestation and immediately pre-merge, including null `lastEditedAt`, false `includesCreatedEdit` and zero edits. The only alternate route is the exact `- **Authorized review mode:** solo-advisor` header on a newly published maintenance ADR. Solo uses two separate owner-authenticated REST IssueComments, advisor report then owner approval, and both comment IDs must be reconciled with authenticated GraphQL IssueComment nodes with matching author/body/timestamps, null `lastEditedAt`, false `includesCreatedEdit` and zero `userContentEdits.totalCount`; markers bind grant, repository, PR, base, head, candidate tree and advisor session or reviewer/artifact SHA-256. Unknown, duplicate, historical or feature-grant uses are rejected. ADR-0035's bootstrap is one-use and does not relax scope, prior-base, review-integrity, CI, merge or grant-consumption gates.

### Tier L patch review

For a Tier L patch, the reviewer confirms all of the following, or reclassifies the change as Tier F:

- the patch record names the PASS feature, the changed presentation or data files and the reason;
- the feature's existing deterministic replay shows identical authoritative state at every tick of every required render cap, compared with the last PASS baseline;
- the visual change is inspected in native footage;
- no timing, hitbox, motor, input, action or targeting data changed.

## 7. Finding severity

### BLOCKER

Use when the feature cannot safely pass, including:

- illegal or unknown-license material;
- contradiction with protected goal/ADR;
- data loss/corruption/security concern;
- fundamentally wrong authority/state model;
- no reliable way to test acceptance;
- feature marked PASS without mandatory proof;
- production dependency on disposable spike code;
- material scope change without owner-accepted ADR.

### MAJOR

Use for:

- unmet acceptance or DoD item;
- implementation before readiness;
- out-of-scope or forbidden-path change;
- likely player-visible correctness defect;
- serious regression risk;
- missing mandatory automated/manual test;
- important architecture violation;
- accidental Issen/target/hit behavior in required scenarios;
- reproducible stuck state;
- stale or mismatched evidence;
- significant undocumented scope expansion.

### MINOR

Use for bounded issues that do not invalidate the feature:

- low-risk maintainability defect;
- unclear naming/documentation;
- missing non-mandatory edge test;
- small tuning/readability issue outside gate limits.

MINOR findings must be resolved, explicitly accepted as known issues, or tracked before phase PASS.

### NOTE

Observation, question, or future idea. Notes do not authorize scope expansion.

## 8. Review procedure

### Readiness review

1. Verify feature ID, dependency order, and status.
2. Reconcile catalog, spec, ADRs, architecture, tests, and provenance.
3. Audit Scope Contract and DoD completeness.
4. Challenge ambiguity and hidden future work.
5. Issue readiness verdict and findings.
6. Set READY only when blocking findings are closed.

### Implementation review

1. Verify feature ID, candidate, and evidence identity.
2. Reproduce primary acceptance scenario.
3. Run/inspect mandatory automated tests.
4. Execute high-risk negative/boundary scenarios.
5. Audit full diff against scope/path contract.
6. Inspect implementation/data ownership.
7. Inspect provenance and changed assets.
8. Audit every DoD item.
9. Write findings with expected/actual/risk/resolution.
10. Issue verdict and recommended next state.

## 9. Finding format

```text
ID: <feature-id>-R<number>
Severity: BLOCKER | MAJOR | MINOR | NOTE
Stage: READINESS | IMPLEMENTATION | FIX_VERIFICATION | PHASE_GATE
Area: readiness | scope | gameplay | correctness | architecture | tests | performance | provenance | handoff | DoD
Location: file/path:line or scenario
Expected:
Actual:
Reproduction/evidence:
Risk:
Required resolution:
Status: OPEN | FIXED_PENDING_RETEST | VERIFIED | ACCEPTED_KNOWN_ISSUE
Verified candidate/commit:
```

## 10. Verdict rules

### Readiness

- `READY`: zero open BLOCKER/MAJOR; packet complete.
- `CHANGES_REQUIRED`: fixable ambiguity/incompleteness.
- `BLOCKED`: external dependency/decision/proof missing.

### Implementation

- `PASS`: zero open BLOCKER/MAJOR; mandatory evidence and DoD valid.
- `CHANGES_REQUIRED`: fixable blocking finding or stale/missing evidence.
- `BLOCKED`: cannot proceed safely without external resolution.

Reviewer cannot grant conditional PASS.

## 11. Fix verification

A finding closes only when:

- root cause is addressed;
- regression coverage is added where feasible;
- direct and affected tests pass;
- evidence is refreshed;
- reviewer verifies on the fix candidate;
- report records `VERIFIED`.

A code change alone is `FIXED_PENDING_RETEST`, not closed.

## 12. Feature-specific emphasis

- **P0:** instructions unambiguous, readiness/scope/DoD process usable, validator not trivially bypassed, legal policy conservative.
- **P1:** fair comparison, licensed/project-owned placeholder motion, spike shortcuts isolated, decisions evidence-based.
- **P2:** end-to-end vertical thread, state ownership, timing authority, testability, deterministic boundaries.
- **P3:** responsiveness, commitment, target stability, multi-enemy fairness.
- **P4:** height readability, camera behavior, target continuity, anti-infinite rules.
- **P5:** accidental-trigger resistance, risk/reward distinction, legal Chain Issen targets, offense remains relevant.
- **P6:** style anti-exploit behavior, presentation does not hide mechanics, measured performance.
- **P7:** integration, reset cleanliness, package behavior, full goal acceptance.

## 13. Phase review

Phase review additionally checks:

- features work together;
- earlier invariants remain true;
- tuning did not invalidate old evidence;
- architecture did not drift through repeated exceptions;
- backlog did not leak into production;
- known MINOR issues are honestly tracked;
- provenance remains complete;
- phase gate DoD is fully evidenced.

## 14. Review anti-patterns

Invalid review behavior includes:

- “looks good” without scenarios/DoD audit;
- reviewing selected files but not full diff;
- reviewing tests but not behavior/scope;
- accepting missing proof because implementation seems simple;
- downgrading findings to obtain PASS;
- changing scope after the fact to fit the diff;
- suggesting future features as current defects;
- approving a different candidate from the one tested;
- claiming manual scope/semantic checks are automated when they are not.
