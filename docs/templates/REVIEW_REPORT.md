# <FEATURE-ID> Review Report

- **Feature:**
- **Review stage:** READINESS | IMPLEMENTATION | FIX_VERIFICATION | PHASE_GATE
- **Review type:** INDEPENDENT | HUMAN | SELF-REVIEW
- **Reviewed candidate/commit:**
- **Date/time:**
- **Reviewer:**
- **Catalog entry:**
- **Feature spec:**
- **Test report:**
- **Playtest/benchmark evidence:**
- **Referenced ADRs:**

## 1. Review scope

List code, data, scenes, assets, docs, tests, evidence, and the complete changed-file range reviewed.

- Base/candidate range:
- Complete changed-file list:
- Areas intentionally not reviewed and why:

## 2. Readiness review

Complete for READINESS reviews; otherwise confirm the reviewed implementation began from an accepted READY packet.

- [ ] Dependencies are PASS.
- [ ] Feature is the next legal dependency-safe step.
- [ ] Intended outcome and acceptance summary are observable.
- [ ] Catalog contract is reconciled.
- [ ] In-scope behavior and deliverables are complete.
- [ ] Allowed, conditional, and forbidden paths are precise.
- [ ] Explicit non-goals and change budget are defined.
- [ ] Architecture/state ownership is defined.
- [ ] Test IDs and manual playtest/smoke are defined.
- [ ] Performance/provenance/rollback are defined.
- [ ] Universal and feature-specific DoD are complete.
- [ ] No placeholder, contradiction, hidden dependency, or untestable criterion remains.

- **Readiness verdict:** READY | CHANGES_REQUIRED | BLOCKED | NOT_APPLICABLE

## 3. Acceptance reproduction

Describe the primary acceptance scenario reproduced, exact steps, observed result, and supporting artifact.

## 4. Full-diff scope audit

| Changed path | Classification | Feature-spec basis / justification | Resolution |
|---|---|---|---|
| | ALLOWED / CONDITIONAL_JUSTIFIED / OUT_OF_SCOPE / FORBIDDEN | | |

### Semantic scope audit

- [ ] No future-phase behavior is hidden inside an allowed directory.
- [ ] No unrelated refactor or cleanup is bundled.
- [ ] No speculative framework or unused extension point was added.
- [ ] Explicit non-goals remain absent.
- [ ] Scope was not rewritten after implementation to fit the diff.

Record the scope-audit verdict once in the final verdict section.

## 5. Implementation review checklist

### Goal and gameplay

- [ ] Change advances only the active feature.
- [ ] Protected goal/non-goals remain intact.
- [ ] Behavior matches feature and gameplay contracts.
- [ ] Player intent, timing, feedback, and failure behavior are understandable where relevant.
- [ ] Status and handoff are truthful.

### Correctness and cleanup

- [ ] State ownership is clear and singular.
- [ ] Boundaries, interruption, invalidation, cleanup, and reset are handled.
- [ ] Timing is simulation-time based where required.
- [ ] Repeated/held/mash input is defined where relevant.
- [ ] Multi-entity and target-death cases are covered where relevant.

### Architecture

- [ ] Architecture boundaries are preserved.
- [ ] Production has no spike dependency.
- [ ] Combat logic is independent of presentation/art hierarchy.
- [ ] No unjustified global state, plugin, framework, or abstraction was introduced.
- [ ] P2 work preserves an end-to-end vertical thread where applicable.

### Tests and evidence

- [ ] Every mandatory test ID has a recorded result.
- [ ] Tests prove acceptance and critical invariants.
- [ ] Required manual playtest/smoke exists.
- [ ] Tested and reviewed candidates match.
- [ ] No hidden flaky, skipped, weakened, or stale mandatory test exists.
- [ ] Failures/fixes/retests are recorded.

### Performance and provenance

