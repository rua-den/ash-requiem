# ADR-0011 — Authorize isolated P1-F01 camera evidence QA

- **Status:** ACCEPTED
- **Date:** 2026-12-02
- **Owner/authority:** repository owner
- **Feature/phase:** P1-F01 / P1
- **Authorized feature:** P1-F01
- **Authorized paths:** `.github/workflows/p1-f01-camera-qa.yml`
- **Authorized ref:** `qa/p1-f01-camera` only
- **Product candidate:** `092f5001ca6fb1ff2df953fece6672663b54e423`
- **Supersedes:** none
- **Superseded by:** none

## Context

P1-F01 candidate `092f5001ca6fb1ff2df953fece6672663b54e423` is frozen and already passes Governance plus permanent Linux/Windows P0 regression CI. Its remaining acceptance burden is evidence: the exact 56-case `camera_probe.gd` matrix must run twice with deterministic comparison, and manual A/B review needs matched captures/metrics from the same candidate.

The current model compute cannot obtain the Godot runtime directly, while the repository's permanent CI intentionally does not execute feature-specific P1 spikes. Modifying product code, project settings, permanent CI, or the frozen candidate merely to collect evidence would violate the P1-F01 scope and invalidate the freeze.

P0-F04/P0-F05/P0-F06 established a branch-only QA precedent: an accepted ADR may authorize one protected workflow path on a dedicated QA ref while keeping that workflow out of product history.

## Decision

Authorize exactly one workflow, `.github/workflows/p1-f01-camera-qa.yml`, only on `qa/p1-f01-camera`.

It must:

1. start from a base that already contains this accepted ADR;
2. checkout and verify exact product candidate `092f5001ca6fb1ff2df953fece6672663b54e423`;
3. use only official GitHub actions and checksum-verified official Godot `4.7.2.stable.official.ed1daf0bf`;
4. run `res://spikes/camera/camera_probe.gd` twice in separate Godot processes;
5. require each run to emit exactly 56 `AR_P1_F01_CAMERA_METRIC` records, `AR_P1_F01_YAW_EXTREMES PASS negative=-12.00 positive=12.00`, and `AR_P1_F01_AUTOMATED_SUMMARY PASS cases=56`;
6. compare normalized metric JSON from run A and run B and fail on any mismatch;
7. publish a machine-readable aggregate summary of projection/framing/on-screen/safe-margin/jitter/occlusion metrics;
8. attempt matched visual captures from the same candidate for the locked scenario/variant matrix without modifying the product checkout; any temporary capture script exists only in the runner workspace;
9. retain logs/captures for 3 days;
10. use `contents: read` only and no secrets/write token;
11. never merge the QA workflow into the product branch or `main`.

The permanent `.github/workflows/p0-f06-ci.yml` and `.github/workflows/governance.yml` are not authorized for modification.

## Evidence interpretation

- A green probe job can close the automated T02-T08 proof only if the exact candidate SHA, exact engine version, markers, record count and cross-run equality all match.
- Visual captures are supporting material for T06/T07/T09. They do not automatically score manual comfort/readability.
- The final manual rubric remains a human review duty. The reviewer may use the QA captures plus the owner's already-recorded visibility/comprehension observations, but may not invent a projection winner unsupported by the evidence.
- Setup/download/render failure is a failed QA proof, not product failure.

## Publication order

1. Land this ADR and the corresponding scope clarification as a docs-only commit; require Governance PASS.
2. Seed `qa/p1-f01-camera` from that accepted base.
3. Add only the authorized QA workflow as a fast-forward commit on that ref.
4. Run the workflow pinned to `092f5001ca6fb1ff2df953fece6672663b54e423`.
5. Record the run/artifact evidence in the existing P1-F01 evidence packet.
6. Product history remains the frozen candidate plus docs/evidence only; QA workflow history stays isolated.

## Rollback

Delete the QA ref or stop publishing it. No product code depends on the workflow. A failed QA attempt leaves P1-F01 in TESTING and does not change the frozen candidate.

## Owner acceptance

- Decision: ACCEPTED
- Accepted by: repository owner
- Date: 2026-12-02 ICT
- Reference: owner instruction in the active P1-F01 session: “quất đi”, after explicitly asking the agent to keep reviewing/coding toward the playable attack milestone.
- QA workflow publisher: `rua-den`
- Scope note: this acceptance authorizes evidence collection only; it does not authorize production camera, targeting, combat, permanent CI, project-setting, or later-phase work.
