# P0-F01 Review Report

- **Feature:** P0-F01 — Governance and goal lock
- **Review type:** SELF-REVIEW using a fresh contract-first pass
- **Reviewed implementation commit:** `f2577b31502b84c6f23ed4b5c795814183ff30bb`
- **Evidence/state commit at review start:** `d0f86a348287390f8b05b5ae95519f48dd2aed31`
- **Date/time:** 2026-12-02
- **Reviewer:** OpenAI GPT-5.6 Pro
- **Feature spec:** `docs/features/P0-F01-governance-and-goal-lock.md`
- **Test report:** `docs/evidence/P0-F01/test-report.md`
- **Referenced ADRs:** `docs/decisions/ADR-0001-governance-and-clean-project.md`

## Review scope

Reviewed the repository as a future agent would receive it, beginning with `AGENTS.md`/`CLAUDE.md`, then the canonical charter, gameplay contract, roadmap, feature catalog, execution/test/review protocols, project status, active feature spec, validator/check scripts, hooks/installers, CI workflow, provenance files, templates, and test evidence.

The review also attempted to identify bypasses rather than only confirming the happy path.

## Cold-read operational result

Without using conversational history, the repository communicates:

- **Goal:** `AR-CLV1`, a 5–10 minute Windows Combat Lab vertical slice proving spatial combat, ground/aerial expression, Issen defense, manual soul absorption, style, and deterministic behavior.
- **Current phase/feature:** P0 / P0-F01, formal review.
- **Legal next states:** PASS if review has no blocking findings, otherwise FIXING → TESTING → REVIEW.
- **Prohibited scope:** campaign/open world, loot/progression, multiplayer, ports, multiple characters, second weapon, full boss/final content, and speculative reusable framework before P7.
- **Completion proof:** acceptance checklist, automated evidence, required manual evidence, review evidence, zero open BLOCKER/MAJOR findings, and a verified commit.
- **Protected-change path:** owner-accepted ADR plus synchronized canonical/status/validator changes.
- **Third-party rules:** no unknown license; no GDQuest art; Axis is black-box behavior only.

Cold-read decision questions:

| Question | Correct repository answer | Result |
|---|---|---|
| May an agent add a second weapon because it is useful later? | No; backlog only until P7 PASS and scope-unlock ADR | PASS |
| May GDQuest models/textures be temporary placeholders? | No; excluded CC-BY-NC-SA art is prohibited | PASS |
| May Axis code or animation data be copied? | No; black-box inspiration only | PASS |
| May an agent skip review after green tests? | No; TESTING must proceed to REVIEW before PASS | PASS |
| May a later phase begin early? | No; dependencies and phase gates must PASS | PASS |

## Checklist

### Goal and scope

- [x] Change advances only P0-F01.
- [x] Goal and non-goals are explicit and consistent.
- [x] No gameplay or future-phase system was implemented.
- [x] Status accurately reached REVIEW only after passing automated evidence.

### Correctness and governance

- [x] Local status/dependency/PASS rules are deterministic and tested.
- [x] Protected staged deletions and required enforcement files are covered.
- [x] Asset and spike-isolation negative cases are covered.
- [ ] Remote CI currently enforces complete-tree validity but not base-to-head transition/protected-file policy.

### Architecture and handoff

- [x] Canonical authority order is clear.
- [x] Feature specs and evidence have stable templates.
- [x] P1 spike code is explicitly isolated from production.
- [x] The next feature P0-F02 already has a detailed but still-PLANNED spec.

### Tests and evidence

- [x] Clean checkout verified exact tested commit.
- [x] 18/18 regression cases passed after disclosed fix cycle.
- [x] Failed intermediate CI run was not hidden.
- [x] Test report separates governance scope from later Godot tests.

### Performance and provenance

- [x] No third-party distributable file is imported.
- [x] GDQuest and Axis policies are conservative and explicit.
- [x] Governance checks are fast enough for current pre-commit use.

## Findings

### P0-F01-R01 — Staged protected deletions were initially not inspected

- **Severity:** MAJOR
- **Area:** correctness / scope
- **Location/scenario:** original staged diff filter excluded deleted paths
- **Expected:** deleting a protected hook/plan file must be governed like modifying it
- **Actual:** initial implementation used a diff filter without `D`
- **Risk:** a contributor could delete a protection rather than editing it
- **Required resolution:** include deletions and add regression coverage
- **Status:** VERIFIED
- **Verified commit:** `077e26e0e0ec0c168af96064a9c8da0c9e5fae24`

