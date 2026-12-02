# <FEATURE-ID> Review Report

- **Feature:**
- **Review type:** INDEPENDENT | HUMAN | SELF-REVIEW
- **Reviewed commit:**
- **Date/time:**
- **Reviewer:**
- **Feature spec:**
- **Test report:**
- **Referenced ADRs:**

## Review scope

List code, data, scenes, assets, docs, tests, and evidence reviewed.

## Acceptance reproduction

Describe the primary scenario reproduced and its result.

## Checklist

### Goal and scope

- [ ] Change advances only the active feature.
- [ ] Protected goal/non-goals remain intact.
- [ ] No hidden future-phase implementation or speculative framework was added.
- [ ] Status and handoff are truthful.

### Gameplay and correctness

- [ ] Behavior matches feature and gameplay contracts.
- [ ] State ownership is clear.
- [ ] Boundaries, interruption, invalidation, cleanup, and reset are handled.
- [ ] Timing is simulation-time based where required.
- [ ] Player intent and failure behavior are understandable.

### Architecture

- [ ] Architecture boundaries are preserved.
- [ ] Production code has no spike dependency.
- [ ] Combat logic is independent of presentation and art hierarchy.
- [ ] No unjustified global state or abstraction was introduced.

### Tests and evidence

- [ ] Mandatory tests are present and meaningful.
- [ ] Required manual playtest exists.
- [ ] Tested and reviewed commits match.
- [ ] No hidden flaky, skipped, or weakened mandatory test exists.

### Performance and provenance

- [ ] Required measurements are present.
- [ ] New external material is documented and allowed.
- [ ] Required notices are present.
- [ ] No GDQuest excluded art or Axis material was imported.

## Findings

### <FEATURE-ID>-R01 — Finding title

- **Severity:** BLOCKER | MAJOR | MINOR | NOTE
- **Area:** scope | gameplay | correctness | architecture | tests | performance | provenance | handoff
- **Location/scenario:**
- **Expected:**
- **Actual:**
- **Reproduction/evidence:**
- **Risk:**
- **Required resolution:**
- **Status:** OPEN | FIXED_PENDING_RETEST | VERIFIED | ACCEPTED_KNOWN_ISSUE
- **Verified commit:**

Duplicate the section for each finding.

## Previous-finding verification

| Finding | Fix commit | Regression evidence | Status |
|---|---|---|---|
| | | | |

## Drift assessment

- New backlog ideas discovered:
- Files outside allowed scope:
- Canonical-plan changes:
- ADR required:

## Verdict

A review cannot issue conditional PASS.

- **Open BLOCKER count:**
- **Open MAJOR count:**
- **Open MINOR count:**
- **Verdict:** PASS | CHANGES_REQUIRED | BLOCKED
- **Recommended next state:** PASS | FIXING | BLOCKED
- **Rationale:**
