# P0-F01 — Governance and goal lock

- **Phase:** P0
- **Status:** REVIEW
- **Owner/builder:** OpenAI GPT-5.6 Pro
- **Reviewer:** clean-context self-review with owner-visible evidence
- **Dependencies:** none
- **Referenced ADRs:** `ADR-0001`, `ADR-0002`, `ADR-0003`
- **Created:** 2026-12-02
- **Last updated:** 2026-12-02

## 1. Outcome and purpose

### Intended outcome

A clean repository checkout must tell any Claude, Codex, human, or other agent exactly what ASH REQUIEM v1 is, what work is active, when implementation may start, what scope is allowed, how work is tested/reviewed/fixed, and what evidence is required for PASS—without relying on chat history.

### Why now

Governance must be stable before the first Godot project or gameplay code exists. Early ambiguity would compound across every later phase.

### Acceptance summary

The repository has an explicit goal lock, eight-phase/55-feature plan, complete feature readiness/scope/DoD workflow, AI instructions, machine-readable status, ADR process, evidence templates, provenance policy, hooks, validator, and CI. A clean-context reviewer can identify the exact next legal action and prohibited scope, and governance checks pass.

## 2. Definition of Ready

P0-F01 is the bootstrap feature and predates the finalized readiness process. Its retrospective readiness audit is:

- [x] Owner approved the Combat Lab direction.
- [x] Repository exists and is not a fork.
- [x] Scope is documentation/governance only.
- [x] No gameplay or Godot implementation is authorized.
- [x] Required outputs, tests, review, rollback, and provenance rules are defined.
- [x] ADR-0001, ADR-0002, and ADR-0003 record owner-approved process decisions.

- **Readiness verdict:** READY (retrospective bootstrap exception)

## 3. Catalog contract

- **Deliverables:** charter, gameplay contract, roadmap, feature catalog, AI instructions, status model, templates, execution/test/review protocols, validator, hooks, CI governance, provenance controls.
- **Mandatory proof:** clean validation, negative enforcement tests, clean-context documentation review.
- **PASS when:** an unfamiliar agent identifies active work, legal next state, required proof, scope boundaries, and prohibited work without chat history.

## 4. Scope Contract

### In scope

- Project charter and goal/non-goal lock.
- Gameplay contract for Bastion, DMC, and Onimusha influences.
- Eight phases and stable feature IDs.
- Definition of Ready, Scope Contract, and Definition of Done flow.
- Claude/Codex instructions and handoff rules.
- Machine-readable status and dependency graph.
- ADR, feature, test, playtest, review, and phase-gate templates.
- Validator, governance regression tests, hooks/installers, CI, and PR template.
- Third-party/provenance policy and ledgers.
- Batched delivery policy.

### Allowed paths

- `README.md`
- `AGENTS.md`
- `CLAUDE.md`
- `THIRD_PARTY_NOTICES.md`
- `docs/**`
- `scripts/**`
- `.githooks/**`
- `.github/**`

### Conditional paths

None outside allowed paths.

### Forbidden paths/subsystems

- `project.godot`
- `bootstrap/**`
- `game/**`
- `spikes/**`
- gameplay scenes/scripts/resources/assets

### Explicit non-goals

- No Godot bootstrap.
- No player, camera, combat, enemy, animation, audio, UI, style, soul, or test-harness implementation.
- No final camera/targeting/hit/Issen decision.
- No imported GDQuest or Axis file.
- No branch-protection administration.
- No claim that semantic scope/DoD checks are fully automated.

### Change budget

- Documentation/governance only.
- No new external runtime dependency.
- No scope expansion beyond Combat Lab v1.
- No weakening of tests/review/provenance to reduce workflow cost.

## 5. Design contract

Governance must provide:

- stable goal ID `AR-CLV1`;
- protected product/process documents;
- explicit authority order;
- one-active-feature default;
- dependency and status state machines;
- documentation-first mode;
- no-code-before-READY rule;
- per-feature Scope Contract;
- universal plus feature-specific DoD;
- formal review severities/verdicts;
- evidence and handoff format;
- batched direct-main delivery;
- honest manual/automated enforcement disclosure.

## 6. State ownership

