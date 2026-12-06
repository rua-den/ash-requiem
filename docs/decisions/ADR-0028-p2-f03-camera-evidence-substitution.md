# ADR-0028 — P2-F03 camera evidence substitution

- **Status:** ACCEPTED
- **Date:** 2026-12-06 ICT
- **Owner/authority:** Repository owner
- **Feature/phase:** P2-F03 / P2
- **Planning base:** `cac60564bbc395b9c0caab660d02419e787b277c`

## Context

The owner played all six reference layouts on Windows at 1280×720 using the export of candidate `dcdc54380aa913dc716b45a10fad816d77592d12`. The owner reported that the video was unsaved and requested that an independent agent handle further playtests. The 61.68-second owner session has 3,703 recorded physics ticks and JSONL SHA-256 `0aabe70d4c7955603423cac42821e01778296e5ffbc01c5740acbcc292d556ba`. It exposed a floor escape and 105 unsupported Occlusion ticks. The recorded camera yaw stayed fixed and all 109 supported obstructed ticks retained at least 0.35 m clearance.

Replacement candidate `13b59c4080f1ae703d3a0f08fa04d079112e7bb0` uses tree `f90d71af38f91e7fc9c7cd6d508a50f9c206cfe7`. Windows executable SHA-256 is `1ECFC1F747DB21A87D66DFAD5D4479683A71C696E25BE1D30896D2701C799BA6`. The runner, scope review and candidate history establish that the product correction adds lab perimeter rails and repositions the lab Occlusion blocker. Headless boundary probes exercise the production motor and camera on the exact replacement candidate.

## Proposed decision

For the identified tree and Windows executable only, allow an independent agent to supply T08 evidence on the replacement build by reviewing 1280×720 Forward+ footage and matching telemetry from the built-in native replay. The owner's earlier input session remains the record of how the defects were found. Require coverage of all six layout labels, a moving edge crossing, the elevated actor, supported obstruction and clear-ray recovery. Compare the visual observations with the exact replay's physics trace and the movement harness exercising the production motor at the four fixture boundaries. Retain video, telemetry, observations, timestamps, paths and hashes. The independent DoD reviewer must verify the success criteria, build identity and complete corrective diff.

This substitutes exact-build replay and independent visual inspection for a second owner-operated session. The attempted agent keyboard path on the replacement build did not produce movement because the desktop automation helper stalled. The fixed-rate movie capture supplies a record of the rendered route and temporal transitions. It does not measure real-time display cadence or human-perceived input feel. Retain the earlier owner log and document the absent owner video and the failed desktop automation attempt. Open framing, obstruction or readability findings still block T08. T07 and the other required cases retain their existing thresholds and proof requirements.

## Delivery and rollback

The owner must accept the exact proposal before standalone publication on main. Verify both main workflows before publishing the feature gate and reports. Keep the normal final independent review, candidate identity and required CI. Any change of product tree or Windows executable restores the current T08 requirements unless separately authorized. Limit this decision to P2-F03.

## Owner decision

- Decision: ACCEPTED
- Accepted by: Repository owner `rua-den`, in the ASH REQUIEM Codex session
- Date: 2026-12-06 ICT
- Commit/reference: The owner accepted exact proposal `0c66c168d69d83e95d6fbc013f2efa5da092bf77` and authorized standalone publication on main, T08 verification, required CI, and P2-F03 integration after the gate and CI pass.
