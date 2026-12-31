# OC checkpoint — selective Mars / Jupiter / Slam

Status: **implemented; HOLD main** until independent full canonical/reward parity, actual full-viewport A/B motion review and separate rendered software workload pass. No human/hardware GPU acceptance claimed. Existing handoff and old lanes preserved. Current main base `770aa12044c9c69b20c90f49fb05eda3ce16272f`.

## Source checkpoints (local commit IDs; mirrored trees are identical)
- `8d1cb2a2` Mars/Jupiter test RED, five expected failures; `af8317d3` GREEN, only selectable Mars/Jupiter renderer, two verified MIT textures, warmup and notices; `0947e0a6` exact authored source texture mipmap/import settings. All unselected legacy trails remain on their existing path.
- `5c620e2a` + `1c213bb9` capture harness: real keyboard input, authored Lab, original camera/HUD, fixed seed, no synthetic combat events; defaults to Forward Plus, explicit fallback is preliminary only.
- `27c3febd` Slam RED (2 expected failures of 18); `0a00d9f9` GREEN. Only procedural current ground presenter radial geometry refined. Same confirmed-hit guard, raycast, six-slot pool, lifetime, no gameplay/RNG edits, original Heavy preserved. No V2 imported texture sheets.
- `fd83d190` Jupiter anchor RED: independent QA found first-render displacement at 20/30fps and 3 crescents for one aerial volley. `1a6e00cd15a75742f339a70d2f86513fd3dff7ab` fixes only a presentation snapshot after existing arrow spawn transform, index-zero crescent, independent projectile wakes. Runtime tree `40b37310e71ca9408109361a3da4de505a520d60`.
- `51467a5b4fb16ff1203a2f214629800602e7ab3b`: scanner-only record for existing, already-documented generated campaign ground sheet. No changed game/project/export/test bytes; inherited omission was independently identified, not a new asset or license claim.

## Verified to date (Godot 4.8 Linux headless / source)
- V3 focused 1/1 and 21/21 related smokes, zero script errors. Exact texture configuration import and focused recheck PASS.
- Final focused 8/8 related smokes, zero script errors. Independent final Jupiter 90/90 at 20/30/60fps, true release center and full arc error 0.0m, exactly one crescent/release, wakes on all five actual projectiles, accepted target contacts 3/5/5.
- Slam 18/18; Heavy age0/30 vertices exact SHA256 `80bb8a7358c702f7d631a68bf6a6e7cffd8390ace9e9f67ca8830fd2af91f358` unchanged from RED. Early 60 warm fissure vertices, cooled 0 at 0.1166667s, dark 120 vs base 30. Independent synthetic floor-ray edge/elevation fixtures 7/7 on each baseline and final; actual confirmed/hit and miss verified separately.
- Independent final A/B + Low/High trace 24/24 equal, 7,200 sampled ticks across Mars/Jupiter center/flank and real Slam hit/miss. Comparison SHA256 `d93ae05f06b4d5aa8447dad40d2d6d865656bd3e7040f197598a9d61a8483c7c`. Slam hit two confirmed contacts, one kill; miss one landing with zero contacts. Seed43, normal authored Lab.
- Linux Windows-release export at exact runtime1a6e: 262,546,949-byte ZIP SHA256 `2cee8bf6c3dbfbf92994ad2f23be57135c3586f94f07d49b5e7d5370713e535d`. Corrected scanner on same unchanged ZIP PASS 220/220 asset records, both shipped notices match. Windows device execution NOT_RUN.
- Issen R02 remains byte-identical; no other weapon redesign, no boss/Chapter III/global effects rework, no camera/core/save/input/timing changes. Existing source license/procedural recipe independently verified for only two V3 imported textures.

## Outstanding gates
- Independent canonical full smokes / canonical same-seed reward parity on baseline and final. Current independent QA owns all local Godot slots.
- Actual native Forward+ full-screen continuous 60fps A/B clips, same seed/viewport/settings; initial pre-Slam/pre-anchor-fix hosted run 52967154447 is preliminary, not acceptance. Final exact runtime needs revised clips incl Slam hit/miss and center/flank, brightness limitation described honestly (actual Lab west brazier approach, not fake campaign floor/loadout); inspect normal-size motion/readability.
- Rendered separate 12-foe workload Low/High repeated CPU/physics process monitor, frame wall p95, draw calls; no hardware claims on software renderer. Script-only profiler not measured by engine TIME_PROCESS monitor.
- Existing CI final exact candidate, full independent review, OC and Designer motion GO/HOLD. Main stays unchanged until final conditional approval gates. If capture/host/artifact access fails, report blocker; do not substitute staged screenshots or assume visual improvement from green tests.
