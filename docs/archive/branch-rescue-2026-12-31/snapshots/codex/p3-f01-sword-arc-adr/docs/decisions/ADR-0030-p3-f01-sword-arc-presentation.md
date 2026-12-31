# ADR-0030 — P3-F01 three visible sword swings

- **Status:** ACCEPTED
- **Decision:** ACCEPTED
- **Date:** 2026-12-07 ICT
- **Authorization kind:** maintenance
- **Authorized feature:** P3-F01
- **Authorized paths:** `game/combat/light_chain/light_chain_animations.tres`; `tests/scenarios/p3_f01_light_chain_lab.tscn`
- **Authorized repository:** 1479629739
- **Authorized source ref:** refs/heads/codex/p3-f01-sword-arc
- **Authorized destination ref:** refs/heads/main
- **Authorization planning base:** `ad6d4b0dd8020be218fe870ea84e4b1300c8c7fa`

## Context

P3-F01 passed via PR #43. On the Windows build the orange debug weapon rotates around its own center at a fixed offset beside the character. The owner requests visible arm and sword arcs for all three hits before P3-F02. This follow-up improves the existing original placeholder presentation. The historical PASS snapshot and reports stay frozen.

## Proposed decision

Use original primitive meshes embedded in the existing lab scene for a readable arm, grip and blade. Keep the grip visually connected to the hand and move the hand and blade tip through space during the three authored clips. Use a deliberate wind-up, a readable swing through the active hit, then follow-through and return to rest. Distinguish the opener, reverse cut and finisher by their silhouettes and paths. Keep the existing player animation driver, clip keys, marker path read by the probe, lengths, normalized action sampling and hitstop presentation. Choose stances that read from the existing camera. Limit implementation to these two tracked files. Use existing built-in meshes and materials as embedded scene subresources. Preserve input, actions, authored windows and ticks, collision shapes and query transforms, damage, movement, selector, camera, all earlier scenes, status and historical proof. P3-F02 remains blocked pending its separate readiness.

## Readiness and proof

Require exact prior-base publication, both main workflows, independent Stage A and an eligible distinct human GitHub reviewer for the existing maintenance attestation route before implementation. Run the existing canonical 13 Godot groups, strict full wrapper, provenance and conventions. Export Windows, verify bootstrap and normal lab launch, and replay the same software W/J route at 30/60/120 with existing tolerance and 480 physics rows per cap. Compare gameplay fields to the original P3-F01 archive; starts 30/57/84, hits 36/63/90, damage 10/12/16, health 62, local holds 37–39, 64–66 and 91–93, then neutral 111. Inspect exact native footage independently for connected hand and grip, moving tip on all three visibly different paths, recognizable contact frames and clean reset/rest. A self-rotating stationary blade fails. Archive exact candidate SHA/tree, commands, measurements, footage, selected frames and exact-head review outside the product commit. Disclose software input and no physical feel claim.

## Publication, expiry and rollback

Publish only the accepted decision as a sole-parent main commit and verify both exact main workflows before authoring. Use the named branch once, one atomic implementation commit and one implementation PR. Follow the distinct-account review and separate authenticated owner attestation in Governance Enforcement section 10, including exact reviewed head, review chronology, required rerun and verified main receipt. Keep the full independent agent review and review hashes. The grant expires on first integration or movement of the authorization base. Use the prior verified Windows export for rollback in playtesting. A source rollback needs its own authorization. This proposal authorizes no edits or release until accepted and verified.

## Owner acceptance

- Accepted by: Repository owner `rua-den` in the ASH REQUIEM Codex chat on 2026-12-07 ICT.
- Reviewed proposal: `60675c3b4e80c9e538ef852b86e808cfe8919b98`, tree `ae8151eccd789335615584ec1d1a26efb39fe707`.
- Evidence: The owner selected "Chap thuan, co reviewer GitHub" (Vietnamese with diacritics in chat) for ADR-0030, two-file scope, and an independent human exact-head GitHub review.
