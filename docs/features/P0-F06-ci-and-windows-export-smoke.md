# P0-F06 — CI and Windows export smoke

- **Phase:** P0
- **Status:** PASS
- **Planning baseline:** `517b99a10122669909d1a1a977d0cfb12a33b5a1`
- **Dependencies:** P0-F02 PASS, P0-F04 PASS, P0-F05 PASS
- **Catalog:** P0-F06 — CI and Windows export smoke
- **Referenced ADRs:** ADR-0005 and ADR-0007 as historical precedents; [ADR-0009](../decisions/ADR-0009-p0-f06-permanent-ci.md) is ACCEPTED and must already exist in the implementation base.
- **Gate:** [P0-F06 gate](../evidence/P0-F06/gate.json)
- **Readiness review:** [P0-F06 readiness review](../evidence/P0-F06/readiness-review.md)
- **Builder:** OpenAI GPT-5.6 Sol
- **Reviewer:** SELF-REVIEW / Advisor cold review; owner explicitly requested continuation without waiting for @milo
- **Updated:** 2026-12-02 ICT

## 1. Outcome and catalog contract

P0-F06 converts the proven P0 tooling pieces into the permanent minimum CI contract for ASH REQUIEM.

The delivered repository must have:

- the existing permanent Governance check on pull requests and main pushes;
- a permanent Linux headless job that runs the same minimum project checks expected locally;
- a permanent Windows development-export/launch smoke on the same product SHA;
- short bounded artifact retention for diagnostics/build proof;
- durable local-equivalent commands;
- hosted proof that an intentional harness failure makes CI fail for the right reason.

P0-F06 does **not** add gameplay, input/controller implementation, project settings, export presets, test fixtures, plugins or third-party project material.

## 2. Definition of Ready

- [x] P0-F02 PASS and provides proven Godot/bootstrap/export behavior.
- [x] P0-F04 PASS and provides canonical wrapper + controlled intentional failure fixture.
- [x] P0-F05 PASS and final provenance/governance checks.
- [x] Existing CI topology and historical workflow responsibilities are inventoried.
- [x] Permanent/QA workflow separation is defined.
- [x] Exact target-SHA, base-ref, engine, permission and artifact rules are defined.
- [x] Stable test IDs and operational proof are defined.
- [x] Rollback and old-workflow retirement are defined.
- [x] ADR-0009 is owner-accepted and `rua-den` is designated QA publisher.
- [x] Final readiness review has zero open BLOCKER/MAJOR and spec/gate/status are synchronized to READY.

## 3. Scope Contract

### Allowed product paths

| Path | Change | Purpose |
| --- | --- | --- |
| `.github/workflows/p0-f06-ci.yml` | ADD | Permanent Linux headless + Windows dev-export CI on PR/main. |
| `.github/workflows/p0-f02-bootstrap.yml` | DELETE | Retire historical path-filtered P0-F02 workflow after behavior is absorbed. |
| `docs/EXECUTION_PROTOCOL.md` | UPDATE | Durable P0-F06 local/CI equivalence commands only. |
| `docs/features/P0-F06-ci-and-windows-export-smoke.md` | UPDATE | Feature scope/work log/completion. |
| `docs/evidence/P0-F06/**` | ADD/UPDATE | Gate, tests, operational and review evidence. |
| `docs/PROJECT_STATUS.json` | UPDATE | Truthful feature state/handoff. |

### Conditional QA-only path

| Path | Constraint |
| --- | --- |
| `.github/workflows/p0-f06-ci-qa.yml` | May exist only on `qa/p0-f06-ci`; never merge into product branch/main. Exact purpose is controlled-failure proof. |

### Explicitly unchanged protected paths

- `.github/workflows/governance.yml`;
- `scripts/run_checks.py`;
- `scripts/validate_project.py`;
- governance/provenance scripts and tests;
- `docs/PROJECT_CHARTER.md`, `docs/GAMEPLAY_CONTRACT.md`, `docs/ARCHITECTURE.md`, `docs/TEST_STRATEGY.md`, `docs/REVIEW_PROTOCOL.md`, `docs/THIRD_PARTY_POLICY.md`.

