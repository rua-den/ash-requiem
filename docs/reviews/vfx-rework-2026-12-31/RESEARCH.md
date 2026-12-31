# ASH REQUIEM VFX research (for implementers). Frames = 60 fps. [n] = source list at end. (INF) = my inference.

## A0. Why v1 reads cheap (seen in previews/v1; diagnosis is INF)
- Near-pure white + pure black hard-edged fills, red rim of equal weight on every part: no value ramp, no soft layer. LoL avoids 0%/100% values and keeps mids for the body, peak only for the impact flash [1][2].
- Every attack draws the same closed jagged ring + star burst + slash at once, equal opacity: no primary/secondary ranking [2].
- Slash marks are longer than the characters are tall and cover the target. Size must follow gameplay weight [2].
- Shapes hold then thin out; no dissipation material (ash/smoke) takes over. Solid-white enemy erases the model.

## A1. Rules (apply to every effect)
1. One PRIMARY per effect (the cut line / arc / spark): sharpest edge, widest value range, highest opacity. SECONDARY (sparks, ash): small, dimmer. TERTIARY (smoke, ground mark): soft, low opacity, slow [2].
2. Peak value+saturation inside the first quarter of lifetime, then erode. No linear curves [2]. Anticipation+impact <= 1/3 of the life, dissipation the rest [3].
3. Flash is 1-3 f (particlefx: 0.03-0.10 s) [3]; slash shape at full reads 1-2 f, holds 2-4 f, then breaks up [4].
4. Hot core is SMALL: core <= 15% of the effect's area (INF). Ramp by value: ivory core (not 1,1,1) -> old gold -> ember orange -> blood red -> ash grey/ink. e.g. #FFF1D6 -> #E0A84A -> #C4501E -> #6E1414 -> #2A2422 (INF, palette from brief; no pure white/black per [1][2]).
5. Background floor is mid red-brown (screenshots): a dark soft underlay (ink/smoke, alpha 0.3-0.5) behind the bright primary gives contrast without raising brightness (INF; "bright leading edge against dark low-frequency values" is [2]).
6. Never fade a slash by alpha only: erode with noise (smoothstep threshold 0->1 over life), stretch UV along the cut, thin from the tail [5]. Hot edge = narrow band just above the threshold (INF).
7. Sparks: burst fast, decelerate hard (damping), die quickly; lingering sparks read as confetti [6]. Stretch along velocity, shrink to 0; 60% short 6-10 f, 30% 12-18 f, 10% drifting embers 30-60 f (INF).
8. Order of arrival: flash (f0) -> shape (f0-2) -> sparks/debris (f1-4) -> smoke/ash (f4+) -> ground mark fades in under smoke and outlasts all [3][7]. Never everything on f0 (INF).
9. Rings: only slam/parry/boss. Ground-aligned, soft inner gradient, broken by noise into arcs, expands ease-out and is gone by ~15-20 f. No uniform outline (INF).
10. Overexposure: emission > 1.0 only on the core for 1-3 f; everything else <= 1.0 so glow threshold ignores it. Additive stacks clip, so body = alpha/premultiplied, add only for core+sparks (INF; see B).
11. Effects must not cover enemy silhouettes or linger; long dissipation causes clutter and overdraw [2].
12. Motion without visible repeats: multiply two panning noise alphas x2 (Diablo III, J. Love) [12]; premultiplied "blend-add" lets a mask choose which texels glow [12].
13. Blood (Ghost of Tsushima): from target AND off the blade, as ribbons + billboards shaded from the erosion edge, and it lands on geometry [13]. Here: 1 ribbon off the katana + 1 directional splat on the floor along the cut (INF).

## A2. Enemy hit flash instead of solid white (INF unless cited)
- Fresnel/rim flash: warm ivory rim + 25-35% albedo lift toward gold, centre keeps texture. Peak f0, hold 2 f, exponential decay to 0 by f8-10. "Full then exponential decay" and tint by hit type: [8].
- Damage colour variants: ember rim = hit, gold = parry/stagger, deep red = kill [8]. Per-instance uniform so only the struck enemy flashes [8].
- Add squash/shake of the victim mesh 4-8 px during hitstop (INF).

## A3. Scale at this camera (INF, measured from screenshots: hero ~90 px tall at 720p; call that H)
light hit: core 0.4H, sparks reach 0.8H | heavy: core 0.7H, reach 1.3H | slam ring radius 1.6-2.2H | parry spark 0.6H, ring <= 1.2H | Issen line 3-4H long, 0.06-0.1H core width + 0.25H soft halo | death 1.2H | boss sweep = hitbox size exactly, rim brightest at the outer (dangerous) edge [2].

