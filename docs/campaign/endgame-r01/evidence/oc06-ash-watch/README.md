# OC-06 — Ash Field first-watch presentation pilot (I / 01a, 01b)

**GO for this scoped two-actor silhouette improvement; whole Part I visual quality remains HOLD.** The owner delegated this bounded pilot to OC and Advisor. It does not supersede the denied Chapter VI soil change or the owner's VI quality rejection. No claim of final user visual acceptance.

## Immutable sources and scope

- Baseline: `3b3f2505d21e8e4e2f0f70e5dfedbb50dee477d0`.
- First candidate: `16ea37a2eb94cd15f1fe6c603c8e4b61f74106e4` (extra watch prewarm). Retained all four native runs; rejected the new prewarm ordering policy because it moved actual attack/hit timing without need.
- Final local source: `d2752e76aeba732a155475aaae73bc80e03b78d2` (same art, original Veyr encounter-field prewarm list and predicate restored). The shared arena already prewarms its stock G scene; the new scene builds lazily in its own pool. This is **not** a claim that stock G was globally lazy, and residual route differences are measured below.
- Only `Veyr.01a.01`, `Veyr.01b.01` (both kind G) select the new chapter-specific inherited scene. Other G, S, C, H, A and boss scene mappings remain untouched. No changes to shared Grunt AI, tuning, action times, player, camera, terrain, environmental lighting, gameplay geometry, hit authority, stats, saves, Lab resources, scene layouts or other regions.
- Source body is the repo's existing licensed `game/enemy/models/baked/guard.scn` (65 bones; baked outfit/armor and native UAL motion, authoring recipe `tests/tools/authoring/enemy_model_bake.gd`). No new external asset. Local cool ash-iron/bronze helm/shoulder finish, muted peasant cloth, single native sword, and existing body-material hit flash/rim; no new light in the world. The source guard includes a buckler; precisely its indexed triangles are omitted in the watch's cached local mesh. No false S shield or duplicate mount.

## Technical contract

Native focused `veyr_ash_watch_smoke.gd` **11/11**, `scripts/validate_project.py` OK. 852/852 original Round_Shield indices omitted, zero mixed triangles; all retained vertices, skin/bones/weights, UVs, indices and 696 rigid sword faces' colors identical. Maximum Godot normal-repack vector deviation 0.0001294701 (strict bound .001). 108 retained nonbuckler indexed corners within .2m of the left palm's native bind position are assigned to the source outfit's `lowerarm_l`. These are not an assertion of separately modeled fingers; the actual closed low-poly sleeve/glove silhouette was independently inspected by Advisor. The earlier observer's all-three rigid hand/finger requirement was false for this donor and its normal-byte comparison ignored engine quantization; those failed observer logs and the diagnostic are retained, not retroactively reported green. Same original HP receiver/team, hurtbox shape/position/layers, tuning and state; one melee-native rig with original body lifecycle and distinct PackedScene pool. The integrated independent full campaign and Lab gate is OC/QA's separate work.

## Actual normal F5 gameplay evidence

Linux Godot 4.8 stable, X11 Compatibility engine on Mesa llvmpipe, clean isolated marked test HOME for each run. Normal project main scene → Campaign → both existing intro beats, skipped via actual visible Skip buttons → actual Ash Field, seed 1. Same ordinary route observer/physical keys, 600 actual physics ticks per run. No teleport, injected hits, save fixtures, direct combat/route mutation, debug overlay, model posing or animation seeking. Mouse wheel events physically drive 5 m and 24 m camera sizes. Min variant deliberately waits, faces enemy and holds L for one real incoming Guard before resuming play; each before/after uses that same policy. It is a separate trajectory from the normal run.

| Native 600-tick pair | Baseline | Final | Outcome |
|---|---|---|---|
| 720p, default size 16.5 | 29.144176 m travel | 29.186029 m | both 2 clears, 9 actual accepted hits, HP120 |
| 1080p, default size 16.5 | 29.144176 m | 29.186029 m | same as normal 720p |
| 720p, min size 5, real Guard | 26.434702 m | 26.459703 m | both 2 clears, 9 accepted hits, HP120, Guard receipt |
| 720p, max size 24 | 29.144176 m | 29.186029 m | both 2 clears, 9 actual accepted hits, HP120 |

