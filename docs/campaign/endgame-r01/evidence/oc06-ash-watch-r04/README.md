# Quality R04 · OC06 · ordinary Veyr watch rollout

**Qualified scoped GO for the reviewed ordinary G silhouette; whole-game art/VI HOLD remains.** The R03 two-actor pilot ([its actual native proof](../oc06-ash-watch/README.md)) is extended to all existing same-role Veyr G actors, not to the other shapes, regions or combat. Source-only local donor `ec3b00af1662c408303caec0fcbbfbbee892fea4`, exact parent `87c7f449c632c9cf0b3bf2624fd06b8eeafaa66b`. No release, main merge or human aesthetic acceptance claimed.

## Exact source boundary and focused contract

Only two files changed: `game/campaign/veyr/encounter_field.gd` (explicit group-and-kind scene selection) and `tests/playtest/veyr_ash_watch_smoke.gd` (expanded scope/pool test). Art scene, baked body, palette, sword, mask, rig, native clip paths, shared Grunt/Lab resources, tuning/HP/AI/attack timings, hurtboxes, arena/shared pool, authored encounter/markers, terrain/camera, saves, reward and other routes unchanged. The ordinary G has its own watch PackedScene key; the field's prewarm list remains exactly A/S/H, with no new shared prewarm policy. Existing arena stock G prewarm remains unaltered.

- Map I: 20 G across 01a/b, 02a/b, A2/A3/A4, B2/B3/B4, 04a/b.
- Map II: 8 G across 05b/c/d/e and optional K.
- Only these 17 explicit groups when the actor's authored kind is G. Unknown future groups stay stock. All A/C/S/H/V in the data keep their original scene paths.
- Actual Godot focused **15/15**, project validator OK. Exact 28 IDs, all non-G/future, three distinct live pool bodies and reuse of only the released one. Prior approved art contract remains green: exactly 852/852 source buckler indices omitted, no mixed triangles, remaining positions/bones/weights/UVs/indices and 696 sword-face colors unchanged; 108 palm-adjacent indices retained from the original outfit. Normal roundtrip max .00012947. No newer asset build.
- The initial scratch smoke parse failure (duplicate test variable name) and observer parser failure are retained; corrected test/observer only. Initial display attempt was aborted because R03's default 1600×900 overrides the CLI option; it is not labeled 720 evidence.

## Real native routes, not fixtures

Linux Godot 4.8 stable X11/OpenGL3 Compatibility, Mesa llvmpipe. Two fresh isolated marked test profiles with only display settings (windowed, explicit actual 1280×720 / 1920×1080, 3D 100%, cap60, vsync off); no campaign save copied/pre-filled. Both actual project F5 entry → normal title → Campaign → both original opening beats (physically Skip) → real route, combat, normal Results. Real movement/attack/G/L/Enter input edges, no injected damage/targets/pose/movement/route state. Actual 720/1080 viewport+native PNG dimensions verified. B route physically rotates mouse wheel to the real max-size24 and min-size5 capture windows; after zoom changes the test-mode UserConfig correctly refused persisting a real-config path, so do **not** claim zoom settings persistence (live lens and raster verified). Compatibility SSAA/VSync capability warnings also retained, zero gameplay script errors.

| Native run | Actual 720p A, default lens16.5 | Actual 1080p B + optional K, default and physical lens extremes |
|---|---:|---:|
| Both maps, clear/Seal I/Results | 17 mandatory groups, Garden available | 18 groups including K, Garden available |
| Physics ticks / travel | 11224 / 493.9 m | 13690 / 571.8 m |
| Distinct actors / watch G | 34 / 22 | 37 / 24 |
| Actual accepted hits / boss hits | 165 / 25 | 185 / 25 |
| Reported damage dealt / player damaged amounts | 2745.6 / 246.0 | 3006.8 / 405.0 |
| Actual deaths / CP2 Retry | 0 / 0 | 1 / 1 (deliberate normal exposure) |
| Role/ID conflicts / max concurrent Watch / observed instance reassignments | 0 / 3 / 22 | 0 / 3 / 25 |

