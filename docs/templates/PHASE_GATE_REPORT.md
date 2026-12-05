# <PHASE-ID> Gate Report — <Phase title>

- **Phase:**
- **Gate status:** DRAFT | PASS | FAIL | BLOCKED
- **Verified commit/build:**
- **Date/time:**
- **Reviewer(s):**
- **Engine/platform:**

## Feature status

List every phase feature, including deferred features and their accepted ADR.

| Feature | Status | Test evidence | Review evidence | Verified commit |
|---|---|---|---|---|
| | PASS | | | |

## Roadmap gate criteria

| Criterion | Evidence/scenario | Result |
|---|---|---|
| | | PASS/FAIL |

## Integration scenarios

List scenarios that prove features work together, not just independently.

| Scenario | Setup/repetitions | Expected | Observed | Result |
|---|---:|---|---|---|
| | | | | |

## Earlier-phase regression

| Earlier invariant/suite | Result | Artifact |
|---|---|---|
| | | |

## Scope and architecture review

- [ ] Phase remained inside charter scope.
- [ ] No future-phase implementation leaked in.
- [ ] Architecture boundaries remain coherent.
- [ ] Spike/production boundary remains intact.
- [ ] Canonical docs and status match implementation.

## Provenance review

- [ ] Asset manifest covers all tracked external/project-owned assets as required.
- [ ] Notices are complete.
- [ ] No unknown or prohibited material exists.

## Performance/stability

Record required benchmark, soak, logs, and limitations.

## Open findings and known issues

A phase cannot PASS with open BLOCKER or MAJOR findings.

| ID | Severity | Status | Impact | Tracking/reference |
|---|---|---|---|---|
| | | | | |

## Risks carried forward

Each risk must have an owner feature or explicit acceptance.

## Verdict

- **Open BLOCKER count:**
- **Open MAJOR count:**
- **Verdict:** PASS | FAIL | BLOCKED
- **Next phase/feature if PASS:**
- **Required fixes if not PASS:**
- **Owner/reviewer sign-off:**

## Forward evidence identity (ADR-0015)

Use exact feature/phase ID without a title suffix and full lowercase 40-hex candidate commit, not an abbreviated hash, branch or build nickname. Complete each canonical field exactly once as `- **Field:** value`; do not duplicate verdict fields in prose or examples. Store the report under its canonical `docs/evidence/<ID>/` directory, link it from the gate and corresponding status evidence. Record actual evidence and keep raw logs; a valid format is not proof of test execution.

For PASS, list each phase feature exactly once in the Feature status table, with its status, linked test and review report, and exact verified commit. For DEFERRED members use `N/A` verified commit and the accepted defer ADR in Review evidence. No unknown member or open blocker/major is permitted.

Put phase, gate status and verified build before the first section and all final verdict/count fields in `## Verdict`. The `## Open findings and known issues` table is mandatory; remove the empty placeholder row when there are no findings. Use canonical severities BLOCKER/MAJOR/MINOR/NOTE and statuses OPEN/FIXED_PENDING_RETEST/VERIFIED/ACCEPTED_KNOWN_ISSUE. Each BLOCKER/MAJOR must be VERIFIED for PASS. All listed PASS member candidate commits must be ancestors of the verified phase build. Keep supplemental evidence links inside the report.
