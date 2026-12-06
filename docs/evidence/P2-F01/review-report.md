# P2-F01 Review Report

- **Feature:** P2-F01
- **Review stage:** IMPLEMENTATION
- **Review type:** INDEPENDENT
- **Reviewed candidate/commit:** `21738502229feb1611081b32de75217f8cc0deb5`
- **Date/time:** 2026-12-06 ICT
- **Reviewer:** Independent Advisor `/root/p2f01_review_final`

## 1. Scope and reviewed identities

The independent review covered exact tree `95b551b5cda2be8f4cf38ecf27e316932606c506`, READY parent `8f416e403090ec4a31b49144206276b5b98ac030` and accepted prior base `24809933817c76b328f48d04c0d23e4bc7c2fd57`. Six product paths changed. The collector, additive InputMap, direct fixture, canonical runner and conventions integration, and two project-owned provenance rows match the locked spec. No spike runtime dependency or later-feature behavior entered the product.

## 3. Evidence and architecture

The collector owns bounded input, device state and fixed-tick ordering. The presentation, motor and action authority remain in their respective features. The accepted prior-base ADR and Stage A record are unchanged. Review inspected the actual callback and the fixed-candidate evidence rather than only the runner's exit code. See the [test report](test-report.md).

## 7. Findings

### P2-F01-R01 — Irrelevant input can replace the selected direction

- **Severity:** MAJOR
- **Status:** VERIFIED

Duplicate or unmatched key events and neutral motion from another device preserve current direction. Diagonal release uses state after its source is removed. The independent two-device controls passed on the exact candidate.

### P2-F01-R02 — Locked fixture proof incomplete

- **Severity:** MAJOR
- **Status:** VERIFIED

The committed runner now observes each mapping, button repeat and final release, live and expired inputs across simulated pause, and normalized ordered edges with per-tick directional intent. The same trace passed in both headless processes and native Windows. The focused-headless.log and focused-native.log probes independently verify exact keyboard and gamepad ticks, a separately advanceable action clock, and single consumption per device after resumption.

### P2-F01-R04 — Exact deadzone boundary

- **Severity:** MAJOR
- **Status:** VERIFIED

At 0.20 the inactive pad no longer takes direction from the active source. The numeric guard and distinct boundary controls were reviewed and independently replayed.

### P2-F01-R05 — Sequence reuse after focus loss

- **Severity:** MAJOR
- **Status:** VERIFIED

Reset clears held state and pending edges and preserves lifetime sequence. The fresh same-tick edge now advances the sequence identifier in the targeted negative control.

## 10. Verdict

- **Open BLOCKER count:** 0
- **Open MAJOR count:** 0
- **Scope-audit verdict:** PASS
- **DoD verdict:** COMPLETE
- **Overall verdict:** PASS

The verdict binds to the tested product. The exact delivery range needs review and green PR CI. The PR stays open for owner review before any integration. Integrated main CI remains outstanding.
