# P1-F01 Camera Decision Brief

- **Candidate:** `896079c5469d38f2c6a54fb0c984a401324de1ab`
- **Status:** EVIDENCE COMPLETE
- **Date:** 2026-12-02
- **Purpose:** input to P1-F05 synthesis; this document is not itself the binding production ADR

## Recommended direction

P1-F01 evidence supports the following initial production camera direction:

- **projection:** ORTHOGRAPHIC;
- **pitch:** 52° from horizontal as the current evidence-backed starting point;
- **baseline yaw:** fixed 45°;
- **yaw policy:** fixed for initial production; no automatic ±12° target-driven yaw;
- **ortho size:** 14 m starting point;
- **framing:** dynamic focus, 60% player / 40% relevant subject in X/Z with bounded vertical adjustment;
- **collision direction:** focus→camera boom shortening;
- **collision limits:** 0.35 m before first hit, never closer than 5 m to focus.

## Evidence

### Projection

ORTHO and low-FOV PERSPECTIVE have nearly identical normal-case center/safe metrics under fixed/dynamic framing. Perspective supplies stronger natural depth/scale cues, but that advantage does not improve frame coverage in the locked scenarios.

The decisive difference is occlusion recovery:

- ORTHO boom shortening preserves actor scale and readability;
- 30° perspective at matched coverage magnifies actors sharply as boom distance falls, producing strong body-edge pressure even where marker-center metrics remain nominally safe;
- solving that requires extra FOV/dolly compensation not justified by this experiment.

**Projection recommendation: ORTHO.**

### Framing

S03 edge case rejects static focus: the player falls outside the frame. Dynamic focus keeps both actors safe under both projections and remains far below the 0.25 m motion-step guardrail.

**Framing recommendation: DYNAMIC.**

### Yaw

Limited yaw does not improve the decisive coverage metrics relative to fixed/dynamic, while adding up to 0.5° yaw/physics-step and visibly reorienting the arena during S06 crossing.

**Yaw recommendation: FIXED 45°.**

### Collision

OFF leaves the blocker between focus/camera. BOOM_SHORTEN detects the first hit, preserves the 5 m minimum, and holds the ~0.35 m buffer.

**Collision recommendation: BOOM_SHORTEN.**

## Rejected alternatives

### Low-FOV perspective

Rejected for initial production because the extra depth cue does not offset the scale/framing instability exposed by simple collision boom shortening. It may be reconsidered only if a future ADR deliberately adds compensating FOV/dolly behavior and proves combat readability.

### Limited automatic yaw

Rejected because the current scenarios show no coverage benefit and add camera/arena motion.

### Static framing

Rejected because S03 can lose the player entirely.

### Occlusion OFF

Rejected because it knowingly preserves blocker obstruction.

## What remains for P1-F05

P1-F05 must decide whether to bind these values unchanged or tune them while preserving the evidence-backed direction. It must also reconcile this camera direction with P1-F02 targeting intent and the P1-F03/P1-F04 hit/defense feedback spikes.