**Combined union: 28/28 authored ordinary G and 45/45 distinct authored encounter IDs, actual scene path checked independently for each observed G/A/C/S/H/V.** Route A and alternate B were entered separately from blank. No reverse-entry play path asserted. Actual 04a/b three different ordinary G bodies; e.g. A watch instance recycled from 01a→02a without duplicate actor identity. A 05b follows actual hammer demonstration; 05d shield spawns t8061, G t8140/8160; B2 shield t2596, G t2644/2668. Shared scheduling rules remain untouched. B physically used the vault winch, K two G and original C spawned t9231/9232/9233, clear t9794 with health35 and146 accepted hits. Actual optional T03 reward pickup **NOT_RUN** (no claim needed for G scope); its canonical vault contract remains separate.

B first boss attempt intentionally waited via ordinary input at the genuine CP2 route (A had no death), allowing real enemy attacks to remove health. Actual defeat at CP2 t12009 HP0, visible Retry via Enter, new arena t12010 HP120. Then real boss fight earned Seal I and Garden at t13690. Separate cold native title process found `Veyr.Seal.I`, 18 cleared groups, Garden CONTINUE, `outro_seen=true` and kept earned B save bytes identical: SHA256 `4026f3618abc28d47d3627f35581dd670a521b7ce9388411637706c377940fed`. Actual K-clear slot digest `9e7ba07895e2544093fbc7aa131c216dd2799b4c6ea24f87b32bd3c5c6309ef1` recorded in private scratch; no example save is shipped. Actual A I digest `c834b7816593db22de5fee21f5cc646195b0c2bf9418b45aade53c21c515b90e`.

For comparison, prior independent [R03 full headless A](../quality-final-10d35b2/README.md) on `10d35b2` (no game/project/Veyr journey-driver diff versus parent `87c7f44`) was t12114/532.9m/185 hits/46 boss hits/one genuine CP2 death. R04 A and B are adaptive physical trajectories, not byte-identical input/reaction histories or a before/after ease/speed balance verdict. The new scene/pool order can move observations; original combat source is unchanged. Parent's independent final full journey/Lab/canonical gate is separate from these scoped visual captures.

## Actual native continuous renderer timing diagnostic

Exact `87c7f44` short real A baseline stopped after 02a t718 (not a new full baseline). R04 A uses **identical** short observer windows; actual cold first watch spawn t86, warm later G pair at t673 and674, actual 10 accepted hits/HP120 at t718 in both. Same real 1280×720 window, internal raster 1280×720, scale1.0, Compatibility/OpenGL3, llvmpipe, cap60 and reported vsync0. No fake viewport or synthetic spawn. Normal rendering enabled continuously only in observed t45–131 and t612–718 windows; rest of route uses sparse native captures. Monotonic wall interval timestamps at process, physics and frame-post-draw. Each interval set below has 31 samples ending within ±15 observer physics ticks of actual first group spawn; nearest-rank p95. Draw and physics callbacks can report adjacent tick labels. Raw full arrays and actual settings in data capsule.

| Stage / stream | R03 p50 / p95 / max ms | R04 p50 / p95 / max ms |
|---|---:|---:|
| First G (same unchanged watch), process | 175.74 / 272.91 / 2332.82 | 186.07 / 211.28 / 3191.11 |
| First G, physics | 174.11 / 258.41 / 2357.67 | 185.10 / 211.39 / 3218.82 |
| First G, draw | 173.91 / 251.64 / 2353.55 | 187.11 / 210.14 / 3218.76 |
| Warm 02a (stock→watch), process | 189.33 / 631.00 / 969.66 | 204.78 / 313.80 / 1488.28 |
| Warm 02a, physics | 189.33 / 622.55 / 972.70 | 204.93 / 313.98 / 1484.90 |
| Warm 02a, draw | 189.38 / 614.34 / 972.71 | 204.86 / 309.81 / 1482.81 |