## A4. Timing tables (all INF, composed from [3][4][9][10]; f0 = contact. Hitstop is gameplay data: do NOT change sim timing from VFX work)
Columns: layer start-end (frames)
| Effect | flash | primary shape | sparks/debris | smoke/ash | ground | total |
|---|---|---|---|---|---|---|
| Light hit | 0-2 | arc 0-8 (full 0-3, erode 3-8) | 1-14 (6-10 sparks) | 3-22 small puff | none | ~24 (0.4 s) |
| Heavy hit | 0-3 | arc 0-14 (full 0-4) | 1-22 (14-20 + 4 chips) | 4-40 | small splat 2->90 | ~40 |
| Launcher | 0-2 | vertical crescent 0-12, rises | 1-24 go UP | dust column 2-36 | dust skirt 0-18 | ~36 |
| Ground slam | 0-3 | ring 0-18, ease-out, broken | chips 1-30 ballistic | dust 3-60, rolls outward | crack+scorch 1-240, glow cools 1->40 | ~60 + decal |
| Perfect parry | 0-3 (brightest in game) | 4-6 ray star 0-6 anisotropic, 1 thin ring 1-14 | gold 1-24, fall with gravity | thin 6-30 | none | ~30 |
| Issen kill | 2-4 f dim screen first (vignette -20%) | 0: hair line draws in 1-2 f; 2-10 holds THIN; 10-12 bursts wide; 12-24 erodes from ends | 12-36 along line normal | ink/ash 14-60 | ink slash splat 12->180 | ~60 |
| Enemy death | 0-2 rim only | body dissolve 6-42, ember edge | embers 8-60 rise | ash 8-54 | ash pile/stain fades 30->300 | ~60 |
| Boss sweep | telegraph -30..0 ground sector fills | arc 0-16, trail tail erodes first | along arc 2-30, staggered by angle | dust 4-50 | scrape mark 3->180 | ~50 |

- Issen idea (INF): the delay between line and burst IS the premium feel: line, silence, then break. Ghost/anime-style iai; no source measured.
- Parry vs block: perfect = larger, brighter, gold, distinct from a duller small block spark (player reports on Sekiro) [11].

## A5. Reference hitstop (context only)
Light ~0.02-0.04 s (1-2 f) [9]; SmashBros 15% hit = 8-15 f by title [10]; guide: hold 0.05-0.15 s [3]. No verified DMC5/Sekiro/Hades frame numbers found.

## Sources (A)
[1] LoL VFX Style Guide (PDF link now redirects, read only via search excerpt + [2]): https://nexus.leagueoflegends.com/en-us/2017/10/dev-leagues-vfx-style-guide/
[2] https://www.vfxapprentice.com/blog/10-league-of-legends-vfx-design-tips
[3] https://particlefx.studio/guides/2d-vfx-timing (practitioner guide)
[4] https://forums.unrealengine.com/t/mythforge-games-anime-sword-slashes-vfx/2880205.md (asset page, via search excerpt)
[5] https://realtimevfx.com/t/sword-slash-help/9407 , https://zoinn.artstation.com/projects/qJ5xVP (search excerpts)
[6] https://realtimevfx.com/t/erik-forsstrom-sketch-14-wip/5167 (search excerpt)
[7] https://80.lv/articles/004adk-crocowarrior-vfx-breakdown (search excerpt)
[8] https://gamedev.net/shaderlab/36-hit-flash-and-damage-tint/ (search excerpt)
[9] https://marty64.net/kb/pages/code-bank/hitstop.html (unmeasured teaching page)
[10] https://ssbwiki.com/Hitlag
[11] https://sekiroshadowsdietwice.wiki.fextralife.com/Deflection (search excerpt, player-level)
[12] https://jangafx.com/insights/diablo-3-vfx-experiments (on J. Love, GDC "The VFX of Diablo")
[13] https://realtimevfx.com/t/vfx-of-ghost-of-tsushima-a-recent-blog/15815 , https://blog.playstation.com/2021/01/12/how-stunning-visual-effects-bring-ghost-of-tsushima-to-life/ (search excerpts)

