# ADR-0027 — P2-F02 exact-build keyboard evidence

- **Status:** ACCEPTED
- **Date:** 2026-12-06 ICT
- **Owner/authority:** Repository owner
- **Feature/phase:** P2-F02 / P2
- **Planning base:** `ecb1152c85ba886f21b5e4f33861fae5df1f0752`
- **Supersedes:** ADR-0026's T12 duration and manual evidence requirements only for the exact build below, upon acceptance

## Context

ADR-0026 requires a native Windows physical-keyboard playtest for P2-F02 with at least five minutes and the full manual procedure. The corrected motor lab was tested in two actual keyboard sessions. The owner observed that the walkable ramp could be climbed and the steep ramp could not, then accepted the observed gameplay and requested merge after being told the recorded sessions totaled 2 minutes 39 seconds and no matching video was found. The preceding build's blocked ramp remains a recorded defect on that earlier build.

The corrected build came from product commit `dca80b1fcc4c47d1c0ea12a0928848996819b9e2` and tree `844589c64bc49113f1a95626d9d727ec2f06777e`. Prepared GitHub delivery object `52679df774b0b7d7ea2950d70df30d6a7833a464` has that exact tree and zero content diff. The tested Windows Development executable SHA-256 is `CF42EB4F4B02FEB97A23FEA2225C1647D335A5D8B2327AA3C3A24AB59D0DD234`.

| Physical run | Duration | Ramp samples | Takeoffs / landings | Raw telemetry SHA-256 |
| --- | ---: | ---: | ---: | --- |
| 60 FPS | 51.998 s | 15 | 3 / 3 | `BCF8B79E1260137C4758B0FAA6D146FDD50B2C7BC1FA06AB71AAE30AEA776476` |
| 30 FPS | 107.000 s | 9 | 2 / 2 | `BB17F0447207FE887EC0A4156A43EC68E2D434F89E6CB3101A7F7D468891E8E9` |

The two files `manual-fixed-60.jsonl` and `manual-fixed-30.jsonl` are retained under `%TEMP%/ash-p2-f02-product-dca80b1` and are available to the local independent reviewer. They establish real movement, corrected ramp ascent, five takeoff/landing pairs and the owner's direct observation. The existing automated cases cover motor rules including velocity, contact, landing and lifecycle. The corrected standalone build also passed repeatability and the 30/60/120 FPS replay comparisons.

## Alternatives and tradeoff

Retain the full T12 procedure and wait for the remaining physical playtest and video. This provides stronger direct observation of keyboard feel and the remaining repetitions.

Accept the two real keyboard runs as the complete physical evidence for this one candidate, paired with existing automated proof for deterministic behavior. This closes the demonstrated ramp regression with the owner's observed result. It leaves less human observation of repeated wall, ramp, focus and reset scenarios and no matching video for later review.

## Proposed decision

For the exact tested tree and build hash identified above, retain T12 as required manual evidence and allow the two hash-verified physical sessions, the owner's direct observation, and passing automated cases T01–T11 and T14 to satisfy T12. Replace the five-minute minimum, matching video, and additional unobserved manual repetitions for this candidate only. Preserve the actual elapsed time and the missing and unverified evidence in the manual report. Never describe automated input as physical input. Require a clean-context reviewer to inspect the real logs, confirm candidate and build identity, and confirm the delivered change satisfies the revised T12 before any PASS or merge.

Keep all thirteen required case IDs, P2-F02 functionality, tuning, thresholds, tests, scope, provenance, independent review and CI. Preserve P7-F04 physical controller proof and every later feature's gates. Any changed product tree or different build invalidates this exception and restores the full ADR-0026 T12 requirement.

## Delivery and rollback

The owner reviews and accepts this exact proposal before publication. Publish the accepted ADR alone on main and verify both main workflows before synchronizing the P2-F02 spec, manual plan, gate, status and reports. The feature candidate and evidence must retain their exact branch and tree identities. Require the normal independently reviewed delivery, PR CI and integrated main CI. The exception authorizes no protected-file edits or future feature implementation. If declined, continue under ADR-0026. Any later revision requires a superseding owner decision and fresh review.

## Owner decision

- Decision: ACCEPTED
- Accepted by: Repository owner `rua-den`, in the ASH REQUIEM Codex session
- Date: 2026-12-06 ICT
- Commit/reference: The owner explicitly accepted exact proposal `586b5f1a9c993d76661e7dd1259fa066f64821eb` and authorized standalone main publication, required CI, and P2-F02 merge only after the revised gate and required CI pass.