Both actor IDs were genuinely seen and cleared in every pair. Normal 720 and 1080 observed all 600 player-health and accepted-hit-count values identical, first watch windups t120/t199 and second windup t465 unchanged. One group-boundary tick differs (01b enters t448 vs447); max paired Kane position difference .20468 m, max corresponding live enemy position difference .10406 m. Min pair first actual Guard t162 vs161; actual windup→active interval **42 ticks** both, active→recovery **7 ticks** both, no player HP discrepancy, 18 boundary frames differ in receipt count, 5 frames differ in active group, max Kane delta .07936 m, matched enemy delta .20004 m. Button count totals coincide, but exact keyboard edge timestamps do not. These are bounded adaptive input observations, not bitwise determinism/identical movement or all mechanics. The rejected prewarm candidate had same final receipts but advanced normal first windup from 120→119 and shifted nine hit-counter boundary frames; no claim of strict parity for it.

The actual min-camera selected skinned farthest main-hand blade vertex samples show a retained, rigid native sword: at windup, accepted Guard, recovery, final world hand-to-tip sampled spans 1.140→1.158→1.188 m, and at Guard its tip is 1.318 m from Kane's motor center (baseline 1.250 m and .897 m respectively). A swept long sword uses different clip geometry; the authoritative hit remains the original G range/cone/state. Blue actual Guard feedback and single weapon shown; no claim of per-pixel blade-contact identity or continuous frame alignment. At impact the existing white flash intentionally flattens the color cue; the silhouette and real recovery provide its shape.

## Native full-screen before/after images

All links below are full-size PNG captures converted to compressed WebP without cropping, compositing or overlays. See raw PNG hashes, exact source/paths, all individual ticks, engine logs and key-edge logs in [measurements](measurements.json) and [native data capsule](native-watch-data.zip) (no save profiles). Frame selection is from actual gameplay. These are sparse rendered samples at a fixed simulation rate, **not** a continuous animation video, FPS, performance or device benchmark.

| View | Before | After |
|---|---|---|
| First watch approach, t90, 720p | [stock skull](01-before-720-approach-t90.webp) | [ash watch](02-after-720-approach-t90.webp) |
| First watch actual two hit receipts, t150, 720p | [stock](03-before-720-fight-t150.webp) | [ash watch](04-after-720-fight-t150.webp) |
| Same t150, 1080p | [stock](05-before-1080-fight-t150.webp) | [ash watch](06-after-1080-fight-t150.webp) |
| Physical minimum zoom windup | [t120](07-before-min-windup.webp) | [t119](08-after-min-windup.webp) |
| Physical minimum zoom real accepted Guard | [t162](09-before-min-real-guard.webp) | [t161](10-after-min-real-guard.webp) |
| Physical minimum recovery | — | [t168, no shield + closed glove shape](11-after-min-recovery.webp) |
| Physical max zoom, 720p, t150 | [stock](12-before-max-zoom.webp) | [ash watch](13-after-max-zoom.webp) |
| Second actual watch 01b, t450 | — | [new watch](14-after-720-second-watch-t450.webp) |

## Art verdict and remaining debt

The stock scene's huge pale skull dominates the original first duel and clashes with Kane's relatively realistic silhouette. The native watch's leg/torso/helmet separation, restrained steel and bronze, visible single blade and matching human proportions materially improve this scene at normal and close camera. At max zoom the small steel body still reads by silhouette; it is not high-detail close-up art. The original oversized cue/ARMOR text remains at min zoom; no attempt to alter authorized HUD or telegraph timing. Advisor/OC inspected the actual normal and close captures and judged this scoped improvement worthwhile. The existing [Morthis quality anchor](../oc-critical-playtest/morthis-light-contrast.jpg) still has more cohesive masonry depth, shadow hierarchy and scenery; the current Ash Field retains a flatter broad road, sparse props and rails, since these were not part of this lease. Later Veyr G still use the old shared silhouette, so the 02a/02b transition merits a separately agreed consistency decision, not a claim of all-grunt replacement. Do not expand without OC+Advisor approval. VI broader art HOLD and specifically denied loam edit untouched. Windows/controller/target GPU/human aesthetic acceptance **NOT_RUN/HOLD**. No new generated art.
