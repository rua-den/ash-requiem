# P1-F01 Manual A/B / Visual Review Report

- **Feature:** P1-F01 — Camera projection and framing spike
- **Candidate:** `896079c5469d38f2c6a54fb0c984a401324de1ab`
- **Status:** PASS
- **Date:** 2026-12-02
- **Reviewers/evidence:** repository owner diagnostic manual session + OpenAI GPT-5.6 Sol visual A/B review of final authorized 1280×720 captures
- **Final QA:** https://github.com/rua-den/ash-requiem/actions/runs/46925922079
- **Engine:** Godot `4.7.2.stable.official.ed1daf0bf`

## Evidence set

Final authorized capture artifact `15630978349` contains:

- 56 stills covering all locked scenario/variant combinations including S05 boom-shortening;
- 144 S06 motion frames;
- exactly 18 motion samples per base variant at 0.5 s intervals, covering 9 s (>2 complete 4 s loops);
- exact 1280×720 SubViewport output.

All 200 final-authorized PNG hashes match the images reviewed in this report.

The owner also manually ran the spike earlier and exposed two usability failures: near-black geometry and unclear experiment purpose. Both were repaired before the final candidate. No physiological nausea/disorientation claim is inferred from silence; the final comfort score below is visual motion/stability review, not a medical/vestibular assertion.

## Review order

Two deliberate passes were performed:

1. **ORTHO → PERSPECTIVE** across S01–S06 using fixed/dynamic baseline comparison;
2. **PERSPECTIVE → ORTHO** using the same captures in reverse order.

S03 static/dynamic, S04 airborne, S05 OFF/BOOM and the complete two-loop S06 sequences were separately inspected.

## Projection rubric — selected fixed/dynamic family

| Dimension | ORTHO | PERSPECTIVE | Review note |
| --- | ---: | ---: | --- |
| player ground-position readability | 5 | 4 | ORTHO keeps stable scale/ground relationship; perspective remains readable but depth changes size. |
| player↔subject distance/depth readability | 4 | 5 | Perspective provides stronger natural depth/scale cue. |
| airborne-height readability | 4 | 4 | Both keep S04 readable; neither shows a decisive advantage at the locked pitch. |
| arena-edge framing | 5 | 5 | Dynamic framing keeps both anchors readable in S03 for both projections. |
| occlusion recovery | 5 | 2 | ORTHO boom shortening preserves actor scale; low-FOV perspective zooms actor extents hard toward screen edges as boom shortens. |
| motion comfort / visual stability | 5 | 4 | Fixed-yaw motion is stable in both; perspective adds depth-scale motion with no framing benefit in this spike. |
| **Total** | **28/30** | **24/30** | Projection choice favors stable combat readability over extra depth cue. |

## Framing decision

**Dynamic framing wins.**

S03 is the decisive case:

- static framing records player on-screen/safe means of 0 for that scenario;
- dynamic framing returns both actors to the safe frame for both projections;
- S06 fixed/dynamic camera step peaks at only 0.047865 m.

Static framing is therefore a rejected experimental variant. Its S03 off-screen condition is recorded as variant-level failure/rejection evidence, not hidden. The selected dynamic direction has no unresolved stop-condition.

## Yaw decision

**Fixed yaw wins for the initial production direction.**

Limited yaw:

- adds up to ±12° arena reorientation;
- reaches 0.5° per physics step;
- increases S06 maximum camera-origin step to 0.120581 m;
- provides no coverage improvement over fixed/dynamic in the decisive edge/motion scenarios;
- visually rotates the arena across the crossing sequence, adding camera motion without a demonstrated gameplay readability benefit.

Limited yaw remains a rejected alternative that could be revisited only with later target/player-intent evidence.

## Occlusion decision

**Boom shortening wins over OFF, paired with ORTHO.**

Final candidate:

- observes blocker hits in every boom comparison;
- preserves the 5 m minimum distance;
- keeps ~0.35 m in front of the first hit plane;
- ORTHO maintains stable actor scale during boom shortening.

Low-FOV perspective exposes the important tradeoff: even when marker-center metrics remain in bounds, shortening the boom magnifies actor body extents and produces strong edge pressure. Solving that cleanly would require additional FOV/dolly compensation not justified by this spike.

## Selected P1-F01 direction

Recommend P1-F05 synthesize the camera ADR around:

- **Projection:** orthographic;
- **Baseline yaw:** fixed 45°;
- **Pitch:** 52° initial candidate;
- **Framing:** dynamic 60% player / 40% relevant subject in X/Z, bounded vertical adjustment;
- **Ortho size:** 14 m initial candidate;
- **Collision direction:** focus→camera boom shortening, 0.35 m first-hit buffer, 5 m minimum boom;
- **Rejected projection alternative:** 30° low-FOV perspective at 26.1 m matched coverage;
- **Rejected yaw alternative:** ±12° limited yaw at 30°/s;
- **Rejected framing alternative:** static arena-center focus.

These are decision-quality P1 directions, not yet the binding production ADR; P1-F05 owns that acceptance.

## Performance diagnostic

The feature spec makes frame-time capture diagnostic “when available.” No trustworthy manual-machine frame-time telemetry was captured in this session, so no average/p95 FPS claim is invented. Code review found no per-frame scene-node or external-resource creation; automated guardrails and 9 s motion capture complete without timeout/error. Production performance remains subject to later integrated playtests.

## Manual verdict

**PASS for P1-F01 decision sufficiency.**

The selected ORTHO/FIXED/DYNAMIC/BOOM direction has complete automated metrics, matched visual evidence and no unresolved visual stop-condition. Rejected variants are explicitly recorded rather than treated as test-harness failures.
