# P0-F01 Test Report

- **Feature:** P0-F01 — Governance and goal lock
- **Report status:** PASS
- **Tested commit:** `f2577b31502b84c6f23ed4b5c795814183ff30bb`
- **Date/time:** 2026-12-02
- **Tester/agent:** OpenAI GPT-5.6 Pro with GitHub Actions clean-checkout execution
- **Engine version:** not applicable; `project.godot` intentionally does not exist in P0-F01
- **OS/build:** GitHub-hosted Ubuntu 26.04.1, runner `2.338.2`, Python `3.12.16`
- **Related feature spec:** `docs/features/P0-F01-governance-and-goal-lock.md`
- **Workflow run:** GitHub Actions run `46800482824`, job `143185356559`

## Scope tested

This report verifies the governance layer only:

- canonical repository validation;
- exact phase and feature ID sets;
- hard-locked `AR-CLV1` goal statement;
- dependency and one-active-feature rules;
- PASS and phase-gate evidence requirements;
- state-transition checks;
- ADR acceptance and deferral rules;
- required enforcement-file checks;
- staged deletion coverage;
- protected-change policy after bootstrap;
- third-party manifest/commercial-use rejection;
- production-to-spike dependency rejection;
- feature-scoped commit-message policy;
- true clean checkout through GitHub Actions.

Godot import, gameplay, export, and engine tests are intentionally outside P0-F01 and begin in later P0 features.

## Environment and configuration

- **Checkout:** full clean checkout using `actions/checkout@v7`, `fetch-depth: 0`
- **Python setup:** `actions/setup-python@v7`, Python 3.12.16
- **Permissions:** repository contents read-only in CI
- **Command:** `python scripts/run_checks.py --governance-only`
- **Repository head verified by CI:** `f2577b31502b84c6f23ed4b5c795814183ff30bb`

## Commands

```text
python scripts/validate_project.py --all
python -m unittest discover -s scripts -p test_*.py -v
python scripts/run_checks.py --governance-only
```

The workflow executes the canonical wrapper, which runs the first two commands and propagates nonzero exit codes.

## Automated results

| Suite/case | Result | Count | Artifact/log |
|---|---|---:|---|
| Complete working-tree governance validation | PASS | 1 | GitHub Actions run `46800482824` |
| Governance regression suite | PASS | 18/18 | Job `143185356559` |
| Hard goal-lock mutation | PASS | 1 negative fixture | `test_goal_statement_is_hard_locked` |
| Unknown feature/dependency/active-feature rejection | PASS | 3 fixtures | regression log |
| Unsupported feature/phase PASS rejection | PASS | 2 fixtures | regression log |
| Illegal transition/deferral rejection | PASS | 2 fixtures | regression log |
| Required enforcement-file/deletion checks | PASS | 3 fixtures | regression log |
| Protected change without accepted ADR | PASS | 1 fixture | regression log |
| Invalid external asset provenance | PASS | 1 fixture | regression log |
| Production dependency on `res://spikes/` | PASS | 1 fixture | regression log |
| Commit message and feature-scope rules | PASS | 1 grouped fixture | regression log |
| Malformed status JSON | PASS | 1 fixture | regression log |

## Clean-checkout result

GitHub Actions initialized an empty Git repository, fetched `main`, checked out the exact tested commit, installed Python 3.12.16, and ran the canonical governance command successfully. No local untracked file, cached module, or conversational context was required.

The final log reports:

```text
Governance validation PASSED.
Ran 18 tests in 0.007s
OK
PASSED: governance validation
PASSED: governance regression tests
Godot checks skipped: --governance-only.
```

## Failures and fixes during this cycle

| Finding/bug | Root cause | Fix commit | Regression coverage | Retest result |
|---|---|---|---|---|
| Protected staged deletion could evade policy | Git diff filter omitted `D` | `077e26e0e0ec0c168af96064a9c8da0c9e5fae24` | `test_staged_diff_includes_deletions` | PASS |
| Hook/CI/validator/installers were not all required files | Required-file set was incomplete | `077e26e0e0ec0c168af96064a9c8da0c9e5fae24` | `test_enforcement_files_are_required`, `test_missing_required_file_is_rejected` | PASS |
| Several specified bypass paths were only indirectly covered | Initial suite focused on status invariants | `05e03059a38a3f02d22c13cb9dcf53ba96af2fb6` | provenance, spike, protected-change, commit-message, malformed-JSON tests | coverage added |
| Expanded suite failed its malformed-JSON fixture | Temporary fixture was outside validator root, so diagnostic path formatting failed before the intended assertion | `f2577b31502b84c6f23ed4b5c795814183ff30bb` | fixture patches validator root to its temporary repository | PASS |
| GitHub Actions emitted deprecated Node-runtime warnings | Workflow used older action majors | `9cf7218f1353329f3ca30170c4ffee8112a47c90` | clean workflow execution with `checkout@v7` and `setup-python@v7` | PASS, no old-Node warning |

A failed intermediate run (`46800368878`) is retained as evidence that CI blocked a bad test commit instead of being ignored. The corrected commit passed in run `46800482824`.

## Manual operational coverage

The formal cold-read documentation review is recorded separately in `review-report.md`. No gameplay playtest is applicable to this feature.

## Known limitations

- Versioned Git hooks require running the installer after clone; Git does not activate repository-contained hooks automatically.
- GitHub branch protection/ruleset configuration is an administrative repository setting and is not created by these files. CI exists and runs, but the owner must require the `Governance` check in GitHub settings for server-side merge enforcement.
- P0-F01 validates governance only. Godot availability, import, tests, and Windows export become mandatory in P0-F02 through P0-F06.

## Evidence integrity

- [x] Tested commit exists and is the commit checked out by CI.
- [x] Commands are reproducible through `scripts/run_checks.py`.
- [x] Clean-checkout logs identify all regression cases.
- [x] The failed intermediate run is disclosed.
- [x] No mandatory governance test is skipped, quarantined, or flaky in the final run.
- [x] Test scope matches the P0-F01 non-gameplay feature boundary.

## Verdict

- **Verdict:** PASS
- **Next state recommendation:** REVIEW
- **Notes:** Automated governance acceptance is complete for commit `f2577b31502b84c6f23ed4b5c795814183ff30bb`. Formal review must still verify document consistency, scope lock, handoff clarity, and known administrative limitations before feature PASS.
