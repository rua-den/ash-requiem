# Review Protocol — ASH REQUIEM Combat Lab v1

**Status:** protected

Review is a product and correctness gate, not a style ritual. A reviewer must determine whether the feature proves its acceptance contract without introducing drift, hidden debt, legal risk, or regressions.

## 1. Reviewer independence

Preferred order:

1. separate reviewer agent/model/session with no implementation context except repository evidence;
2. separate human reviewer;
3. same agent in a clean context, explicitly labelled `SELF-REVIEW`.

The builder may explain decisions but may not suppress or close findings without evidence.

## 2. Required review inputs

The reviewer reads:

- `PROJECT_CHARTER.md`;
- `GAMEPLAY_CONTRACT.md`;
- `PROJECT_STATUS.json`;
- active feature spec;
- relevant accepted ADRs;
- `ARCHITECTURE.md`;
- test report and manual playtest report;
- changed code/data/assets;
- direct and affected tests;
- previous open findings.

Reviewing only the diff without the feature contract is invalid.

## 3. Review dimensions

### 3.1 Goal and scope

- Does the change advance the active feature?
- Did it add future-phase behavior, speculative abstraction, content, or unrelated cleanup?
- Does it preserve explicit non-goals?
- Is the status truthful?

### 3.2 Gameplay contract

- Does behavior preserve player intent, readability, authored commitment, and the offense/precision balance?
- Are timing and target rules explicit?
- Does a shortcut undermine later required behavior?
- Are failure states understandable?

### 3.3 Correctness and edge cases

- Are state transitions complete?
- What happens on interruption, target death, scene reset, pause/hitstop, invalid data, and repeated input?
- Are boundaries tested?
- Could one attack double-hit?
- Is deterministic behavior preserved?

### 3.4 Architecture

- Is responsibility placed in the correct component?
- Did code couple combat to art hierarchy, UI, or spike code?
- Is authoritative state singular and inspectable?
- Was a generic framework introduced without current need?
- Are dependencies and signals clear?

### 3.5 Testing and evidence

- Do tests prove acceptance rather than implementation details only?
- Are mandatory manual qualities actually playtested?
- Is the tested commit the reviewed commit?
- Are failures, seeds, environments, and tolerances recorded?
- Is any test flaky, skipped, or weakened?

### 3.6 Performance

- Is expensive work bounded and justified?
- Are per-frame searches, allocations, physics queries, and debug work controlled?
- Is performance evidence required for this feature present?
- Are optimizations evidence-driven rather than speculative?

### 3.7 Legal and provenance

- Is every new external file registered before use?
- Do license terms allow intended commercial use?
- Are notices and source references preserved?
- Did GDQuest art or Axis material enter the repository?

### 3.8 Operability and handoff

- Can the next agent understand state and next action?
- Are debug tools adequate?
- Are errors actionable?
- Are docs and status synchronized with behavior?

## 4. Finding severity

### BLOCKER

Use when the feature cannot safely pass, including:

- illegal or unknown-license material;
- contradiction with protected goal or accepted ADR;
- data loss/corruption/security concern;
- fundamentally wrong combat authority/state model;
- no reliable way to test the acceptance criterion;
- feature marked PASS without mandatory proof;
- production dependency on disposable spike code.

### MAJOR

Use for:

- unmet acceptance criterion;
- likely player-visible correctness defect;
- serious regression risk;
- missing mandatory automated/manual test;
- important architecture-boundary violation;
- accidental Issen/target/hit behavior in required scenarios;
- reproducible stuck state;
- significant undocumented scope expansion.

### MINOR

Use for bounded issues that do not invalidate the feature:

- maintainability defect with low immediate risk;
- unclear naming or documentation;
- missing non-mandatory edge test;
- small tuning/readability issue outside gate limits.

MINOR findings must be resolved, explicitly accepted into known issues, or tracked before phase PASS.

### NOTE

Use for observations, questions, or future ideas. Notes do not authorize scope expansion.

## 5. Review procedure

1. Verify feature ID, state, dependencies, and reviewed commit.
2. Reproduce the primary acceptance scenario.
3. Run or inspect mandatory automated tests.
4. Execute high-risk negative and boundary scenarios.
5. Inspect implementation and data ownership.
6. Inspect provenance and changed assets.
7. Compare changed files with allowed feature scope.
8. Write findings with reproduction, expected/actual behavior, risk, and required resolution.
9. Issue verdict: `PASS`, `CHANGES_REQUIRED`, or `BLOCKED`.
10. Record exact commit and evidence links.

## 6. Finding format

```text
ID: <feature-id>-R<number>
Severity: BLOCKER | MAJOR | MINOR | NOTE
Area: scope | gameplay | correctness | architecture | tests | performance | provenance | handoff
Location: file/path:line or scenario
Expected:
Actual:
Reproduction/evidence:
Risk:
Required resolution:
Status: OPEN | FIXED_PENDING_RETEST | VERIFIED | ACCEPTED_KNOWN_ISSUE
Verified commit:
```

## 7. Review verdict rules

- `PASS`: zero open BLOCKER/MAJOR; mandatory evidence valid; acceptance met.
- `CHANGES_REQUIRED`: at least one fixable BLOCKER/MAJOR or stale/missing evidence.
- `BLOCKED`: cannot proceed safely without a decision, dependency, legal proof, or test capability.

The reviewer cannot grant a conditional PASS.

## 8. Fix verification

A finding closes only when:

- root cause is addressed;
- regression coverage is added where feasible;
- direct and affected tests pass;
- reviewer verifies on the fix commit;
- report records `VERIFIED` and commit.

A code change alone is `FIXED_PENDING_RETEST`, not closed.

## 9. Feature-specific review emphasis

- **P0:** instructions are unambiguous, validator cannot be trivially bypassed, legal policy is conservative.
- **P1:** comparison is fair, spike shortcuts are isolated, decisions cite evidence rather than taste.
- **P2:** state ownership, timing authority, testability, deterministic boundaries.
- **P3:** responsiveness, commitment, target stability, multi-enemy fairness.
- **P4:** height readability, camera behavior, target continuity, anti-infinite rules.
- **P5:** accidental-trigger resistance, risk/reward distinction, legal Chain Issen targets, offense remains relevant.
- **P6:** style anti-exploit behavior, presentation does not hide mechanics, measured performance.
- **P7:** integration, reset cleanliness, package behavior, full goal acceptance.

## 10. Phase review

A phase review additionally checks:

- features work together, not only independently;
- earlier phase invariants remain true;
- tuning changes did not invalidate old evidence;
- architecture has not drifted through repeated small exceptions;
- backlog has not leaked into production;
- known MINOR issues are honestly tracked;
- provenance remains complete.

## 11. Review anti-patterns

Invalid review behavior includes:

- “looks good” without scenarios;
- reviewing tests but not behavior;
- reviewing behavior but not scope/license;
- accepting a missing test because implementation seems simple;
- downgrading findings to obtain PASS;
- comparing only against another game rather than this project's contract;
- suggesting future features as if they were current defects;
- approving a different commit from the one tested.
