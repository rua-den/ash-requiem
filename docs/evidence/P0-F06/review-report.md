# P0-F06 Review Report

- **Feature:** P0-F06 — CI and Windows export smoke
- **Review stage:** IMPLEMENTATION / FIX_VERIFICATION / DoD
- **Review type:** SELF-REVIEW / cold review; owner requested continuation without waiting for @milo
- **Reviewed candidate/commit:** `5cc20b6cc123f629f057e67965776f7cd284fecc`
- **Permanent-CI READY base:** `44bf0d14678c8857488f66b1c0357464e06816f1`
- **ADR-0010 repair base:** `ab38fdbe0025f66576f93d18ece04297c973710d`
- **Delivered main merge:** `0e517909fcd08ba568111ba1a640324d61349c14`
- **Date:** 2026-12-02 ICT
- **Referenced ADRs:** ADR-0009, ADR-0010

## 1. Full diff and authorization audit

Full final candidate snapshot relative to the P0-F06 READY base contains:

- historical `.github/workflows/p0-f02-bootstrap.yml` replaced by permanent `.github/workflows/p0-f06-ci.yml`;
- `docs/EXECUTION_PROTOCOL.md` P0-F06 local-equivalence section;
- P0-F06 status/spec/evidence metadata;
- ADR-0010;
- exactly one protected regression-test repair in `scripts/test_governance.py`.

Authorization:

- permanent/QA workflow + Execution Protocol paths: ADR-0009 already in the permanent-CI implementation base;
- `scripts/test_governance.py`: ADR-0010 already in the repair candidate base.

No same-push authorization is used.

Explicitly unchanged:

- `.github/workflows/governance.yml`;
- production governance validator modules;
- `scripts/run_checks.py`;
- project settings/export preset;
- bootstrap/test fixtures;
- gameplay/spike/content/plugin/assets.

QA-only workflow remains outside product history.

**Scope-audit verdict: PASS**

## 2. Governance-regression finding and fix

First phase-closure attempt revealed `test_phase_pass_requires_features` relied on the live project still having a non-PASS P0 feature. Once P0-F06 closed, its copied baseline became a valid all-PASS P0 and the negative test stopped producing its target error.

ADR-0010 authorized the minimal repair. Final candidate changes the test so it explicitly sets copied P0-F06 to `PLANNED` before setting copied P0 to PASS, then asserts the specific `P0 PASS requires P0-F06 PASS or DEFERRED` error.

This changes test setup only; production validator logic is untouched.

Verification:

- final candidate Governance PR PASS;
- final permanent Linux/Windows CI PASS;
- final main Governance PASS;
- final main permanent CI PASS;
- phase closure can now exercise an all-real-features-PASS status without breaking the negative regression test.

Finding status: **VERIFIED**.

## 3. Permanent CI review

- every PR/main push, no path filter;
- PR exact-head checkout; push exact `github.sha`;
- unchanged Governance remains merge-ref/protected-policy signal;
- `contents: read` only, no secrets/write token;
- official GitHub actions only;
- official Godot SHA-512 verification and exact version;
- writable isolated Linux HOME/XDG;
- canonical wrapper + direct P0-F02/P0-F03 checks;
- Windows clean import/export/external launch;
- bounded launch timeout;
- captured Godot diagnostic scans;
- 3-day artifacts.

PASS.

## 4. Negative-proof review

Final QA separates workflow-history base from product authorization base. It verifies both:

- QA branch range from accepted P0-F06 READY base;
- product candidate range from ADR-0010 base.

Only exact intended fixture failure can emit `AR_P0_F06_NEGATIVE_VERIFIED`; setup/wrong failure returns exit 2.

PASS.

## 5. Definition of Done

| DoD item | Evidence | Result |
| --- | --- | --- |
| Dependencies remain PASS | P0 status + runtime regressions | PASS |
| Permanent Governance green | 46900165179 / 46900922078 | PASS |
| Linux PR/main CI | 46900165222 / 46900922433 | PASS |
| Windows PR/main export/launch | same runs | PASS |
| Controlled failure blocks CI | 46900692968 | PASS |
| Exact SHA identity | candidate/main logs | PASS |
| Local/hosted equivalence documented | Execution Protocol | PASS |
| Security/artifact constraints | workflow audit | PASS |
| Historical workflow retired | full diff | PASS |
| QA workflow absent from product | history audit | PASS |
| State-dependent test defect fixed with prior authorization | ADR-0010 + final runs | PASS |
| Full scope audit | this report | PASS |
| Operational validation | operational report | PASS |
| Zero open BLOCKER/MAJOR/MINOR | this review | PASS |
| Remote delivery checks | final PR/main runs | PASS |
| No P1 implementation in closure | diff/status | PASS |

**DoD verdict: COMPLETE**

## 6. Findings

- **P0-F06-I01 MINOR — evidence line formatting:** fixed before earlier workflow freeze; verified.
- **P0-F06-I02 MAJOR — state-dependent phase-pass regression test:** found by required phase closure, fixed under ADR-0010, fully retested; VERIFIED.
- **P0-F06-I03 NOTE — 7-Zip archive-probing warning:** tool-only warning on checksum-verified TPZ, not a Godot diagnostic; no action required.
- **P0-F06-I04 NOTE — invalid QA after ADR-0010:** QA 46900486446 correctly failed without marker when using a pre-ADR product base; replaced by valid 46900692968.

Open findings: BLOCKER 0, MAJOR 0, MINOR 0.

## 7. Verdict

- **Scope-audit verdict:** PASS
- **DoD verdict:** COMPLETE
- **Overall verdict:** PASS
- **Recommended P0-F06 state:** PASS
- **Recommended phase state:** P0 REVIEW, then P0 PASS after integrated phase-gate review.