Full cold-window wall31.63s vs30.37s, warm22.03s vs21.90s. Cold max draw interval both t84→85 (the observer then sees first spawn t86); warm max both t680→681 (8 ticks **after** first spawn; don't attribute the stall to spawning alone). Cold first-watch art is identical, yet max differs by .865s. Warm medians slightly higher, p95 lower, max higher. These are **large software-render wall costs**, an unresolved performance-risk observation, neither reliable measured hardware FPS nor a demonstrated scene-change-specific regression or optimization from single samples and uncontrolled host/QA scheduling/shader work. No optimization to pool/combat or follow-on GPU claim. Windows/physical controller/target GPU perf and audio remain NOT_RUN.

## Representative full-frame evidence

[Measurements](measurements.json) preserve all 109 native raw PNG hashes/dimensions and exact sources, actual actor scene/instance/positions/HP, actual group/Retry milestones and screenshot ticks. [Native data capsule](native-rollout-data.zip) contains logs, direct wall timestamp arrays, input observers, test diagnostics and save **digests only**, never saves. Full captured PNGs below converted to WebP, not cropped, retouched, annotated or generated.

| View | Native link |
|---|---|
| Same actual 720p Causeway 02a t718 before vs after, two foes / same player HP+hits/style | [R03 stock G](01-r03-02a-before-t718.webp) / [R04 watch](02-r04-02a-after-t718.webp) |
| Actual normal 720p A2 G + C | [mixed C](03-720-A2-mixed.webp) |
| Actual normal 720p Court three G | [three watches](04-720-04a-three-watch.webp) |
| Actual normal 720p Bellfoundry 05b | [hammer lane](05-720-05b-hammer-lane.webp) |
| Actual normal 720p 05d real ordered shield + two watch | [role separation](06-720-05d-shield-order.webp) |
| Actual normal 720p 05e | [mixed roles](07-720-05e-mixed.webp) |
| Actual 1080p B2 at physical max24, t2668 | [S and two G](08-1080-B2-max-mixed.webp) |
| Actual 1080p B3 | [G and unchanged A](09-1080-B3-mixed.webp) |
| Actual 1080p 05d at physical min5, t8477 | [S shield and G sword windup](10-1080-05d-min-mixed.webp) |
| Actual 1080p K t9233, after physical gate | [two G and untouched C](11-1080-K-vault-mixed.webp) |
| Actual 1080p CP2 defeat and ordinary Retry t12009 | [Results Retry](12-1080-CP2-retry.webp) |
| Actual 1080p Seal I and Garden Results | [victory](13-1080-seal-I-results.webp) |

At deliberate min5, the other G is partly cropped by frame edge in the representative windup; earlier t8316/8336 show G offscreen while S fights at close camera. No claim that all actors remain in frame at extreme min or that role cues are always visible. Normal 720p 05d and max24 1080p B2 show all three; actual ledger separately proves all three IDs at min. The camera was not altered.

## Art judgement and open debt

The same restrained human-scale single-sword watch now reads consistently in the warm Foundry/Weir and cool Aqueduct, beside Kane and the unmistakable heavier square-red-shield S. In the old 02a same-camera t718 frame the white round heads dwarf Kane; new bodies give torso, leg, blade and head separation. Three ordinary watch silhouettes form a coherent group instead of pale toy heads. Untouched C and A still have outsized toy heads, notably A2/B3/K; a mixed-role style contrast is visible and not solved. No broadened art mandate or whole-stage quality approval. The [Morthis anchor](../oc-critical-playtest/morthis-light-contrast.jpg) still exceeds Veyr's depth/composition; broader graphics and especially prior rejected Gharoth/VI remain HOLD. Specifically denied VI loam scope untouched. Technical scoped visual/readability GO on actual native frames; independent human/user acceptance separate; no generated replacement art.
