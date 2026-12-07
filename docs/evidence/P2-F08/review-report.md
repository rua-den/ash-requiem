# P2-F08 independent product review

- **Feature:** P2-F08
- **Reviewed candidate/commit:** `d8e2bf319a0c61edf1cc2f28d73a3c64bd87c274`
- **Product tree:** `7c0811f655bf9c79d1afdb24a1a94b53dd5053fe`
- **Base:** `a850ae7f981c36d77b7233af0316638d5b058a0b`
- **Reviewer:** `/root/f05_stage_b`
- **Review type:** Independent Stage B and fixes reverified

## Full-diff scope audit

| Path group | Classification | Evidence |
| --- | --- | --- |
| Three combat components and optional player hookup | ALLOWED | Bounded physics query, eligibility, immutable damage and registry. The action runner owns timing and instance IDs |
| Runner registration, physics probe, inherited lab and opener fixture | ALLOWED | Real collector and native Windows acceptance scenes |
| New matching Godot sidecars | CONDITIONAL_JUSTIFIED | Sidecars belong to new scoped scripts |
| Appended provenance, spec/status/gate and evidence | ALLOWED | Project-owned resources and exact product witnesses |

The full diff preserves the earlier input collector, action runner, motor, source lab scenes, export presets, collision conventions and CI. Product and proof avoid hitstop, AI, occlusion, extra effects and damage reactions. All eight required cases passed. The independent reviewer verified the matching insertion-order and genuinely open second-window oracles. The full wrapper passed 114 regression tests and all four stages with 9/9 Godot groups and zero warnings or errors.

## 7. Findings

### P2-F08-B01 — Inherited lab and cumulative hit readout

- **Severity:** MAJOR
- **Status:** VERIFIED
- The inherited route runs one player physics step, keeps the action chain and native timeline, displays a stationary dummy and reports one cumulative hit. Phase and actual visual evidence agree.

### P2-F08-B02 — Bounded events, query filters and required regression cases

- **Severity:** MAJOR
- **Status:** VERIFIED
- Per-tick accepted events retain stable order and immutable payloads. Physics and player integration tests exercise bounded query, eligibility, timing, reset and presentation isolation.

## 10. Verdict

- **Open BLOCKER count:** 0
- **Open MAJOR count:** 0
- **Open MINOR count:** 0
- **Scope-audit verdict:** PASS
- **DoD verdict:** COMPLETE
- **Overall verdict:** PASS

Required remote CI is pending at push. Hold P2-F09 pending exact main CI and independent readiness.