| State/responsibility | Authoritative owner |
|---|---|
| Product goal/non-goals | `PROJECT_CHARTER.md` |
| Combat identity | `GAMEPLAY_CONTRACT.md` |
| Binding decisions | accepted ADRs |
| Phase/feature scope | `ROADMAP.md`, `FEATURE_CATALOG.md` |
| Readiness/scope/DoD | `FEATURE_WORKFLOW.md`, active feature spec |
| Current state | `PROJECT_STATUS.json` |
| Implementation/test/review flow | `EXECUTION_PROTOCOL.md`, `TEST_STRATEGY.md`, `REVIEW_PROTOCOL.md` |
| Machine enforcement | `scripts/validate_project.py`, hooks, CI |

## 7. Edge/failure cases

Governance must address:

- malformed/unknown status IDs;
- illegal state/dependency transitions;
- multiple active features;
- PASS without evidence;
- protected-file deletion/change without accepted ADR;
- undeclared/unknown-license material;
- production-to-spike dependency;
- code before feature READY;
- scope rewritten after accidental implementation;
- out-of-scope files hidden in allowed directories;
- manual checks misrepresented as automated;
- noisy state-only pushes;
- remote CI failure after local PASS claim.

## 8. Implementation plan

1. Lock goal/gameplay/roadmap/catalog.
2. Create AI instructions and machine-readable status.
3. Add execution/test/review/provenance policies and templates.
4. Add validator, hooks/installers, CI, and regression tests.
5. Review plan and batch delivery.
6. Define canonical DoR, Scope Contract, and DoD workflow.
7. Synchronize agent instructions, templates, review, index, and status.
8. Run governance CI and clean-context review.
9. Fix blocking findings, retest, and close only with valid evidence.

## 9. Test and review requirements

Mandatory governance proof includes:

- clean complete-tree validation;
- state/dependency/PASS negative tests;
- protected-file/ADR enforcement;
- required-file deletion enforcement;
- provenance rejection fixture;
- production-to-spike rejection fixture;
- commit-message enforcement;
- clean checkout CI;
- clean-context review of goal, active feature, scope, DoR/DoD, and next action;
- manual review that canonical documents agree.

## 10. Definition of Done

- [x] Goal and hard non-goals exist.
- [x] Gameplay contract exists.
- [x] Eight-phase/55-feature roadmap/catalog exists.
- [x] Claude/Codex repository instructions exist.
- [x] Codex project instruction is under 8,000 characters.
- [x] Definition of Ready, Scope Contract, and Definition of Done are canonical and synchronized.
- [x] Feature, test, and review templates support complete packets.
- [x] Machine-readable status exists.
- [x] Validator/check runner/hooks/installers/CI exist.
- [x] Provenance policy/notices/ledgers exist.
- [x] Protected-change and batched-delivery ADRs exist.
- [x] Plan states documentation-first and no gameplay code was introduced.
- [ ] Latest documentation package passes remote governance CI.
- [ ] Clean-context review has zero open BLOCKER/MAJOR.
- [ ] Evidence/status identify the reviewed candidate.
- [ ] P0-F01 is marked PASS and P0-F02 is only then prepared for READY review.

## 11. Evidence

- Test report: `docs/evidence/P0-F01/test-report.md`
- Review report: `docs/evidence/P0-F01/review-report.md`
- Plan review: `docs/PLAN_REVIEW.md`
- Latest workflow contract: `docs/FEATURE_WORKFLOW.md`
- Verified candidate: pending latest documentation CI/review

## 12. Work log

### 2026-12-02 — Initial governance

Created project/governance source of truth, status model, validator, hooks, CI, tests, provenance rules, templates, and evidence.

### 2026-12-02 — Batched delivery review

Kept the eight-phase plan and replaced state-by-state pushing with one-push feature/package delivery.

### 2026-12-02 — Documentation-first flow hardening

- Added canonical Definition of Ready, Scope Contract, and Definition of Done.
- Expanded agent instructions and feature/test/review templates.
- Added readiness review, candidate freeze, full-diff scope audit, DoD audit, and manual-enforcement disclosure.
- No Godot or gameplay code added.
- Exact next action: run CI and clean-context review for this documentation package; fix any blocking finding before P0-F01 PASS.
