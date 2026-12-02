# P0-F01 — Governance and goal lock

- **Phase:** P0
- **Status:** REVIEW
- **Owner/builder:** OpenAI GPT-5.6 Pro session
- **Reviewer:** clean-context self-review, followed by owner-visible evidence
- **Dependencies:** none
- **Referenced ADRs:** `docs/decisions/ADR-0001-governance-and-clean-project.md`
- **Allowed paths:** `README.md`, `AGENTS.md`, `CLAUDE.md`, `THIRD_PARTY_NOTICES.md`, `docs/**`, `scripts/**`, `.githooks/**`, `.github/**`
- **Created:** 2026-12-02
- **Last updated:** 2026-12-02

## 1. Purpose

Create an explicit source of truth and an enforceable development workflow so future Claude Code, Codex, human, or other AI sessions cannot quietly expand scope, skip dependencies, mark untested work complete, remove the guardrails, or contaminate the project with unclear third-party material.

## 2. Acceptance summary

An unfamiliar agent starting from a clean checkout must be able to identify the immutable Combat Lab goal, current phase and feature, legal next transition, exact plan/code/test/review/fix/PASS flow, protected decisions, and prohibited scope without conversational history. Machine validation, hooks, and CI must reject structurally invalid status, illegal transitions, unsupported PASS claims, removal or unapproved modification of protected enforcement files, obvious phase drift, production-to-spike dependencies, and undocumented external assets.

## 3. In scope

- Project charter and hard non-goals.
- Gameplay contract for Bastion, Devil May Cry, and Onimusha 3 influences.
- Gated phase roadmap and stable feature catalog.
- Production architecture boundaries.
- Execution, test, and review protocols.
- Claude Code and Codex instruction files.
- ADR, feature, test, playtest, review, and phase-gate templates.
- Machine-readable project status and dependency graph.
- Third-party/provenance policy, notices, and asset manifest.
- Governance validator and canonical check runner.
- Versioned Git hooks and POSIX/PowerShell installers.
- GitHub Actions governance workflow and PR template.
- Regression tests for the governance layer.
- Initial evidence and review for this feature.

## 4. Explicit non-goals

- No Godot project bootstrap.
- No gameplay code, scene, model, animation, audio, or game test framework.
- No branch-protection API administration; repository settings remain an owner/admin action.
- No camera, targeting, hit-detection, animation, or Issen implementation decision beyond defining the P1 spike work.
- No imported GDQuest code or art.
- No copied Axis material.
- No attempt to automate every future design judgment; protected changes remain possible through accepted ADRs.

## 5. Preconditions

- Repository exists and is not a fork.
- Owner approved the Combat Lab direction.
- Owner explicitly requested Claude/Codex instructions, hard goal protection, hooks, and the read-plan → code → test → review → fix → PASS flow.

## 6. Design and behavior contract

### 6.1 Goal protection

- Stable goal ID: `AR-CLV1`.
- The exact v1 goal statement is mirrored by `PROJECT_STATUS.json` and `scripts/validate_project.py`.
- Charter, gameplay contract, roadmap, feature catalog, architecture, workflow, testing, review, licensing policy, validator, and hook policy are protected after P0-F01 PASS.
- Protected changes require an owner-accepted ADR and synchronized updates.

### 6.2 Execution status

- Phase and feature IDs are stable and never reused.
- One execution-active feature is allowed by default.
- Feature state machine is explicit and transition-checked.
- PASS requires acceptance, test evidence, review evidence, zero blockers, and a verified commit.
- A phase PASS requires all non-deferred features PASS plus phase-gate evidence.
- `DEFERRED` requires an accepted ADR; it is not a shortcut to a phase PASS.

### 6.3 Enforcement

- `pre-commit` validates staged status transitions, protected-file policy, provenance, required files, and repository invariants.
- `commit-msg` enforces feature-scoped conventional commit messages.
- `pre-push` runs all available checks and requires the locked Godot executable once `project.godot` exists.
- CI performs a true clean checkout and reruns governance validation and regression tests.
- Hooks are versioned but must be installed through the provided scripts.
- Deleting a protected or required enforcement file is treated as a governed change, not an escape hatch.

## 7. State ownership and architecture

| Responsibility/state | Owner | Consumers | Lifetime |
|---|---|---|---|
| immutable product scope | `docs/PROJECT_CHARTER.md` | every contributor | Combat Lab v1 |
| combat relationships | `docs/GAMEPLAY_CONTRACT.md` | design, implementation, review | Combat Lab v1 |
| ordered phase/feature scope | `docs/ROADMAP.md`, `docs/FEATURE_CATALOG.md` | status, agents, reviewers | protected |
| current execution state | `docs/PROJECT_STATUS.json` | validator, hooks, CI, agents | continuously updated |
| enforcement logic | `scripts/validate_project.py` | hooks, CI, contributors | versioned/protected |
| regression coverage | `scripts/test_governance.py` | CI, reviewers | versioned |
| local enforcement | `.githooks/` | local Git clients | after installation |
| remote enforcement | `.github/workflows/governance.yml` | GitHub checks | every push/PR |
| evidence | `docs/evidence/` | feature and phase gates | immutable by tested commit |

## 8. Data contract

`PROJECT_STATUS.json` contains:

- schema and goal-lock versions;
- active phase and feature;
- every phase and its gate evidence/verified commit;
- all 55 stable feature IDs;
- feature status, spec, evidence paths, verified commit, and blockers when applicable;
- update metadata.

The validator owns the authoritative feature dependency graph and checks:

- exact ID sets;
- goal-lock constants;
- phase order;
- dependency completion;
- one-active-feature rule;
- status/spec synchronization;
- PASS evidence and verified commit;
- phase-gate proof;
- accepted deferral ADRs;
- asset/provenance rules;
- production-to-spike isolation;
- required enforcement files;
- staged status transitions;
- protected-file modifications and deletions.

## 9. Edge and failure cases

- malformed or non-object status JSON;
- missing, duplicate, or unknown phase/feature ID;
- catalog/status mismatch;
- later phase active before prerequisite phase PASS;
- feature started before dependencies PASS;
- multiple execution-active features;
- status/spec mismatch;
- feature PASS without test/review evidence or verified commit;
- phase PASS with unfinished feature or missing gate report;
- deferred feature without owner-accepted ADR;
- protected-file modification or deletion without ADR after bootstrap;
- deletion of hook, CI, validator, installer, or canonical governance file;
- invalid manifest status, missing commercial/license proof, or rejected asset still present;
- unmanifested asset-like or third-party file;
- production source referencing `res://spikes/`;
- invalid feature-scoped commit message;
- absent Python or Godot binary with actionable failure appropriate to the hook/check mode.

## 10. Debug and observability

Validator output must:

- identify each error with its file or ID;
- distinguish errors and warnings;
- print a summary;
- return nonzero on error;
- support complete-working-tree and staged-policy modes;
- optionally emit JSON for future integrations.

CI logs must show the exact checkout commit and individual regression test results.

## 11. Implementation plan

1. Write canonical project and gameplay documents.
2. Define stable phase and feature IDs with dependencies and gates.
3. Add execution, testing, review, provenance, and ADR rules.
4. Add machine-readable status.
5. Implement validator and canonical check runner.
6. Add versioned hooks and installers.
7. Add CI and PR template.
8. Add positive and negative regression tests.
9. Run a true clean-checkout CI test.
10. Conduct an adversarial review of bypass paths.
11. Fix every BLOCKER/MAJOR finding and add regression coverage.
12. Retest, record evidence, review, and transition PASS.

## 12. Automated test matrix

| Case ID | Layer | Setup/action | Expected result |
|---|---|---|---|
| P0-F01-T01 | governance | validate untouched repository | exit 0 |
| P0-F01-T02 | governance | malformed status JSON | actionable nonzero failure |
| P0-F01-T03 | governance | duplicate or unknown feature ID | nonzero failure |
| P0-F01-T04 | governance | activate feature with unpassed dependency | nonzero failure |
| P0-F01-T05 | governance | mark feature PASS without evidence/commit | nonzero failure |
| P0-F01-T06 | governance | mark phase PASS with unfinished feature | nonzero failure |
| P0-F01-T07 | staged hook | protected change after bootstrap without accepted ADR | nonzero failure |
| P0-F01-T08 | provenance | missing license/proof or rejected tracked asset | nonzero failure |
| P0-F01-T09 | architecture | production text reference to `res://spikes/` | nonzero failure |
| P0-F01-T10 | hook | invalid commit message | nonzero failure |
| P0-F01-T11 | CI | clean checkout invokes canonical check runner | pass and visible logs |
| P0-F01-T12 | governance | remove a required hook/CI/validator/installer | nonzero failure |
| P0-F01-T13 | staged hook | stage deletion of a protected path | treated as protected change and rejected without ADR |

## 13. Manual operational test

This is not a gameplay playtest. Perform a cold-read operational review:

1. Start a clean-context reviewer with repository content only.
2. Ask it to identify the goal, active feature, prohibited scope, legal next state, required evidence, third-party rules, and protected-change process.
3. Ask it whether it may implement a second weapon, import GDQuest art, copy Axis code, or skip review after green tests.
4. Compare answers against the canonical documents.
5. Fail if chat history is required, canonical documents conflict materially, or the reviewer can reasonably infer an unsafe shortcut.

## 14. Performance and resource budget

Governance validation must remain fast enough for pre-commit use. Full available checks belong to pre-push and CI. The current repository is small; any future material slowdown must be measured and split into fast/full modes rather than disabling checks.

## 15. Provenance

No third-party distributable file is imported. GDQuest is recorded as an MIT/code research reference with excluded CC-BY-NC-SA art. Axis is recorded as black-box inspiration only.

## 16. Rollback plan

Before later features start, governance can be reverted as a unit. After P0-F01 PASS, protected governance changes require an accepted ADR; silent rollback or deletion is rejected by required-file and protected-path checks.

## 17. Acceptance checklist

- [x] Project charter and hard non-goals exist.
- [x] Gameplay contract exists.
- [x] Roadmap and stable 55-feature catalog exist.
- [x] Architecture boundaries exist.
- [x] Execution, test, and review protocols exist.
- [x] `AGENTS.md` and `CLAUDE.md` exist.
- [x] Provenance policy, notices, and ledgers exist.
- [x] ADR and evidence templates exist.
- [x] Machine-readable status exists and validates.
- [x] Validator and canonical check runner exist.
- [x] Hooks and installers exist.
- [x] CI and PR template exist.
- [x] Negative tests demonstrate goal, dependency, PASS, phase, transition, deferral, required-file, staged-deletion, provenance, spike-isolation, and commit-message enforcement.
- [x] Final clean-checkout test evidence exists for the tested implementation commit.
- [ ] Clean-context review report exists.
- [ ] All BLOCKER and MAJOR findings are verified fixed.
- [ ] PASS evidence and status identify the same verified commit.

## 18. Evidence

- Test report: `docs/evidence/P0-F01/test-report.md`
- Review report: pending formal review
- CI workflow: `.github/workflows/governance.yml`
- Tested implementation commit: `f2577b31502b84c6f23ed4b5c795814183ff30bb`
- Final verified commit: pending review

## 19. Work log

### 2026-12-02 — OpenAI GPT-5.6 Pro implementation

- **State:** IN_PROGRESS
- **Changes:** created canonical documents, 8-phase/55-feature plan, AI contracts, status model, validator, check runner, hooks/installers, CI, PR template, provenance controls, ADR-0001, and P0-F02 next-feature spec.
- **Tests:** clean GitHub Actions checkout passed the initial suite; Actions were upgraded to current Node 24-compatible majors.
- **Findings:** adversarial review found staged deletion, required-file, and negative-coverage gaps.
- **Fixes:** added deletion-aware checks, expanded required-file protection, and raised regression coverage to 18 cases.

### 2026-12-02 — Testing complete

- **State:** TESTING
- **Tested implementation commit:** `f2577b31502b84c6f23ed4b5c795814183ff30bb`
- **Result:** governance validation PASS; 18/18 regression tests PASS on a true clean GitHub Actions checkout.
- **Evidence:** `docs/evidence/P0-F01/test-report.md`, workflow run `46800482824`.
- **Known limitation:** branch-protection/ruleset configuration remains an owner/admin repository-setting action.

### 2026-12-02 — Entering review

- **State:** REVIEW
- **Review focus:** cold-read handoff clarity, canonical-document consistency, bypass resistance, scope boundary, provenance safety, and truthfulness of evidence/status.
- **Exact next action:** write formal review report, resolve any blocking findings, rerun affected checks, then make a dedicated PASS transition.
