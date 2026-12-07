# P3-F01 independent product review

- **Feature:** P3-F01
- **Candidate:** `2589f184ba55767f303d542c00a0e7852f35600d`
- **Tree:** `c616d655e2095d63d3812793a2956ebc25b23487`
- **Base:** `bf869f648a3dafaa1c4051d43a9bc43437b47903`
- **Reviewed candidate/commit:** `2589f184ba55767f303d542c00a0e7852f35600d`
- **Reviewer:** `/root/f05_stage_b`
- **Review type:** Independent Stage B and candidate evidence

## Full-diff scope audit

The full candidate diff from the authorized main changes the current-step guard in the existing runner, the optional player binding, three attacks and one animation library, the scenario and probe, runner registration, provenance, and evidence. The independent reviewer verified architectural ownership, the targeted ADR boundary and the lack of future-phase work. Earlier paths outside the amendment retain identical runtime bytes.

## 7. Findings

### P3-F01-R01 — Inherited queued-start guard

- **Severity:** BLOCKER
- **Status:** VERIFIED
- The frozen diagnostic consumed the finisher at tick 76 because it reused the tick-57 telemetry decision. Under ADR-0029 the guard receives only this step’s queued-start result. Independent review and native T05 verified both three-hit continuation and same-step suppression.

### P3-F01-R02 — Target death, interruption and reset coverage

- **Severity:** MAJOR
- **Status:** VERIFIED
- The initial probe forced the runner’s availability and did not complete the route after reset. T03 now drives real input and receiver death, verifies drop, sends R and repeats the route in the same lab.

### P3-F01-R03 — Aim latch and presentation coverage

- **Severity:** MAJOR
- **Status:** VERIFIED
- The initial probe let missing positive events pass. T04 now observes accepted off-axis hits, checks the bound and one-instance latch under changed facing, verifies raw-facing controls and compares equivalent overlay on/off attacks.

### P3-F01-R04 — Native marker and selector diagnostics

- **Severity:** MAJOR
- **Status:** VERIFIED
- Diagnostic trace originally recorded zero swing rotations and empty selector snapshots. The existing animation player now binds the authored P3 library and the lab reads the player-owned selector from the regular HUD update. The fixed native movie and traces show all three authored swings, selector 101 and receiver pulse.

## 10. Verdict

- **Open BLOCKER count:** 0
- **Open MAJOR count:** 0
- **Open MINOR count:** 0
- **Scope-audit verdict:** PASS
- **DoD verdict:** COMPLETE
- **Overall verdict:** PASS
