# ADR-0019 — One-time T10 proof using scripted input and independent visual review

- **Status:** ACCEPTED
- **Date:** 2026-12-05
- **Owner/authority:** Repository owner
- **Feature/phase:** P1-F03 / P1, PR #16 only
- **Supersedes:** The physical-input repetition and six-number scoring requirements in P1-F03 §11 for this delivery, upon acceptance. ADR-0018 remains the gameplay decision.

## Context

The owner played candidate `ee28b2f3f9564ba621d24783cdb0f950f1a92309` and described the attack as acceptable with a slight delay. They cannot recall the per-mode counts or six scores and asked for automated input. The runtime log confirms 100 completed swings, including 31 whiffs, and records no presentation mode per swing. The scripted keyboard fixture reproduced the complete input sequence with that candidate. The existing T10 result is INCONCLUSIVE.

## Decision

Apply this proof route only to P1-F03 in PR #16 and only while the tested product runtime is byte-identical to `ee28b2f3f9564ba621d24783cdb0f950f1a92309`.

1. Preserve the owner's actual playtest report, including the slight delay and the missing ON/OFF recollection and scores.
2. Use the production-facing input route through `Input.parse_input_event` with probe mode disabled and Godot `4.7.2.stable.official.ed1daf0bf`. Keep an identifiable rendered recording and synchronized case log covering alternating groups of at least 20 hits per mode in HIT-S01, 10 HIT-S02 whiffs, re-entry attempts, reset and HIT-S03/HIT-S04 debug. Bind the fixture, media, log and runtime to the candidate with hashes. Check that the mode switch leaves authoritative hit events stable, whiffs trigger no hit feedback, and inputs and resets leave no stuck action or feedback state.
3. Require a reviewer in a separate session from the builder and recorder to inspect the actual rendered output in both modes and the synchronized logs. A qualified human or an independent vision-capable AI reviewer may perform this review. Record the reviewer identity and evidence locations and require an explicit observation with a verdict for each of the six original rubric dimensions: readable attack commitment, hit/whiff distinction, target reaction, hitstop contribution, camera contribution and OFF-mode clarity. The review must establish that presentation improves impact without obscuring timing, actors or hit-query readability. The six recorded observations replace six subjective numeric scores. The record identifies the reviewer's actual role.
4. Keep `P1-F03-T10` required and retain the validator's required manual evidence path and PASS verdict. T10 may PASS only when the real owner observation, complete scripted trace and independent visual rubric are all present and the reviewer sees no stop/fail condition. Missing evidence or unclear visual results keep the gate open. Complete the separate full-diff DoD review and verify required PR and main CI as usual.

## Scope and publication

After explicit owner acceptance, publish this decision as a prior-base record and verify that publication before applying it to PR #16. Align the P1-F03 T10 row and procedure in the feature specification, the playtest/test reports, and the final review and gate. The existing feature scope controls the rest of the delivery. This decision changes the evidence method for a single case and does not authorize changes to gameplay, validator, workflows, dependencies, or universal manual requirements.

## Revisit and expiry

If the recording lacks either comparison mode, the rendered output and event log cannot be reconciled, the reviewed runtime changes, or the reviewer cannot make a definite judgment, stop and retain T10 as incomplete. Rerun the valid evidence route or collect the original human evidence. This decision is exhausted when PR #16 closes and establishes no precedent for other features or cases.

## Owner acceptance

- Decision: ACCEPTED
- Accepted/rejected by: Repository owner, rua-den
- Date: 2026-12-05 ICT
- Commit/reference: Owner approved ADR-0019 in the PR #16 Codex task, issue-free form reply to the exact proposal at SHA-256 6eaff6a0dec1942ea669b0e7be7b85ed16665cbf0e5c860d5d3f7cf9bac409bf.