- [ ] Required measurements are present or validly not required.
- [ ] New external/project-owned material is documented and allowed.
- [ ] Required notices are present.
- [ ] No excluded GDQuest art or Axis material was imported.

## 6. Definition of Done audit

### Universal DoD

| DoD item | Evidence | Result | Notes |
|---|---|---|---|
| Dependencies remain PASS | | PASS/FAIL | |
| Intended outcome demonstrated | | PASS/FAIL | |
| In-scope behavior/deliverables complete | | PASS/FAIL | |
| Full diff passes scope audit | | PASS/FAIL | |
| Non-goals/forbidden scope absent | | PASS/FAIL | |
| Mandatory automated tests pass | | PASS/FAIL | |
| Required manual validation passes | | PASS/FAIL/N/A | |
| Affected regressions pass | | PASS/FAIL | |
| Architecture/state ownership correct | | PASS/FAIL | |
| Required observability present | | PASS/FAIL/N/A | |
| Required performance evidence passes | | PASS/FAIL/N/A | |
| Provenance/notices complete | | PASS/FAIL | |
| Docs/status/handoff synchronized | | PASS/FAIL | |
| Evidence identifies reviewed candidate | | PASS/FAIL | |
| Zero open BLOCKER/MAJOR | | PASS/FAIL | |
| Blocking fixes retested and verified | | PASS/FAIL/N/A | |
| Governance/project checks pass | | PASS/FAIL | |
| Required remote CI passes | | PASS/FAIL/PENDING | |

### Feature-specific DoD

| Item | Evidence | Result | Notes |
|---|---|---|---|
| | | PASS/FAIL | |

Record the DoD verdict once in the final verdict section.

## 7. Findings

### <FEATURE-ID>-R01 — Finding title

- **Severity:** BLOCKER | MAJOR | MINOR | NOTE
- **Stage:** READINESS | IMPLEMENTATION | FIX_VERIFICATION | PHASE_GATE
- **Area:** readiness | scope | gameplay | correctness | architecture | tests | performance | provenance | handoff | DoD
- **Location/scenario:**
- **Expected:**
- **Actual:**
- **Reproduction/evidence:**
- **Risk:**
- **Required resolution:**
- **Status:** OPEN | FIXED_PENDING_RETEST | VERIFIED | ACCEPTED_KNOWN_ISSUE
- **Verified candidate/commit:**

Duplicate for each finding.

## 8. Previous-finding verification

| Finding | Fix candidate | Regression evidence | Reviewer verification | Status |
|---|---|---|---|---|
| | | | | |

## 9. Drift assessment

- New backlog ideas discovered:
- Out-of-scope/conditional paths:
- Canonical-plan changes:
- ADR required:
- Evidence that scope stayed narrow:

## 10. Verdict

A review cannot issue conditional PASS.

- **Open BLOCKER count:**
- **Open MAJOR count:**
- **Open MINOR count:**
- **Scope-audit verdict:** PASS | FAIL
- **DoD verdict:** COMPLETE | INCOMPLETE | BLOCKED
- **Overall verdict:** READY | PASS | CHANGES_REQUIRED | BLOCKED
- **Recommended next state:** READY | PASS | FIXING | BLOCKED | PLANNED
- **Rationale:**

## Forward evidence identity (ADR-0015)

Use exact feature/phase ID without a title suffix and full lowercase 40-hex candidate commit, not an abbreviated hash, branch or build nickname. Complete each canonical field exactly once as `- **Field:** value`; do not duplicate verdict fields in prose or examples. Store the report under its canonical `docs/evidence/<ID>/` directory, link it from the gate and corresponding status evidence. Record actual evidence and keep raw logs; a valid format is not proof of test execution.

For new reports put feature and reviewed candidate in the preamble; overall/scope/DoD verdicts and open BLOCKER/MAJOR counts belong in `## 10. Verdict`. A separately linked scope or DoD report uses the same section name and exact feature/candidate. Comments and examples cannot supply a required field.
