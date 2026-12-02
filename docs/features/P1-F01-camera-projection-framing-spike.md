# P1-F01 — Camera projection and framing spike

- **Phase:** P1
- **Status:** BLOCKED
- **Depends on:** P0-F06 PASS and P0 phase PASS
- **Catalog:** P1-F01 — Camera projection and framing spike
- **Implementation type:** disposable spike only
- **Updated:** 2026-12-02 ICT

## Outcome

Produce controlled evidence for a later binding camera ADR. Compare orthographic and low-FOV perspective projection using identical project-owned primitive scenarios rather than committing production camera architecture by intuition.

The later readiness packet must cover:

- fixed/limited yaw comparison;
- static/dynamic framing;
- player ground-position readability;
- launcher-height placeholder readability;
- representative occlusion/wall layouts;
- jitter and frame-bound metrics;
- identical A/B scenario ordering and a manual readability/comfort rubric.

## Allowed future boundary after READY

- disposable `spikes/camera/**` only;
- P1-F01 feature/evidence/status docs;
- project-owned primitive meshes/resources only;
- protected paths only through a separate prior accepted ADR if actually required.

## Forbidden now

- no spike implementation while BLOCKED;
- no `game/camera/` production implementation;
- no targeting, motor, combat action or enemy production work;
- no external art/plugin/assets;
- no final camera ADR before evidence;
- no production dependency on `res://spikes/`.

## Current blocker

P1-F01 does not yet have a complete readiness packet/gate: exact arena geometry, A/B camera parameters, stable test IDs, frame-bound/jitter metrics, manual rubric, capture environment, provenance, rollback and review are not yet locked.

## Next legal action

Complete and cold-review the P1-F01 readiness packet after P0 phase PASS. Implementation remains prohibited until READY.
