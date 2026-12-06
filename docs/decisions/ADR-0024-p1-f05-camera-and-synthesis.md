# ADR-0024 — Production camera and P1 synthesis authority

- **Status:** ACCEPTED
- **Date:** 2026-12-06
- **Owner/authority:** Repository owner
- **Feature/phase:** P1-F05 / P1
- **Authorization kind:** feature
- **Authorized feature:** P1-F05
- **Authorized paths:** `docs/PROJECT_STATUS.json`

## Context

All four P1 spikes are PASS on `a662978e5e374e7776b89d1d289a95360c5715a6`, with green required main CI. ADR-0023 binds targeting, ADR-0018 binds action timing, swept hits and local hitstop, and ADR-0021 binds Issen activation and initial timing. The camera brief is evidence from `896079c5469d38f2c6a54fb0c984a401324de1ab` and still needs an owner decision. See the [camera brief](../evidence/P1-F01/camera-decision-brief.md), [test report](../evidence/P1-F01/test-report.md) and [playtest](../evidence/P1-F01/playtest-report.md).

## Proposed camera decision

1. **Projection and basis.** Start with orthographic projection, 14 m vertical size, fixed yaw 45° about world Y, downward pitch 52° from horizontal and nominal focus-to-camera boom 26.1 m. Use the planar camera basis for camera-relative input and ground motion. Leave automatic target-driven yaw out of initial production.
2. **Framing.** Start with dynamic framing at 60% player / 40% relevant subject in X/Z. The reference scene uses focus height `clamp(1.2 m + 0.35 × subject height above arena floor, 1.2 m, 2.6 m)` above the floor. With no framing subject, use the player anchor and reference focus height. P2-F03 supplies bounded smoothing and validates actor readability, camera comfort and the historical 0.25 m per physics-step guardrail in ordinary motion on the reference layouts. The lab arena anchors and smoothing constants remain validation inputs.
3. **Collision.** Use world-only focus-to-camera boom shortening. In the supported envelope, keep the origin at least 0.35 m before the first hit and at least 5 m from focus, with the nominal boom when the path is clear. A first hit nearer than 5.35 m leaves no pose satisfying both constraints on that ray. The spike did not resolve that case. P2-F03 must document and validate its behavior or exclude such a layout under its own readiness before its gate. The setup may not count collision penetration or a broken clearance as a successful camera result.
4. **Ownership and seams.** The camera owns framing, orientation and world obstruction response. A viewport/frustum observation is available to target eligibility under ADR-0023. The selector owns eligibility, intent, correction and lock state. The camera may receive an optional relevant subject as framing input. P2-F03 can test with fixtures or player-only data before P2-F04 exists. Framing does not confer target eligibility, move actors or affect action clocks. P2-F03/F04 validate the actual view and world LOS seam together when legal.

## Alternatives and tradeoffs

Matched 30° perspective at the same nominal boom magnified actors sharply during shortening, increasing body-edge pressure. Orthographic retained readable scale. Static framing lost the player at an arena edge. Limited automatic yaw introduced reorientation without demonstrated coverage gains. Leaving occlusion handling off preserved blocker obstruction. The accepted defaults are starting values under the chosen policy and require production reproduction of the reference layouts.

## Scoped prior-base authority and handoff

Publish the accepted record by itself on main and verify both required workflows before P1-F05 READY. Authorize only P1-F05 readiness and closure metadata in project status, the associated P1 phase gate, and a single P2/P2-F01 BLOCKED planning handoff in the gate-backed completion package. The bounded handoff includes the matching P2-F01 feature stub and separate readiness. The authorized product is the docs-only synthesis, production boundary, provenance/isolation audit and evidence. Prior accepted ADRs remain immutable and retain their authority. P2 entry depends on P1 PASS and the subsequent feature's own READY, with implementation authority evaluated separately.

On the published base, obtain final Stage A READY, then run the documented synthesis checks and clean-context cross-review. Bind test and phase evidence to actual witnesses. After accepted CI, hand off to P2-F01 planning. A material change to the accepted camera model or the boundary needs a superseding ADR. Retain prior evidence and request separately authorized status and scope correction for rollback.

## Owner decision

- Decision: ACCEPTED
- Accepted by: Repository owner, `rua-den`
- Date: 2026-12-06 ICT
- Commit/reference: The repository owner explicitly approved ADR-0024 at proposal `c17cea7ae06eee1aa6e7a5b02221dfbeadcaf9ca`, blob `a563287f2be971728e4af2a5d28aff0fa9ebe256`, and authorized standalone publication, readiness review, the scoped synthesis and conditional merge after required gates.
