# Quality R05 · OC06 · two ordinary skeleton caster pilot

**Scoped proportion/readability GO for the two reviewed caster bodies, not a release or whole-stage art approval.** Runtime donor `5c4201b3778b0d95e73c755f7eaf0e159baed89c` on exact R04 `179b93fefa884c62cfad928554fde886a99de72e`. This is deliberately **2 of 7** existing caster IDs: Veyr.A1.01 and Veyr.A2.03. Ordinary C remains the original KayKit skeleton and right-hand staff, not a new humanoid class or role. Large brim/skull is visibly reduced; more of the small torso and staff read beside the two armored ordinary G, but it is still a stylized skeleton among stylistically different assets. No generic C rollout or palette redesign.

## Source and validation

- Local inherited `game/campaign/veyr/art/ash_caster.tscn` and scripted override: call the existing caster's `_build_visuals()`, then set the existing local model `head_scale=.62`. Existing per-model copied Skin helper modifies the one head bind; Body/Eyes use the same local copy. The original mesh, skeleton, all other binds, attachments, right-hand staff, animation clips, looks, shader tint and cast flash stay intact. No new asset or rebuilt donor.
- `encounter_field.gd`: explicit A1/A2 and kind C selection only. Both A1/A2 use a separately keyed local PackedScene, not an alteration to shared stock C. Field prewarm list A/S/H unchanged; the local caster remains lazy. Other 5 authored C, all28 ordinary G, all other roles and unknown future groups keep previous scene mapping. No changes to tuning, AI, timing, attack/bolt logic, collision, camera, level, save, Lab or other region source. Existing 28-watch art donor unchanged.
- Focused native Godot caster smoke **15/15**, watch regression **15/15**, project validator OK. Same-parent-sequence fixture exercises **both original look indices 0 and 1**, equality to corresponding stock mesh/look/tint/eyes/attachments, exact native right-hand and other binds, copied head-only scale .62, original collision/receiver/tuning/animation and separate pool-key reuse. Old watch scope assertion was precisely adapted to only two C IDs; all other non-G assertions and existing watch mesh/pool/28-ID checks preserved. Fixture alone does not establish real combat/visual quality.
- In normal actual play R04 stock prewarmed C pool used the same green look1 instance for all three A-route caster spawns; the local lazy R05 A1/A2 pool naturally chose and reused the existing dark plum/violet look0. A4 uses the untouched stock green1/head1.0 again. **No palette parameters changed; do not attribute color differences to head scale.** Native route does not sample both looks on the pilot; the focused same-order fixture covers both.

## Actual routes and limits

Four native Linux Godot4.8 stable X11 GL Compatibility (Mesa llvmpipe) runs: R04 and R05 at 1280x720 and 1920x1080, actual internal raster 100%. Each starts a fresh isolated test profile with display preferences only, no campaign save supplied. Normal title/Campaign and both original story beats via normal Skip, actual movement/attack/Guard/Dodge inputs through 01a/01b/02a/02b/A1/A2/A3/A4. The observer waits for actual A1 first cover projectile and lets A2 cast, not a fixture or manipulated timer, damage, enemy pose or route state. **This bounded pilot stops after the real A4 clear** (not Seal I or full Part I; separate canonical regression). Same adaptive input policy exposes small actual lazy-pool/approach schedule differences, not a deterministic identical recorded input stream. Both resolutions match their respective runtime route metrics exactly despite 1080's physical wheel min/max checks.

| Native 720+1080 within each source | R04 before | R05 pilot |
|---|---:|---:|
| Groups cleared (through A4) | 8 | 8 |
| Sim ticks | 4334 | 4302 |
| Accepted player hits | 59 | 60 |
| Final HP / damage taken | 112 / 74 | 112 / 74 |
| Accepted damage to three C | 138 | 138 |
| Travel (m) | 179.7173 | 181.0176 |
| Deaths / observed actor-role conflicts | 0 / 0 | 0 / 0 |
| Pilot C local head / stock A4 head | 1.0 / 1.0 | .62 / 1.0 |
| Fired bolts / authoritative outcomes | 4 / cover,dodge,hit,cover | 4 / cover,dodge,hit,cover |

Actual A1 initial position differs about .020m (prewarmed stock vs lazy local spawn), timing moves a tick; later A2 movement/strike schedule differs. Do not assert bit-exact state/inputs or unchanged total hit count. The original authored C stats, receiver, hitbox, tuning, attack window and projectile source paths are unchanged. Actual observed C initial HP30. Pilot A1/A2 reuse one same local body (distinct actor IDs/attempts stable207/210), then A4 uses separate stock scene/instance. R04 same stock instance across all three. Separate pool source contract matches the runtime.

