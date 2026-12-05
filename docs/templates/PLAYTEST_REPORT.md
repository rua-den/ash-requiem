# <FEATURE-ID> Playtest Report

- **Feature:**
- **Tested commit/build:**
- **Date/time:**
- **Tester:**
- **Hardware/display:**
- **Input device:**
- **Engine/build configuration:**
- **Scenario/spec:**

## Question being tested

State one or more concrete questions. Avoid “is it fun?” without a rubric.

## Variants and tuning

| Variant | Relevant values/settings | Order tested |
|---|---|---:|
| | | |

## Procedure

Exact scenario, controls, repetitions, duration, enemy layout/seed, and comparison method.

## Rubric

| Dimension | Definition | Failure threshold |
|---|---|---|
| Player intent | | |
| Readability | | |
| Responsiveness | | |
| Timing clarity | | |
| Force/rhythm | | |
| Comfort | | |

Delete irrelevant rows and add feature-specific dimensions before testing.

## Observations

Record observable facts separately from interpretation.

| Time/run | Observation | Reproduction | Severity |
|---|---|---|---|
| | | | |

## Required manual cases

List every applicable explicit manual/physical/playtest case ID once, with actual observations and concrete linked evidence. A PASS row cannot contain an explicit non-result (such as `Not tested`). For Artifact/log use a relative file path or an HTTP(S) artifact URL, optionally a single inline link or code span; do not use empty links or bare labels. The reviewer must verify the actual artifact.

| Case ID | Scenario | Observed | Result | Artifact/log |
|---|---|---|---|---|
| | | | PASS/FAIL | |

## Measurements

- Success/failure counts:
- Accidental activations:
- Target-selection accuracy:
- Completion time:
- Other feature-specific metrics:

## Interpretation

Explain what the observations imply and where confidence is limited.

## Decision

- Preferred/accepted variant:
- Rejected variants and why:
- Required fixes:
- Follow-up test:
- ADR impact:
- **Verdict:** PASS | FAIL | INCONCLUSIVE

## Forward evidence identity (ADR-0015)

Use exact feature/phase ID without a title suffix and full lowercase 40-hex candidate commit, not an abbreviated hash, branch or build nickname. Complete each canonical field exactly once as `- **Field:** value`; do not duplicate verdict fields in prose or examples. Store the report under its canonical `docs/evidence/<ID>/` directory, link it from the gate and corresponding status evidence. Record actual evidence and keep raw logs; a valid format is not proof of test execution.

For new reports the identity and environment fields belong in the preamble and the single final Verdict belongs in `## Decision`. Required manual IDs from the actual spec must appear with observed results. A mere gate reason does not waive required manual evidence.