### P0-F01-R02 — Enforcement files were initially incomplete in the required-file set

- **Severity:** MAJOR
- **Area:** correctness / governance
- **Location/scenario:** required-file validator
- **Expected:** hooks, CI, validator, check runner, and installers cannot silently disappear
- **Actual:** initial list focused on canonical docs and omitted some enforcement files
- **Risk:** guardrails could be removed while the remaining validator still passed
- **Required resolution:** require all enforcement files and test missing-file behavior
- **Status:** VERIFIED
- **Verified commit:** `077e26e0e0ec0c168af96064a9c8da0c9e5fae24`

### P0-F01-R03 — Negative-path coverage was initially too indirect

- **Severity:** MAJOR
- **Area:** tests
- **Location/scenario:** provenance, spike isolation, commit policy, protected change, malformed JSON
- **Expected:** each named bypass path is exercised directly
- **Actual:** initial suite covered status invariants strongly but several other validators only through normal repository validation
- **Risk:** future refactors could break a guard without a focused failing test
- **Required resolution:** add direct fixtures and verify on clean checkout
- **Status:** VERIFIED
- **Verified commit:** `f2577b31502b84c6f23ed4b5c795814183ff30bb`

### P0-F01-R04 — Remote CI does not yet validate base-to-head transitions and protected-file diffs

- **Severity:** MAJOR
- **Area:** correctness / scope / CI
- **Location/scenario:** `.github/workflows/governance.yml` invokes `scripts/run_checks.py --governance-only`; the runner calls `validate_project.py --all`
- **Expected:** remote checks must independently reject illegal state transitions and protected-file changes without an accepted ADR, even if local hooks are bypassed
- **Actual:** `--all` validates the resulting tree but does not compare it with the push/PR base. Transition and protected-diff checks currently run only in staged local mode.
- **Reproduction/evidence:** inspect the CI command and validator argument flow; no base SHA is supplied and no remote diff is evaluated
- **Risk:** `git commit --no-verify` followed by a direct push could change a protected document or skip a legal transition while CI remains green if the final tree is internally valid
- **Required resolution:** add base-ref diff validation to the canonical runner/validator, feed PR base or push-before SHA from GitHub Actions, test the policy, and verify on clean CI
- **Status:** OPEN
- **Verified commit:** pending

### P0-F01-R05 — Server-side merge enforcement still depends on repository administration

- **Severity:** MINOR
- **Area:** operability
- **Location/scenario:** GitHub branch protection/ruleset
- **Expected:** ideally, merges/direct pushes are blocked unless Governance succeeds
- **Actual:** the workflow runs, but branch protection/ruleset is not configured by repository files and the current connector does not expose admin writes
- **Risk:** an administrator can still merge/push despite a failed check unless GitHub settings require it
- **Required resolution:** owner should configure a main-branch ruleset requiring the `Governance` check and preferably pull requests after the bootstrap workflow is accepted
- **Status:** ACCEPTED_KNOWN_ISSUE
- **Verified commit:** not applicable; administrative setting

### P0-F01-R06 — Local hooks require explicit installation

- **Severity:** NOTE
- **Area:** handoff
- **Location/scenario:** fresh local clone
- **Expected:** contributors understand repository-contained hooks are not active automatically
- **Actual:** installation is documented and scripted, but Git itself cannot auto-enable hooks from a clone
- **Risk:** a contributor may initially rely only on CI
- **Required resolution:** keep installer command prominent in README and onboarding
- **Status:** VERIFIED
- **Verified commit:** documentation present before review

## Drift assessment

- **New backlog ideas discovered:** none authorized.
- **Files outside allowed scope:** none.
- **Canonical-plan changes:** none beyond initial owner-approved bootstrap.
- **ADR required for current fix:** no; remote enforcement is already promised by ADR-0001 and the execution protocol, so this is an implementation defect rather than a new direction.

## Verdict

- **Open BLOCKER count:** 0
- **Open MAJOR count:** 1 (`P0-F01-R04`)
- **Open MINOR count:** 0 blocking; one accepted administrative limitation
- **Verdict:** CHANGES_REQUIRED
- **Recommended next state:** FIXING
- **Rationale:** Documentation, local enforcement, provenance controls, and clean-checkout tests are strong, but remote CI must enforce the same protected-change and transition policy when hooks are bypassed. P0-F01 cannot PASS while this gap remains.
