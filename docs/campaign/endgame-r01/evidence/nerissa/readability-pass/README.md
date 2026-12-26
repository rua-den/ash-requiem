# The Forgetting Sea — native cloak and Kane contrast pass

**Scoped art judgment: GO** for the previously identified cloak/Kane contrast defect. The normal camera still uses the game's dark fantasy presentation. This is not overall stage-quality approval, human/player acceptance, performance qualification, Windows, physical-controller or audio verification.

## Matched route, before and after

- Before product: `8986824f6941f5d87b22acffd27d074d10657f4b`.
- After product: `e48c1dd5a4a7e7f37480c21f6bfcdcd84706cfd3` atop merged V `1a4c18a390583b29147fab239ac117cbf885052f`.
- Same input-only native probe (`v_capture.gd`, SHA-256 `ff0ae45718ad97c3feecd37995f4fb65c45aa968b826adc8bc4a33ffff1bdadf`), Godot 4.8 stable Linux/X11 Compatibility, llvmpipe, 60 fixed simulation ticks, seed 1, normal adaptive viewport scaling. The probe presses the actual title → Campaign → Continue and ordinary gameplay keyboard controls. A copied I–IV progression profile supplied entry entitlement (I/II fixture lineage, III/IV previously earned); no V save was supplied. No camera, player transform, health, battle state or new chapter receipt is written by the probe.
- All three frames are the **same open-mask combat tick 1272**, room 2, phase 4, gap -1, three earlier real hits, Kane position (-4.251667, 0.901, -41.0). Full native viewport; no cropping, repositioning, overlays, retouch or composites. WebPs are quality-88 transcodes of the raw native PNGs, not fresh renders.

| Native artifact | Dimensions | Original PNG SHA-256 | Delivered WebP SHA-256 |
|---|---|---|---|
| [01-before-720.webp](01-before-720.webp) | 1280 × 720 | `8bda614c4ed315a54786ab524753cacb0e19cad0f495b69d5a1137573bbe2210` | `9ebb2c1b30f4e94c99a6dc32e42d3441629f137d915b89046ec7be7419e411fd` |
| [02-after-720.webp](02-after-720.webp) | 1280 × 720 | `75c7a877523e412fee513c2bf31124400bcb842ed08c7328f39a99b78f7d02ab` | `0a64df1228033a4b98cf6996f10f7b9b27af57dd1d3c111bb06fd0887930f05a` |
| [03-after-1080.webp](03-after-1080.webp) | 1920 × 1080 | `dd3c6ebb684edcdb5d1baf05180bf2e5bd6d7dddea18c38e6d1a953a35231ab4` | `2b608f97bad7d28546c211d35d0344b4bb8bf9aae32543853abc0af45d07cc56` |

The counterpart 1080p before frame was also measured from its raw PNG, SHA-256 `b97cd672de7ef1b77e0ab1b772815f877039f127311afa519bde539ef6e31055`; it is not bundled to keep this packet small.

## Fixed-patch diagnostics on raw PNGs (not WebPs)

Weighted encoded-sRGB luma = 0.2126R + 0.7152G + 0.0722B on 8-bit values; half-open pixel rectangles `(x0,y0,x1,y1)` below are fixed at 720p and multiplied by 1.5 (rounded to nearest pixel) at 1080p. Percentiles are over the visible patch, not an object segmentation or a perceptual contrast ratio. Camera and gameplay tick are matched; no claim of uniform brightness changes across the frame.

| Frame / patch | 720p before → after | 1080p before → after |
|---|---:|---:|
| t1272 `mask-early`, cloak (545,364,585,402), median | 36.0 → 95.5 | 35.8 → 95.4 |
| t1272, adjacent unlit water (500,345,540,385), median | 0.1 → 0.2 | 0.1 → 0.2 |
| t1576 `far-mask-5`, cloak (686,386,735,423), median | 27.0 → 81.2 | 27.4 → 82.0 |
| t56 `shore-56`, Kane shoulder (648,325,674,375), p90 minus adjacent path (685,295,711,345) median | 5.7 → 10.9 | 6.6 → 13.1 |

Visual observation: the formerly almost-black cloak now has a legible silver/mauve silhouette at normal camera, retaining an ivory porcelain mask and dark undercloth. Kane's local improvement is real but smaller; the path remains dark, nearby unlit water remains black, and the gold open-edge geometry/tether remain distinct. The existing transient subtitle difference at t1211 derives from the prior V stale-subtitle correction, not this scoped art candidate. Ancillary t56/t1576 patches were measured on matched raw captures, not extra bundled pictures.

## Unchanged gameplay verification

At both sizes, **before and after** native input route completed in precisely 1985 ticks over 94.3901217370294 m, rejected reflection / waited / closed-edge choices, alternated +/−/+ /−/+/−, opened at 1266/1561/1856 with all three windows landed, logged real hits at 1287/1571/1877/1931, one shot, three echoes / one echo hit; zero errors. The chapter-local `nerissa_art_smoke` run also passed 1/1. This candidate reuses Garden/Morthis's two bounded non-shadow camera-relative lights and changes local cloth palettes/shader only. No global ambient, camera, collision, hitbox, hidden/exposed logic, HP, score or save changes. This is a narrow real-renderer comparison, not a fresh full-project regression or device acceptance.