### Forbidden paths/behavior

- `project.godot`, `export_presets.cfg`, bootstrap scenes/scripts and existing test fixtures;
- player/combat/camera/targeting/enemy/UI/audio/style/soul implementation;
- `addons/`, `third_party/`, external assets or plugins;
- branch-rule/admin changes, secrets, write tokens or marketplace actions;
- engine upgrade or changed Windows preset;
- generic CI framework/extraction beyond the two P0-F06 workflow files.

**Change budget:** one permanent workflow add, one historical workflow delete, one durable execution-doc section, one QA-only workflow on isolated history, and feature-local evidence/status.

## 4. CI architecture and ownership

### Existing Governance

`.github/workflows/governance.yml` remains unchanged and remains the fast dedicated protected-range/status/provenance/Python check.

### Permanent P0-F06 CI

`.github/workflows/p0-f06-ci.yml` owns runtime/build equivalence:

- triggers: every `pull_request`, every push to `main`, and `workflow_dispatch` once present on the default branch; pre-merge acceptance uses `pull_request`, not manual dispatch;
- no path filter;
- `contents: read` only;
- exact product target SHA is resolved and verified for both PR and push events; PR jobs explicitly use `github.event.pull_request.head.sha` instead of GitHub's default synthetic merge ref;
- full Git history is available to the Linux job;
- Linux uses the canonical wrapper and affected P0 regressions;
- Windows uses the existing development export preset and external launch smoke;
- no expected-red job exists in permanent product CI.

### Isolated negative proof

`.github/workflows/p0-f06-ci-qa.yml` is not product code. It exists only to prove that the existing P0-F04 controlled failure causes the canonical wrapper and hosted job to fail for the intended assertion.

## 5. Locked environment and artifacts

- Engine: `4.7.2.stable.official.ed1daf0bf`.
- Downloads: official Godot GitHub release only, verified with official `SHA512-SUMS.txt`.
- Linux runner: `ubuntu-latest`, Python 3.12.
- Windows runner: `windows-latest`.
- Windows preset: existing `Windows Development`; no preset edit.
- Linux writable runtime paths: isolated HOME/XDG under runner temp.
- Artifact retention: **3 days**.
- Linux artifact: version + wrapper/bootstrap/P0-F03 logs.
- Windows artifact: version + import/export/launch logs + development build.
- QA negative artifact: exact verification log.
- No artifact is committed back to Git.

## 6. Durable local equivalents

P0-F06 must record these in `docs/EXECUTION_PROTOCOL.md`.

### Governance

```text
python scripts/run_checks.py --governance-only --base-ref <base>
```

### Linux/portable full check

With `GODOT_BIN` set to verified Godot 4.7.2:

```text
python scripts/run_checks.py --all --require-godot --base-ref <base>
GODOT_BIN --headless --path . -- --smoke-test
GODOT_BIN --headless --path . --script res://tests/p0_f03/validate_conventions.gd
```

### Controlled local negative

Only in a disposable/intentional validation invocation:

```text
AR_TEST_INCLUDE_FAILURE=1 python scripts/run_checks.py --all --require-godot
```

Expected: wrapper exit 1 only at the Godot automated-test stage, with default fixture PASS and the intentional sentinel FAIL.

### Windows development export

Equivalent PowerShell sequence uses the verified editor/templates, clean import, then:

```text
& $env:GODOT_BIN --headless --path . --export-debug "Windows Development" "build/windows/ASH_REQUIEM.exe"
build/windows/ASH_REQUIEM.console.exe --rendering-driver d3d12 --audio-driver Dummy -- --smoke-test
```

The actual executable choice may fall back to `ASH_REQUIEM.exe` when no console companion is emitted; both bootstrap markers and exit 0 are required.

## 7. Stable test matrix

