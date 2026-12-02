# P1-F01 — Camera projection and framing spike

- **Phase:** P1
- **Status:** BLOCKED
- **Depends on:** P0-F06 PASS and P0 phase PASS
- **Catalog outcome:** disposable arena comparing orthographic and low-FOV perspective camera behavior
- **Implementation type:** disposable risk spike only; no production camera implementation
- **Updated:** 2026-12-02 ICT

## Intended outcome

Produce evidence that allows a later camera ADR to choose projection, pitch, yaw policy, distance/FOV, framing and collision direction without guessing.

The spike must compare identical scenarios under:

- orthographic versus low-FOV perspective;
- fixed versus evidence-bounded limited yaw;
- static versus dynamic framing;
- ground player plus launcher-height placeholder;
- representative occlusion cases.

## Allowed future implementation boundary

Only after this feature receives its own READY packet:

- `spikes/p1_f01/**` for disposable project-owned spike scenes/scripts/resources;
- feature-local P1-F01 evidence/spec/status;
- only separately authorized protected paths when a future accepted ADR explicitly requires them.

## Forbidden at current state

- no spike implementation while BLOCKED;
- no production camera under `game/`;
- no targeting implementation;
- no player motor/combat action framework;
- no external art/plugin/assets;
- no final camera ADR before evidence exists;
- no reuse of spike code as a production dependency.

## Mandatory catalog proof to preserve in readiness

- identical recorded scenarios under both projections;
- readability rubric;
- camera jitter test;
- target/player frame-bound metrics;
- evidence sufficient for a binding camera ADR.

## Current blocker

The P1-F01 full readiness packet, stable test IDs, exact scenario geometry, metrics/tolerances, capture environment, spike path budget, provenance statement, rollback and review have not yet been completed/reviewed.

## Next legal action

Complete and cold-review the P1-F01 readiness packet after P0 phase PASS. Do not implement the spike before READY.