## Actual spell and staff evidence

All four casts in all four real runs sampled **54 ticks windup**, warning cue begins +42 (12 ticks before release), first observed bolt age0, reconstructed origin error0m. Existing bolt authority is caster body forward offset .6m with ground+1.1m height, **not the visual staff tip**. Actual ground -2, bolt y=-.9, speed8.5m/s, radius.55, damage14. Native right-hand attachment and `Spellcast_Shoot` sampled on release (.408404s clip); actual measured farthest rigid-hand vertex 1.56730–1.56733m and nearest .07343m, same order/geometry before/after. This sampling is a rigid-hand vertex witness, not proof of every deformed staff vertex or continuous animation alignment.

| Actual event | R04 | R05 |
|---|---:|---:|
| A1 windup / release / actual A1Cover collision disposal | 2074 / 2128 / 2144 | 2075 / 2129 / 2145 |
| A2 first windup / release / authoritative dodge result at spent-bolt expiry | 2718 / 2772 / 2928 | 2721 / 2775 / 2931 |
| A2 second windup / release / actual damage hit | 3030 / 3084 / 3117 | 3033 / 3087 / 3117 |
| Untouched A4 windup / release / A4Cover | 4079 / 4133 / 4133 | 4065 / 4119 / 4120 |

Actual first A2 windup: early lateral player movement .52833m; measured aim tracks 3.429° before / 3.382° after. Actual aim samples unchanged beyond .5s, **but the player also stops moving before then**; this native trace does not independently test late moving-target lock. Original shared lock tuning .55 fraction (.495s), cue .2s, active .1s and windup .9s retained and checked in focused tests. Actual physical F Dodge yields authoritative `dodge`; subsequent bolt yields `hit`. A1/A4 actual cover results refer to native collided cover and projectile disposal, not inferred merely from pillar image.

## Full native frames

All files contain the complete actual gameplay framebuffer, compressed to WebP, no synthetic/retouched visual. Max lens configured24, actual sampled23.991 due smoothing; min exactly5 via real wheel. At deliberate extreme min both A1 images crop the caster's upper head at top of Kane-centered view: honest limit, **not** a whole-character close-up or new head-shape visibility proof. Default and max frames have the full opponent/roles. At max the two G and C remain legible by separated sword versus staff/hat silhouettes. No camera change. VSync and compatibility AA capability warnings retained; test-only config refusal at zoom means live lens/raster verified, not saved user zoom persistence. Zero gameplay script errors. Initial ignored observer parser failure and correction retained; not a product failure.

| Pose / resolution | Before R04 | After R05 |
|---|---|---|
| A1 actual cast release, normal 720p | [t2128](01-r04-720-A1-release.webp) | [t2129](02-r05-720-A1-release.webp) |
| A2 actual two G + C, normal 720p | [t2524](03-r04-720-A2-mixed.webp) | [t2526](04-r05-720-A2-mixed.webp) |
| A1 actual min5 1080p (cropped both) | [t2197](05-r04-1080-A1-min.webp) | [t2198](06-r05-1080-A1-min.webp) |
| A2 actual near max24 1080p mixed | [t2562](07-r04-1080-A2-max.webp) | [t2564](08-r05-1080-A2-max.webp) |

Additional candidate normal native 1080p: [A1 bolt near cover](09-r05-1080-A1-cover.webp), [A2 physical first cast](10-r05-1080-A2-release.webp), [A2 actual hit result](11-r05-1080-A2-hit.webp), [untouched A4 stock green/head1](12-r05-1080-A4-stock.webp). Raw native screenshot hashes (104 frames), exact source, actor, staff, cast, lens/resolution and bolt results in [measurements.json](measurements.json); full native text logs, key inputs, observer/runner source and focused smoke outputs in [native-caster-data.zip](native-caster-data.zip); no save files.

## Quality conclusion

The smaller brim/skull is a meaningful local proportion improvement, preserving the staff and recognizable skeleton caster role. The actual idle violet is an existing more muted dark plum; bright cast flash is original, not a new dye or per-instance material change. No change to all remaining C/A art. Morthis remains the quality benchmark, not achieved globally. Whole-game OC06 and especially previously rejected Gharoth/VI **HOLD**; specifically denied VI loam untouched. Linux scoped technical and visual review only; no human owner acceptance, Windows, controllers, continuous hardware FPS, or audio listening result. No broad release, merge, or expansion claimed.