### P0-F06-T01 — permanent Governance remains green

Existing `governance.yml` remains unchanged. On pull requests it validates GitHub's synthetic PR merge ref against the PR base; after delivery it validates the actual main push range. This is the merge-integration/protected-policy signal, not the exact-head identity signal.

The exact frozen product head is validated separately by the P0-F06 Linux job in T02/T04. PR Governance, completion-head Governance and main Governance must all be green.

### P0-F06-T02 — Linux headless permanent CI

Permanent P0-F06 Linux job on the exact product SHA must:

- verify official Godot checksum/version;
- run canonical full wrapper with accepted base when available;
- pass all current governance/provenance Python regressions;
- pass P0-F04 default harness;
- pass bounded P0-F02 bootstrap markers;
- pass P0-F03 T01–T07 summary;
- contain zero unexpected Godot `ERROR:` / `WARNING:`.

### P0-F06-T03 — Windows development export/launch

Permanent Windows job on the same product SHA must:

- verify editor and template checksums/version;
- clean import;
- export `Windows Development`;
- launch outside the editor and exit within 30 seconds;
- print both bootstrap READY markers;
- contain zero unexpected Godot `ERROR:` / `WARNING:`;
- upload the build/log artifact with 3-day retention.

### P0-F06-T04 — trigger and candidate identity

The permanent workflow must run for a product pull request and later for the main merge with no path filter. Logs must prove each job checked out the intended full product target SHA. PR proof may not rely on an unverified synthetic merge ref.

### P0-F06-T05 — controlled failure blocks CI

On isolated `qa/p0-f06-ci`, pin the same frozen product candidate and run the canonical wrapper with `AR_TEST_INCLUDE_FAILURE=1`.

Required outcome:

- governance/Python/import stages pass;
- default deterministic fixture PASS;
- intentional fixture FAIL with exactly `intentional_failure_sentinel` and `expected 7, observed 6`;
- wrapper exit 1;
- marker `AR_P0_F06_NEGATIVE_VERIFIED` emitted only after verification;
- hosted job conclusion FAILURE.

Wrong failure/setup/timeout/success is not proof.

### P0-F06-T06 — permissions and artifact retention

Audit final workflow YAML and hosted runs:

- `contents: read` only;
- no secrets/write permissions;
- only official GitHub actions;
- direct Godot downloads checksum-verified;
- all P0-F06 artifacts use 3-day retention;
- no build/tool artifact enters the repository.

### P0-F06-T07 — local/CI equivalence

Compare permanent CI commands against the durable `docs/EXECUTION_PROTOCOL.md` local equivalents. The local canonical wrapper and hosted Linux job must exercise the same minimum governance/import/test path; Windows local equivalent must use the same preset and launch markers as hosted Windows.

### P0-F06-T08 — retirement and P0 regression

Final product candidate must:

- remove `.github/workflows/p0-f02-bootstrap.yml`;
- retain unchanged `.github/workflows/governance.yml`;
- contain no QA-only workflow;
- keep P0-F02, P0-F03, P0-F04 and P0-F05 PASS;
- pass provenance/scope audit with no gameplay or third-party additions.

## 8. Operational validation

This tooling feature has no player-facing playtest. Operational validation is still mandatory:

1. inspect the exact PR workflow run for both permanent jobs;
2. inspect the isolated expected-red QA job and marker;
3. reproduce local-equivalent commands where the current environment supports them;
4. compare exact candidate SHAs, engine version, exits, markers and artifact retention;
5. after merge, inspect both Governance and permanent P0-F06 CI on main.

Record all results in `docs/evidence/P0-F06/operational-smoke-report.md`.

## 9. Review plan and Definition of Done

Implementation review must audit:

- exact READY base and ADR authorization;
- full product changed-file list;
- workflow trigger/permission/target-SHA semantics;
- shell/PowerShell error propagation;
- checksum/version verification;
- artifact retention;
- negative verification cannot produce a false expected-red;
- no historical P0-F02 workflow remains active;
- QA-only workflow is absent from product history;
- T01–T08 all identify the same candidate where applicable;
- required PR/main CI is green.

