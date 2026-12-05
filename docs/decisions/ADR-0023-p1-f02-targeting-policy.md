# ADR-0023 — Targeting intent and correction policy

- **Status:** ACCEPTED
- **Date:** 2026-12-05
- **Owner/authority:** Repository owner
- **Feature/phase:** P1-F02 / P1
- **Tested trial candidate:** `18490208e8866e058bb6bd9dfd0fd031ebe239c9`
- **Tested trial tree:** `0da7a57a54e537abf1c40d2dc6e40f029d173bcb`

## Context

P1-F02 compared manual aim, scored soft assistance and explicit hard lock in six fixed layouts. The native 60 FPS capture matched 72 steady and 36 predeclared intent rows across scripted keyboard and joypad events. In the side-intent case soft chose B with a 15° turn, while lock resolved directly to B at about 20°. In all four cluster repetitions the interrupted five-tick lead retained A and the next uninterrupted six-tick lead selected B. Off-screen B and disabled C cleared the lock. The independent reviewer confirmed the four T09 rubric dimensions. See the [trial decision brief](../evidence/P1-F02/decision-brief.md).

## Proposed decision

1. **Manual.** Preserve camera-relative raw aim as the reference and fallback. Manual selects no target. Assistance does not translate the player.
2. **Soft.** Use soft assistance for normal directed aiming when a target qualifies. Require a live and enabled candidate, visible inside the viewport and in front of the camera, with clear world line of sight, within 8 m horizontal range, within 2 m absolute height, and within an inclusive 50° intent cone. Use `0.75 × (1 - abs(angle)/50°) + 0.25 × (1 - distance/8 m)`. Find the true maximum first, then use the lowest stable ID among scores within 0.000001 of that maximum. Limit yaw correction toward the chosen bearing to 15° per aim decision. If none qualifies, use raw aim.
3. **Persistence.** Keep the eligible incumbent until one eligible challenger leads by at least 0.10 for six consecutive 60 Hz simulation ticks. Interrupting the lead or changing the challenger resets the streak. Invalidate an illegal incumbent immediately and allow same-tick legal soft fallback. Surface the change and its reason.
4. **Hard lock.** Keep an opt-in explicit acquire/cycle/release mode. Acquire the highest scored soft-eligible target. While held, preserve the locked ID against raw aim changes and use its bearing as an explicit direction reference. This can differ from raw aim by up to 180°. Cycle only through globally eligible candidates in stable ID order. Immediately release on off-screen, behind-camera, wall/LOS, range, height, death or disable. Require a fresh acquire after loss. Keep explicit release feedback distinct from invalidation.

## Tradeoff

Manual gives zero assistance and remains the baseline for unassisted control. Soft corrects only within a narrow envelope and adds 100 ms of persistence for an already eligible incumbent. Hard lock offers an explicit full-bearing reference but can override a large raw-aim change, so it stays opt-in. The tested layouts support the initial scoring and limits. A broader cone, stronger correction, positional magnetism, or keeping an off-screen lock would require additional evidence and scope authorization as applicable.

## Implementation, verification and rollback

Record this decision in the disposable spike completion and carry it to P1-F05 synthesis and the production selector's own READY review. It grants no additional path or implementation authority. After standalone accepted publication and successful main CI, rebase the P1-F02 product, freeze the delivery candidate and satisfy T01–T10 including native rendered proof, 30/60/120 measurement within ±10%, independent review and required PR/main CI. Preserve raw aiming and no-spike production dependencies. Supersede this ADR through governance if production evidence calls for a different policy. Use the rollback defined by the feature spec and ADR-0022 for a delivery rollback.

## Owner decision

- Decision: ACCEPTED
- Accepted by: Repository owner, `rua-den`
- Date: 2026-12-06 ICT
- Commit/reference: In the P1-F02 Codex session, the owner explicitly approved ADR-0023 at reviewed proposal `2ec0f300eafcda43e055a6b31cc148d30b1d60ef`, ADR blob `e6174a1e6b9212faf96c3cb66e22b2a421f98a3d`. The owner authorized its standalone main publication, the exact delivery replay and review after CI, and merge after the required gates.