## B. Godot 4 technique and cost (checked against godot master docs/source; project: Forward+, orthographic camera, MSAA 2x)
Project facts: arena = ACES, glow threshold 1.25, intensity 0.55, softlight; Garden and Morthis use LINEAR tonemap (garden_art.gd, morthis_art.gd), so RGB > 1 clips to white there, and glow can be off by quality preset (arena_environment.gd). Effects must read with no glow and no HDR headroom (INF). fx_stroke uses edge 1.0,0.95,0.82 x boost 1.35, i.e. >1: that is the white-sticker look (INF).

- One draw, add + alpha: `render_mode unshaded, blend_premul_alpha;` transparent = add, opaque = mix [G1]. BaseMaterial3D: BLEND_MODE_PREMULT_ALPHA [G2]. Unshaded: output ALBEDO = body_rgb*a + glow_rgb, ALPHA = a.
- Flipbooks: BaseMaterial3D `particles_anim_h/v_frames` + BILLBOARD_PARTICLES does floor() only, NO frame blending [G3]. For blending use a custom shader: INSTANCE_CUSTOM.z = anim phase, .y = life phase (GPU and CPUParticles3D both fill them) [G4]. Sample frames floor(f) and +1, mix(fract(f)). Motion-vector version offsets UVs by the MV texture before mixing; MVs only cover the silhouette, half-res MVs are fine [G5]. At 0.3-1 s and <150 px on screen, plain blending is enough (INF).
- Gradient map: grayscale texture -> `uniform sampler2D ramp : source_color, repeat_disable;` sample at vec2(value,0.5) with a GradientTexture1D. Store in texture: R = shape value, G = erosion noise, A = mask (INF).
- Erosion core (INF):
  float n = texture(noise, uv*scale + TIME*scroll).r;
  float th = INSTANCE_CUSTOM.y;                  // or uniform progress
  float m = smoothstep(th, th + soft, shape*n*1.6);
  float rim = m - smoothstep(th + edge_w, th + edge_w + soft, shape*n*1.6);  // hot eroding edge
  UV panning: scroll noise along the cut; distort UVs by (noise2 - 0.5)*0.05-0.1 before sampling the shape.
- Soft particles: `proximity_fade_enabled` or in a shader read hint_depth_texture, rebuild view pos with INV_PROJECTION_MATRIX (works for orthographic, INF from the code [G3]). Forward+ snippet: vec4(SCREEN_UV*2.0-1.0, depth, 1.0) [G6]. Use on smoke/dust quads crossing the floor; not needed for sparks.
- Screen refraction: hint_screen_texture copies the screen once; transparent objects are NOT in it [G6], so a distortion quad can paint over smoke/trails behind it. Use only for parry/slam, small, 6-10 f, strength <= 0.01 UV (INF). Skip if unsure.
- Glow: keep body <= 1.0; only core/sparks 1.4-2.0 for 1-3 f so they pass threshold 1.25 (INF). `depth_test_disabled` (used by stroke/crown) draws over characters; use it only for the thin core (INF).
- Decals (scorch/cracks): Forward+ clustered, limit 512 clustered elements (lights+decals+probes) in view; cost = screen coverage and count; NO custom shaders; fade via modulate / albedo_mix / emission_energy; keep projection box thin [G7]. Mobile/Compatibility: 8 per mesh. For animated eroding cracks keep the existing ground quad (fx_crack); Decal only for long-lived scorch, pool 8-12, recycle oldest (INF). Set cull_mask so decals skip characters.
- Stutter: 4.4+ precompiles via ubershaders when meshes/nodes load; material_override is not covered at mesh load, so instance each effect once during load; new features (MSAA etc.) toggled mid-game still stutter [G8]. ADD every new shader/material/mesh combination to game/vfx/vfx_warmup.gd. Check Performance "pipeline compilations: draw/surface" monitors.
- Overdraw: transparency cost is fill rate where layers overlap; keep transparent area small [G9]. Trim quads to the shape; <= 3-4 overlapping large layers per hit; cap live smoke puffs ~24 (INF).
- Pooling: AshFxPool already caps and reuses nodes, keep it. CPUParticles3D is right for 6-40 sparks; setting `amount` reallocates/restarts, so one node per fixed preset (INF).
- MultiMesh: one draw for many shards/decal quads, all-or-nothing culling, use custom data + visible_instance_count [G10]. Good for ash flakes/debris chips >100; not needed below (INF).
- Additive sorting is order-independent, alpha is not: draw dark underlay with render_priority -1, body 0, core +1 (INF).