P0-F06 PASS requires:

- all dependencies remain PASS;
- T01–T08 PASS;
- operational report PASS;
- scope audit PASS;
- review PASS with zero open BLOCKER/MAJOR;
- DoD COMPLETE;
- product PR Governance green on GitHub's merge ref, while P0-F06 CI is green on the exact frozen head candidate;
- delivery uses a merge commit that preserves that candidate SHA (no squash/rebase of the evidence-bound candidate);
- main Governance and P0-F06 CI green after merge;
- exact handoff to P1-F01 readiness; no P1 implementation in the P0-F06 closure.

## 10. Rollback and recovery

Before merge, repair or revert the permanent workflow candidate as one coherent P0-F06 package and rerun all affected proof. If the final main P0-F06 CI fails, P0-F06 must not be treated as safely complete and dependent P1 work must stop until a governed recovery is recorded.

Do not silently reactivate the old P0-F02 workflow as a fallback after P0-F06 completion.

## 11. Readiness closure / next legal action

**READY after this documentation-only packet lands on main and Governance passes.**

The owner accepted ADR-0009 for the exact protected paths and designated `rua-den` as QA workflow publisher. Advisor performed a fresh SELF-REVIEW because the owner explicitly requested continuation without waiting for @milo.

Next legal action after the accepted READY base is on main: seed the isolated QA branch from that base, implement only the authorized permanent workflow/Execution Protocol changes on a product branch, freeze a candidate, then run T01–T08.


## 12. Implementation start — 2026-12-02

Implementation starts from accepted READY base `44bf0d14678c8857488f66b1c0357464e06816f1`, which already contains owner-accepted ADR-0009. The product change adds the permanent P0-F06 runtime/Windows workflow, removes the historical path-filtered P0-F02 bootstrap workflow after absorbing its smoke behavior, and adds the durable local-equivalence section to `docs/EXECUTION_PROTOCOL.md`.

The existing Governance workflow, canonical scripts, project settings, export preset, fixtures, gameplay paths and third-party/provenance policy are unchanged. The isolated controlled-failure workflow remains branch-only and is not part of the product candidate.


## 13. Candidate freeze and premerge proof — 2026-12-02

Product candidate `9edc5b48e4c94d19523ced117a371f8349f07c39` is frozen. PR Governance and permanent Linux/Windows CI are green on the candidate, and isolated QA run 46897224856 provides marker-verified expected-red proof. T02, T03 and T05–T08 pass. T01/T04 remain pending only for completion-head/main delivery observations.

No candidate code/workflow change is permitted after this freeze except a reviewed fix followed by full rerun. Evidence/status commits may follow without changing the frozen product behavior.


## 15. Phase-gate regression finding — 2026-12-02

The first P0 closure attempt correctly failed required Governance because `test_phase_pass_requires_features` relied on the live P0 status still containing a non-PASS feature. With P0-F06 ready to close, that hidden assumption becomes false and the negative test no longer constructs an invalid phase state.

The permanent workflow/runtime implementation remains valid and green, but the final candidate is invalidated until the protected regression test is repaired under ADR-0010 and all candidate/QA/main checks are refreshed. No acceptance criterion is weakened.


## 16. Final candidate and completion — 2026-12-02

ADR-0010 repaired the state-dependent phase-pass negative regression without changing production validation. Final candidate `5cc20b6cc123f629f057e67965776f7cd284fecc` passed Governance, permanent Linux/Windows CI and marker-verified controlled-failure QA. Merge `0e517909fcd08ba568111ba1a640324d61349c14` then passed required main Governance and permanent CI.

P0-F06-T01–T08, scope audit and DoD are PASS with zero open BLOCKER/MAJOR/MINOR. P0-F06 is complete. The handoff selects P1-F01 only as BLOCKED/readiness; no spike implementation is included.
