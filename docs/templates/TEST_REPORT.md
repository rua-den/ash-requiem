# <FEATURE-ID> Test Report

- **Feature:**
- **Report status:** DRAFT | PASS | FAIL | STALE
- **Tested candidate/commit:**
- **Date/time:**
- **Tester/agent:**
- **Engine version:**
- **OS/build:**
- **Hardware/input:**
- **Random seed(s):**
- **Related feature spec:**
- **Scope-audit evidence:**

## 1. Acceptance and DoD coverage

Map every catalog/spec acceptance item and required DoD proof to one or more test/playtest cases.

| Acceptance/DoD item | Required case IDs | Result | Evidence |
|---|---|---|---|
| | | PASS/FAIL/N/A | |

Anything intentionally not covered must be justified and approved in the feature spec. Missing mandatory coverage means FAIL.

## 2. Scope tested

List behavior, components, data, build paths, and changed areas covered. State anything excluded and why.

## 3. Environment and configuration

- Renderer/resolution:
- Physics rate:
- Render cap(s):
- Debug/release configuration:
- Relevant tuning values:
- Generated cache state:
- External services/network assumptions:

## 4. Commands

```text
<exact reproducible commands>
```

## 5. Mandatory case results

Every required test ID from the feature spec must appear exactly once in this table or be explicitly superseded through an accepted spec change.

| Case ID | Layer | Expected result | Actual result | Result | Repetitions/duration | Artifact/log |
|---|---|---|---|---|---:|---|
| <ID>-T01 | unit/integration/scenario/static/build | | | PASS/FAIL | | |

## 6. Manual scenario results

| Scenario/ID | Steps/repetitions | Expected | Observed | Result | Artifact |
|---|---:|---|---|---|---|
| | | | | PASS/FAIL | |

Write `Not required` only when the feature spec provides a specific machine-verifiability justification.

## 7. Timing/render-rate matrix

| Scenario | 30 FPS | 60 FPS | 120 FPS/uncapped | Tolerance/result |
|---|---|---|---|---|
| | | | | |

Use `Not required` only with feature-spec justification.

## 8. Boundary and failure coverage

| Boundary/failure case | Before boundary | At boundary | After boundary | Interruption/cleanup result |
|---|---|---|---|---|
| | | | | |

Include relevant invalid data/input, repeated/held input, target invalidation, reset, pause/hitstop, and multi-entity cases.

## 9. Failures and fixes during this cycle

| Finding/bug | Root cause | Fix candidate | Regression case | Direct retest | Affected-suite result |
|---|---|---|---|---|---|
| | | | | PASS/FAIL | PASS/FAIL |

## 10. Regression results

| Prior feature/invariant | Suite/scenario | Result | Evidence |
|---|---|---|---|
| | | PASS/FAIL | |

## 11. Performance/build observations

Record required measurements, build/export results, or state `Not required` with feature-spec justification.

- Scenario:
- Measurement method:
- Budget:
- Observed:
- Result:
- Artifact:

## 12. Provenance/static results

- Asset/source manifest validation:
- License/notices validation:
- Production-to-spike isolation:
- Scope/path static checks:
- Other governance checks:

## 13. Known limitations

- ...

A known limitation cannot hide an unmet mandatory acceptance or DoD item.

## 14. Evidence integrity

- [ ] Tested candidate exists and is the candidate under review.
- [ ] Complete required test-ID set is present.
- [ ] Acceptance/DoD mapping is complete.
- [ ] Commands are reproducible.
- [ ] Required logs/artifacts are linked or committed.
- [ ] No failing mandatory test is hidden or quarantined.
- [ ] No mandatory result is inferred only from a screenshot/video.
- [ ] Manual observations are separated from interpretations.
- [ ] Evidence is not stale after later implementation changes.

## 15. Verdict

`PASS` only when every mandatory automated test and manual scenario passes for the tested candidate and coverage maps to acceptance/DoD.

- **Mandatory case count:**
- **Passed:**
- **Failed:**
- **Skipped/quarantined:**
- **Verdict:** PASS | FAIL | STALE
- **Next state recommendation:** REVIEW | FIXING | BLOCKED
- **Notes:**

## Forward evidence identity (ADR-0015)

Use exact feature/phase ID without a title suffix and full lowercase 40-hex candidate commit, not an abbreviated hash, branch or build nickname. Complete each canonical field exactly once as `- **Field:** value`; do not duplicate verdict fields in prose or examples. Store the report under its canonical `docs/evidence/<ID>/` directory, link it from the gate and corresponding status evidence. Record actual evidence and keep raw logs; a valid format is not proof of test execution.

For new reports, the identity/status fields belong before the first section and the single final Verdict belongs in `## 15. Verdict`. Comments, examples, and other sections cannot establish a verdict. Link supplementary logs from this report, not as unrelated status test evidence.
