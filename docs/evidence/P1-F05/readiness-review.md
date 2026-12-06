# P1-F05 Stage A proposal review

- **Feature:** P1-F05
- **Review stage:** READINESS
- **Review type:** INDEPENDENT
- **Reviewer:** Advisor `/root/p1f02_advisor`
- **Date:** 2026-12-06 ICT
- **Planning base:** `a662978e5e374e7776b89d1d289a95360c5715a6`
- **Reviewed proposal:** `c17cea7ae06eee1aa6e7a5b02221dfbeadcaf9ca`
- **Reviewed tree:** `1020ffcef4a2287aebc87858532b49ed449dfb79`
- **Proposed ADR blob:** `a563287f2be971728e4af2a5d28aff0fa9ebe256`

## Dependencies and baselines

P1-F01, P1-F02, P1-F03 and P1-F04 are PASS. Each exact gate witness matches status and is an ancestor of the planning base. The Advisor verified the four historical gate records and their integration evidence, and all current required jobs passed. GitHub had no open CI quarantines. The prior #22 recovery has recorded owner clearance.

- [P1-F02 merge receipt](https://github.com/rua-den/ash-requiem/pull/27#issuecomment-7448102056)
- [Main Governance](https://github.com/rua-den/ash-requiem/actions/runs/47585846395)
- [Main Runtime and Windows](https://github.com/rua-den/ash-requiem/actions/runs/47585846415)
- [Closed quarantine clearance](https://github.com/rua-den/ash-requiem/issues/22#issuecomment-7437877506)

The Advisor independently ran full and exact-range validation with zero errors/warnings. Local Windows Godot import, bootstrap, deterministic smoke, P0-F03 conventions (7), camera (56), targeting (10), hit-feel (8) and Issen (7) headless probes passed on a fresh exported tree of the baseline. The WSL baseline ran all 114 governance regressions successfully. Baseline evidence is in `D:/temp/ash-p1-f05-baseline-a662978`. It is readiness evidence. T01–T06 must run against the final synthesis candidate.

## Review findings and decision scope

The Advisor approved the camera proposal for an owner decision. The camera candidate actually used the shared 26.1 m nominal boom. Orthographic 14 m, fixed yaw 45°, pitch 52°, 60/40 framing and boom shortening follow the measured direction. A first hit inside 5.35 m is explicitly assigned to P2-F03 for closure before its gate. The policy and ownership checks found no conflict with the accepted targeting, hit/clock or Issen ADRs. The reviewer confirmed the dependency ordering, phase witness plan, no-spike boundary, docs-only manual justification and T01–T06 matrix.

The exact reviewed planning diff comprises the ADR proposal, feature spec and gate draft. No product candidate exists yet. The synthesis and P2 handoff remain pending.

## Verdict and handoff

- **Open BLOCKER count:** 0
- **Open MAJOR count:** 0
- **Prepublication state:** BLOCKED

The proposal is fit for owner decision. Obtain approval of the exact ADR-0024 proposal and publish the accepted ADR alone on main. Verify both required main workflows and repeat Stage A on that published authority. Only then update spec, status and gate to READY and complete the docs-only synthesis, cross-review, P1 exit evidence and bounded P2 planning handoff.

## Final Stage A on published authority

Advisor `/root/p1f02_advisor` reviewed accepted ADR-0024 on main `66191c0798d850cf1cd55c2ec5f9fe7a161e5010`, tree `bd0e9874ed079e8dc431dbe395d68c9d65a901a5`, as the sole child delta from the planning base. The restored spec and gate matched the reviewed proposal before this state synchronization. All four PASS witnesses remain ancestors. No open CI quarantine was found. Full and exact publication-range validators passed with zero warnings. The scope, proof, rollback and bounded P2 handoff meet readiness.

- **Readiness verdict:** READY

Both required main workflows passed on the accepted base. [Governance](https://github.com/rua-den/ash-requiem/actions/runs/47589195592) · [Runtime and Windows](https://github.com/rua-den/ash-requiem/actions/runs/47589195666)
