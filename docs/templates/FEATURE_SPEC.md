# <FEATURE-ID> — <Feature title>

- **Phase:**
- **Status:** PLANNED
- **Owner/builder:**
- **Reviewer:**
- **Dependencies:**
- **Referenced ADRs:**
- **Allowed paths:**
- **Created:**
- **Last updated:**

## 1. Purpose

Describe the player-visible or project-operational outcome. Explain why this feature exists now.

## 2. Acceptance summary

One paragraph stating what must be demonstrably true for PASS.

## 3. In scope

- ...

## 4. Explicit non-goals

- ...

## 5. Preconditions

- Every dependency is PASS.
- Required engine/tools/assets exist.
- Relevant prior regression suites are green.
- No unresolved licensing question exists.

Add feature-specific preconditions.

## 6. Design and behavior contract

Define inputs, outputs, states, transitions, timing basis, target/eligibility rules, failure behavior, cleanup, and player feedback. Link protected docs instead of rewriting them inconsistently.

## 7. State ownership and architecture

| Responsibility/state | Owner | Consumers | Persistence/lifetime |
|---|---|---|---|
| | | | |

List touched components and why the change belongs there.

## 8. Data contract

Define resources, fields, valid ranges, defaults, validation errors, migration, and debug representation.

## 9. Edge and failure cases

- interruption during each phase;
- target death/disable/invalidation;
- scene reset/restart;
- pause/hitstop interaction;
- invalid or missing data;
- repeated/held/mash input;
- wall/arena boundary where relevant;
- frame/render-rate differences;
- multi-enemy interaction;
- additional feature-specific cases.

## 10. Debug and observability

State which values, windows, IDs, scores, and transitions must be visible in debug mode and logs.

## 11. Implementation plan

Ordered, small steps. Identify disposable versus production code. Do not include future-phase work.

1. ...

## 12. Automated test matrix

| Case ID | Layer | Setup | Action | Expected result | Evidence |
|---|---|---|---|---|---|
| <ID>-T01 | unit/integration/scenario | | | | |

Cover happy path, boundaries, invalid data/input, interruption, cleanup, dependency interaction, and high-risk regression.

## 13. Manual playtest plan

Required for camera, targeting, timing, feel, readability, enemy behavior, and tuning features.

- Build/commit:
- Hardware/input:
- Scenario:
- Duration/repetitions:
- Comparison variants:
- Rubric/measurements:
- Stop/failure conditions:

Write `Not required` with justification only when the outcome is fully machine-verifiable.

## 14. Performance and resource budget

State expected per-frame work, allocations, query counts, scene counts, and measurement method when relevant.

## 15. Provenance

List new project-owned and external files. External material must already have manifest/provenance entries and license proof.

## 16. Rollback plan

How to revert or disable the feature without damaging passed dependencies.

## 17. Acceptance checklist

- [ ] Dependencies remain PASS.
- [ ] In-scope behavior is complete.
- [ ] Non-goals were not implemented.
- [ ] Automated tests pass.
- [ ] Required manual playtest passes.
- [ ] Existing affected regressions pass.
- [ ] Debug/observability requirements are present.
- [ ] Provenance validation passes.
- [ ] Review report exists.
- [ ] All BLOCKER and MAJOR findings are verified fixed.
- [ ] Test/review evidence identifies the same commit.
- [ ] `PROJECT_STATUS.json` is truthful and validates.

Add catalog-specific acceptance criteria here; do not remove mandatory items.

## 18. Evidence

- Test report:
- Playtest report:
- Review report:
- Benchmark/logs:
- Verified commit:

## 19. Work log

### YYYY-MM-DD — Agent/session

- State:
- Changes:
- Commands/tests:
- Findings/fixes:
- Risks/blockers:
- Exact next action:
