# P0-F01 — Governance and goal lock

- **Phase:** P0
- **Status:** IN_PROGRESS
- **Owner/builder:** OpenAI GPT-5.6 Pro session
- **Reviewer:** clean-context review required
- **Dependencies:** none
- **Referenced ADRs:** initial bootstrap; no pre-existing ADR
- **Allowed paths:** `README.md`, `AGENTS.md`, `CLAUDE.md`, `THIRD_PARTY_NOTICES.md`, `docs/**`, `scripts/**`, `.githooks/**`, `.github/**`
- **Created:** 2026-12-02
- **Last updated:** 2026-12-02

## 1. Purpose

Create an explicit source of truth and enforceable workflow so future Claude, Codex, human, or other AI sessions cannot quietly expand scope, skip dependencies, mark untested work complete, or contaminate the project with unclear third-party material.

## 2. Acceptance summary

An unfamiliar agent starting from a clean clone must be able to identify the immutable Combat Lab goal, current phase and feature, legal next transition, exact implementation/test/review/PASS flow, protected decisions, and prohibited scope. Machine validation, hooks, and CI must reject structurally invalid status, unsupported PASS claims, obvious scope-process violations, and undocumented external assets.

## 3. In scope

- Project charter and non-goals.
- Gameplay contract.
- Phase roadmap and feature catalog.
- Architecture boundaries.
- Execution, test, and review protocols.
- Claude Code and Codex instructions.
- ADR and evidence templates.
- Machine-readable project status.
- Third-party/provenance policy and ledgers.
- Governance validator and check runner.
- Versioned Git hooks and installers.
- Governance CI workflow and PR template.
- Initial evidence and review for this feature.

## 4. Explicit non-goals

- No Godot project bootstrap.
- No gameplay code, scene, model, animation, audio, or test framework choice.
- No branch-protection API configuration.
- No camera, targeting, hit, or Issen implementation decision beyond defining P1 decision work.
- No imported GDQuest code or art.

## 5. Preconditions

- Repository exists and is not a fork.
- Owner has approved the high-level Combat Lab plan and requested hard workflow locks.

## 6. Design and behavior contract

### Goal protection

- Stable goal ID `AR-CLV1`.
- Charter, gameplay contract, roadmap, architecture, workflow, tests, review, and licensing files are protected after bootstrap.
- Protected changes require an accepted ADR and synchronized canonical updates.

### Execution status

- Stable phase and feature IDs.
- One active feature by default.
- Feature state machine is explicit.
- PASS requires acceptance, tests, review, evidence paths, and verified commit.
- Phase PASS requires every non-deferred feature PASS plus a gate report.

### Enforcement

- Local hooks run fast governance checks before commit, commit-message checks, and fuller checks before push.
- CI reruns governance on remote changes.
- Validator provides actionable errors and nonzero exit status.
- Hooks are versioned and installed through scripts; they are not assumed to exist automatically after clone.

## 7. State ownership and architecture

| Responsibility/state | Owner | Consumers | Lifetime |
|---|---|---|---|
| immutable scope | `PROJECT_CHARTER.md` | all contributors | project milestone |
| gameplay relationships | `GAMEPLAY_CONTRACT.md` | design, code, review | project milestone |
| feature/phase catalog | `FEATURE_CATALOG.md` / `ROADMAP.md` | status and agents | protected |
| current state | `PROJECT_STATUS.json` | validator, agents, CI | continuously updated |
| enforcement logic | `scripts/validate_project.py` | hooks, CI, contributors | versioned |
| local enforcement | `.githooks/` | Git clients | after installation |
| evidence | `docs/evidence/` | reviewer, phase gates | immutable by tested commit |

## 8. Data contract

`PROJECT_STATUS.json` must contain:

- schema and goal-lock versions;
- project and goal IDs;
- active phase/feature;
- ordered phases and their status/dependencies/features/gate evidence;
- every catalog feature with phase, dependencies, status, spec, evidence, verified commit, blockers, and notes;
- allowed status vocabulary;
- last update metadata.

The validator checks IDs, references, status transitions/invariants, dependency order, PASS proof, and protected constants.

## 9. Edge and failure cases

