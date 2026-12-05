# P1-F04 Implementation and Fix Verification

- **Feature:** P1-F04
- **Review stage:** IMPLEMENTATION and FIX_VERIFICATION
- **Review type:** INDEPENDENT
- **Reviewed candidate/commit:** `3b14a2e3216113d0081f9f4efa5b4949a867902f`
- **Product tree:** `a12b9ef1985eba19a9c7d89acc3ec87610addfb5`
- **Publication base:** `9e576e0aed1b0f05e0f213cd2255bf2d17f68b89`
- **READY commit:** `34924912028cc9586bdb7275f1eab9e3c4d9299f`
- **Reviewer:** Cold-context Codex reviewer `/root/p1f04_r2_independent`
- **Date:** 2026-12-05 ICT

## 4. Full-diff scope audit

The readiness commit updates the feature spec and `docs/PROJECT_STATUS.json`, adds the readiness review and initializes the gate. The product commit adds `spikes/issen/{README.md,issen_spike.tscn,issen_spike.gd,issen_rules.gd,issen_probe.gd}` plus four project-owned manifest records. Relative to the original prototype `07b2f061d312b665eb264d840e3dace27c186f7f`, only the rules and probe change. The evidence package completes the gate, adds the required reports/decision brief and creates the spec's conditional P1-F02 readiness handoff stub.

Rules own one bounded Boolean for the active overhead. Action/input timing, ordinary attack recovery, guard/token ownership, runtime input filtering and presentation still use the existing paths. The spike remains disposable under `spikes/issen/` and the scoped diff leaves production, engine settings, CI, prior spikes and canonical policy untouched.

## 6. Definition of Done audit

The dependency P1-F03 is PASS, provenance is project-owned, and the accepted decision has already integrated. The exact product trace confirms the authored timing, deliberate attack, anti-repeat, reset and the guard-to-Deflect transition. The [test report](test-report.md) and the [playtest report](playtest-report.md) connect the performance boundary, required test IDs, visual evidence and affected regressions to the product SHA. The feature-to-successor handoff grants readiness work only. Hosted PR and main CI are the remaining delivery checks after completion evidence is assembled.

## 7. Findings

### P1-F04-R01 — Repeated attack input yielded an unintended True Issen

- **Severity:** MAJOR
- **Stage:** FIX_VERIFICATION
- **Status:** VERIFIED
- **Evidence:** [NPC commitment regression](test-report.md#npc-commitment-regression)

The old runtime could convert 8/20/32 into a True award after recovery. Current real-input trials cover all 12 start phases at each width, short-gap 8/14/32, quiet 8/32, reset/new round and Deflect after an earlier commitment rejection. The new gate rule applies to a fresh rejected edge on that overhead. The row trace identifies the rejected node and the resulting hit or ordinary attack. The quiet control still produces True and the independent Deflect token still works.

### P1-F04-R02 — Expired token retains the previous hint

- **Severity:** MINOR
- **Stage:** IMPLEMENTATION
- **Status:** ACCEPTED_KNOWN_ISSUE
- **Evidence:** [Playtest report and capture](playtest-report.md)

Around frame 550 the primary result shows `TOKEN_EXPIRED`. The secondary HUD still displays `PERFECT GUARD — token armed; press J after contact`. Runtime expiry and post-expiry rejection behave as traced. The issue predates the R01 repair and is tracked here for the next scoped Issen presentation change before phase completion.

## 10. Verdict

- **Open BLOCKER count:** 0
- **Open MAJOR count:** 0
- **Tracked MINOR count:** 1
- **Scope-audit verdict:** PASS
- **DoD verdict:** COMPLETE
- **Overall verdict:** PASS
- **Recommended next state:** PASS after required CI