[G1] https://docs.godotengine.org/en/latest/tutorials/shaders/shader_reference/spatial_shader.html
[G2] https://docs.godotengine.org/en/latest/classes/class_basematerial3d.html
[G3] https://github.com/godotengine/godot/blob/master/scene/resources/material.cpp
[G4] https://github.com/godotengine/godot/blob/master/scene/3d/cpu_particles_3d.cpp
[G5] https://forums.unrealengine.com/t/community-tutorial-level-up-your-flipbooks-with-motion-vectors-and-subuv-blending-unreal-5-tutorial/2694470 ; https://polycount.com/discussion/228130/tflow-motion-vector-generator
[G6] https://docs.godotengine.org/en/latest/tutorials/shaders/screen-reading_shaders.html
[G7] https://docs.godotengine.org/en/latest/tutorials/3d/using_decals.html
[G8] https://docs.godotengine.org/en/latest/tutorials/performance/pipeline_compilations.html
[G9] https://docs.godotengine.org/en/latest/tutorials/performance/gpu_optimization.html
[G10] https://docs.godotengine.org/en/latest/tutorials/performance/using_multimesh.html

## C. Free assets downloaded (paths under .agent-work/vfx-src/, each has SOURCE.txt with URL + SHA-256). All CC0 per the page read; images viewed.
kenney.nl returns 403 to us, so the Kenney packs come from Kenney's own OpenGameArt account. Zips are extracted under <name>/x/.
| Folder | What | Use for | Verdict |
|---|---|---|---|
| dino-brushstrokes (Dino0040) | 103 watercolour brush/splat scans with alpha, ~400-800 px; use increased_opacity/ | ink slash (000-012, 035, 036, 043), hairline cut (090, 101, 102), blood/ink floor splats (078-102), burst/scorch masks (044-076) | BEST. The ink/sumi look the brief wants |
| noise-700 (Screaming Brain Studios) | 128 px (Cracks also 256 px in x/cracks256/) tileable noise in folders: Cracks, Craters, Streak, Voronoi, Turbulence, Melt, Super Perlin... | Cracks/ = ground cracks; Streak/ = slash erosion; Turbulence/Melt = smoke and UV distortion | BEST for erosion + cracks |
| kenney-particle-pack | 80 grayscale: smoke_01-10, slash_01-04, trace_01-07, twirl, spark, circle, dirt, scorch, star | gradient-mapped smoke, spark streaks (trace_*), soft halos | Good as masks. "scorch_*" are flash bursts, NOT ground scorch. Do not use star/circle raw (sticker look) |
| kenney-smoke | 77 puffs (black, white, explosion, flash) | smoke after impact; take blackSmoke, tint to ash #2A2422 at alpha 0.3-0.5 | Good; separate puffs, not an animated sequence |
| kenney-splat-pack | 36 flat vector splats | only as a mask multiplied by noise | Weak: cartoon blobs, not raw |
| cethiel-slash | 30 frames (~126x150), 5 painterly ember slashes/streaks | light/heavy slash flipbook, 6 frames each | Good at this camera scale; low res, not for Issen |
| metashinryu-slash | 40+ hard gradient slash shapes | shape masks under noise erosion | Optional |
| sinestesia-hit | 4096x4096, 4x4, 16-frame yellow hit | timing reference (flash -> spikes -> specks) | Do not use raw: flat ring = the rejected look |

Recipes (INF):
- Ground crack (tested offline, reads well): a = (1.0 - texture(noise-700/x/cracks256/"Cracks 1 - 256x256.png").r) * radial_falloff * step(radius, grow); colour = ink, with ember (HDR 1.5 -> 0 over 40 f) on the deepest lines. Works on the existing fx_crack quad; bake to PNG with alpha for Decal nodes.
- Scorch: dino brush044-047 or 072-076, tinted #1A1210, alpha 0.6, random yaw, over the crack.
- Issen: brush101/090 (hairline) frames 0-10, then brush003/043 wide + brush100 spatter, both eroded by Streak noise.
- Pack masks into one RGBA atlas (R shape, G noise, A mask) to keep materials and pipelines few. Credit nothing is required (CC0); still list them in THIRD_PARTY_NOTICES.md when copied into game/.

Owner could download by hand (itch.io blocks automation; licence NOT verified by us, search excerpts say CC0): https://binbun3d.itch.io/hit-fx , https://binbun3d.itch.io/impact-vfx , Binbun Battle FX.
Rejected: OpenGameArt "Splatter pack" (johndh) is CC BY 3.0, not needed; kurohina spark is 32 px pixel art.
Checked, nothing useful: ambientCG decals (leaks, road paint, no cracks/scorch). Poly Haven not searched in depth.