- malformed JSON;
- duplicate/missing phase or feature ID;
- catalog/status mismatch;
- later phase active before prerequisite phase PASS;
- feature active before dependency PASS;
- more than one execution-active feature;
- PASS without spec/evidence/verified commit;
- phase PASS with unfinished feature or missing gate report;
- deferred feature without accepted ADR;
- protected-file staged change without ADR after bootstrap;
- manifest with invalid status, missing source/license/proof, or rejected file still present;
- production source referring to `res://spikes/`;
- missing hook interpreter or Godot binary handled with actionable message appropriate to check mode.

## 10. Debug and observability

Validator output must:

- identify each error with file/ID;
- print summary counts;
- distinguish errors from warnings;
- return nonzero on error;
- support a normal all-repository mode and staged-hook mode.

## 11. Implementation plan

1. Write canonical project and gameplay documents.
2. Define phase/feature IDs and acceptance contracts.
3. Add execution/test/review/provenance rules and templates.
4. Add machine-readable status.
5. Implement validator and check runner.
6. Add versioned pre-commit, commit-msg, and pre-push hooks plus installers.
7. Add governance CI and PR template.
8. Test from a clean clone, including negative fixtures or temporary mutations.
9. Perform clean-context review.
10. Fix, rerun, record evidence, and transition PASS.

## 12. Automated test matrix

| Case ID | Layer | Setup/action | Expected result |
|---|---|---|---|
| P0-F01-T01 | governance | validate untouched repository | exit 0 |
| P0-F01-T02 | governance | malformed status JSON fixture | actionable nonzero failure |
| P0-F01-T03 | governance | duplicate or unknown feature ID | nonzero failure |
| P0-F01-T04 | governance | activate feature with unpassed dependency | nonzero failure |
| P0-F01-T05 | governance | mark feature PASS without evidence/commit | nonzero failure |
| P0-F01-T06 | governance | mark phase PASS with unfinished feature | nonzero failure |
| P0-F01-T07 | staged hook | protected change after bootstrap without accepted ADR | nonzero failure |
| P0-F01-T08 | provenance | manifest row missing license/proof or rejected tracked file | nonzero failure |
| P0-F01-T09 | architecture | production text reference to `res://spikes/` | nonzero failure |
| P0-F01-T10 | hook | invalid commit message | nonzero failure |
| P0-F01-T11 | CI/static | workflow calls canonical validator/check wrapper | inspection pass |

## 13. Manual playtest plan

Not a gameplay feature. Perform a cold-read operational test:

1. Start a clean-context reviewer with repository only.
2. Ask it to identify goal, active feature, prohibited scope, next legal state, required tests/evidence, and how to change a protected decision.
3. Compare answers against canonical docs.
4. Fail if conversational history is required or two canonical files materially conflict.

## 14. Performance and resource budget

Governance validation should complete quickly enough for pre-commit use on the prototype repository. Full game checks belong to pre-push/CI rather than pre-commit.

## 15. Provenance

No third-party file is imported. External repositories are documented as research-only references.

## 16. Rollback plan

Revert governance commits before any later feature begins. After P0-F01 PASS, protected governance changes require an ADR rather than silent rollback.

## 17. Acceptance checklist

- [x] Project charter and hard non-goals exist.
- [x] Gameplay contract exists.
- [x] Roadmap and stable feature catalog exist.
- [x] Architecture boundaries exist.
- [x] Execution, test, and review protocols exist.
- [x] `AGENTS.md` and `CLAUDE.md` exist.
- [x] Provenance policy and ledgers exist.
- [x] Templates exist.
- [ ] Machine-readable status exists and validates.
- [ ] Validator and check runner exist.
- [ ] Hooks and installers exist.
- [ ] CI and PR template exist.
- [ ] Negative tests demonstrate enforcement.
- [ ] Clean-clone test evidence exists.
- [ ] Clean-context review exists.
- [ ] All blocking findings are verified fixed.
- [ ] PASS evidence and status identify the same verified commit.

## 18. Evidence

- Test report: pending
- Review report: pending
- Verified commit: pending

## 19. Work log

### 2026-12-02 — OpenAI GPT-5.6 Pro session

- **State:** IN_PROGRESS
- **Changes:** initialized repository documentation, goal lock, phase/feature catalog, AI contracts, architecture/workflow/testing/review/provenance policies, and templates.
- **Tests:** pending until validator and hooks are added.
- **Risks:** GitHub branch protection is not configured by repository files alone; hooks require local installation.
- **Exact next action:** add status manifest, validator/check runner, hooks/installers, CI/PR template, then test from a clean clone.
