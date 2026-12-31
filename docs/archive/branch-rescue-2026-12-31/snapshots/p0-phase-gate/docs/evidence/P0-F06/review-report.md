# P0-F06 Review Report

- **Feature:** P0-F06 — CI and Windows export smoke
- **Review stage:** IMPLEMENTATION / DoD
- **Review type:** SELF-REVIEW / fresh cold review (owner requested takeover instead of waiting for @milo)
- **Reviewed candidate/commit:** `9edc5b48e4c94d19523ced117a371f8349f07c39`
- **Accepted READY base:** `44bf0d14678c8857488f66b1c0357464e06816f1`
- **Delivered main merge:** `605893028ec4233e82ab6db82b6a2736ed25fc0c`
- **Date:** 2026-12-02 ICT
- **Reviewer:** OpenAI GPT-5.6 Sol, Advisor role
- **Test evidence:** `docs/evidence/P0-F06/test-report.md`
- **Operational evidence:** `docs/evidence/P0-F06/operational-smoke-report.md`
- **Referenced ADR:** ADR-0009 ACCEPTED

## 1. Full product scope audit

Frozen candidate product diff from READY base is limited to:

- historical `.github/workflows/p0-f02-bootstrap.yml` replaced by `.github/workflows/p0-f06-ci.yml`;
- `docs/EXECUTION_PROTOCOL.md` local/CI equivalence section;
- P0-F06 spec/status work-log metadata.

Evidence/status commits after the candidate add only P0-F06 reports and gate metadata.

Explicitly unchanged:

- `.github/workflows/governance.yml`;
- `scripts/run_checks.py` and all governance/provenance scripts/tests;
- `project.godot`, `export_presets.cfg`, bootstrap files and P0-F04 fixtures;
- gameplay/input/camera/targeting/combat/enemy/UI/audio/style/soul paths;
- third-party/project asset payloads.

QA-only `.github/workflows/p0-f06-ci-qa.yml` exists solely on `qa/p0-f06-ci` and is absent from product history.

**Scope-audit verdict: PASS**

## 2. Trigger, identity and security review

- permanent workflow runs on every PR and main push, no path filter;
- PR jobs explicitly checkout `github.event.pull_request.head.sha`; push jobs use `github.sha`;
- Linux fetches full history and validates the usable PR/push base;
- unchanged Governance retains merge-ref policy/integration semantics on PRs;
- job token is `contents: read` only;
- no secrets or write permission;
- only official `actions/checkout@v7`, `actions/setup-python@v7`, `actions/upload-artifact@v4`;
- Godot editor/template downloads use official release URLs and official SHA-512 list;
- retained artifacts are 3 days;
- downloaded tools/builds are not committed.

PASS.

## 3. Runtime/error-propagation review

Linux:

- `set -euo pipefail` preserves shell failures;
- canonical wrapper exit propagates through `tee`;
- Godot logs are scanned for unexpected `ERROR:` / `WARNING:`;
- direct bootstrap and P0-F03 markers are asserted.

Windows:

- `$ErrorActionPreference = "Stop"`;
- explicit `$LASTEXITCODE` checks after Godot import/export;
- export file presence asserted;
- external process has 30-second bound and exit-code check;
- both bootstrap markers asserted;
- captured Godot logs scanned for unexpected diagnostics.

QA negative:

- canonical wrapper exit captured through `PIPESTATUS[0]`;
- only exit 1 is accepted;
- earlier governance/Python/import stages must be PASS;
- one exact FAIL summary and exact sentinel/message required;
- wrong setup/failure exits 2 without verification marker.

PASS.

## 4. Acceptance and regression audit

All P0-F06-T01 through T08 PASS. Candidate PR, completion-head and actual main delivery checks are green. Main exact-sha Linux/Windows behavior matches candidate proof.

Earlier P0 invariants remain demonstrated:

- locked Godot project imports/starts;
- deterministic test runner passes and controlled failure blocks;
- keyboard/device-neutral input/collision/debug conventions still validate;
- provenance/governance 35-test suite remains green;
- Windows development export launches.

PASS.

## 5. Findings

### P0-F06-I01 — evidence newline formatting

- **Severity:** MINOR
- **Area:** evidence readability
- **Observed:** first implementation draft printed a literal `\n` in two evidence lines.
- **Resolution:** corrected before final candidate freeze and reran full candidate PR CI.
- **Status:** VERIFIED on `9edc5b48e4c94d19523ced117a371f8349f07c39`.

No open BLOCKER, MAJOR or MINOR remains.

The 7-Zip extraction tool emits an archive-probing warning while opening the checksum-verified Godot TPZ. Required files extract successfully and all Godot import/export/launch logs are clean. This is a NOTE, not a product/Godot warning.

## 6. Definition of Done

| DoD item | Evidence | Result |
| --- | --- | --- |
| Dependencies remain PASS | status + full P0 regression | PASS |
| Permanent Governance remains green | candidate/completion/main Governance | PASS |
| Linux headless CI on PR/main | 46896895719 / 46898200793 | PASS |
| Windows export/launch on PR/main | same permanent runs | PASS |
| Controlled failing test blocks CI | 46897224856 + verification marker | PASS |
| Exact PR/main SHA identity | hosted logs | PASS |
| Local equivalents documented | `docs/EXECUTION_PROTOCOL.md` | PASS |
| Artifact retention/security | workflow audit + artifacts | PASS |
| Historical P0-F02 workflow retired | full candidate diff | PASS |
| QA workflow absent from product | range audit | PASS |
| Full diff scope audit | this report | PASS |
| Provenance/legal boundary preserved | no payload/import change; governance green | PASS |
| Required operational validation | operational report | PASS |
| Zero open BLOCKER/MAJOR | this review | PASS |
| Fix retested | final candidate PR + main runs | PASS |
| Required remote CI | PR and main Governance/P0-F06 CI | PASS |
| Handoff avoids P1 implementation | closure/status only | PASS |

**DoD verdict: COMPLETE**

## 7. Verdict

- **Open BLOCKER:** 0
- **Open MAJOR:** 0
- **Open MINOR:** 0
- **Scope-audit verdict:** PASS
- **DoD verdict:** COMPLETE
- **Overall verdict:** PASS
- **Recommended feature state:** PASS
- **Recommended phase state:** P0 REVIEW, followed by P0 phase-gate PASS if the integrated phase review succeeds.
