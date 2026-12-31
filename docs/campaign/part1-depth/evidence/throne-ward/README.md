# The ward approach: native before/after

**Baseline RED · runtime 6b2fb610 (game identical to 814f941d).** Linux Godot 4.8 stable 6b1d9928d, fixed 60 simulation ticks, native headless. No visual or hardware claim. F5 title → Campaign → Continue validated all eight archive-earned seals, starting without any Throne save. Real movement and Vesper heavy hits earned wings at t721, human threshold 64, Kane 98, no crown/order. The independent focused driver physically earned the same wings save, SHA-256 `0a9af065f3c89c1f6c7117c8ee7951076eaf3c2f1262b32b6dd1dc0ff7ca8300`. Earlier chapters are carried independently earned records, not a new I→VIII run on this build.

From that checkpoint, the driver cold-loads each alternate, then walks to a common starting mark during volley zero. Each comparison uses the same fixed seed and the three actual ward centers; no hero/royal HP, pose, ward, timer or encounter-state setters. At tick 40 of volley one the paths diverge. A walks an offset chord, B touches cover then backs out to the same bank and takes the outside skirt, C skirts without entering, D backs out then re-enters and crosses. Every path attempts an actual heavy attack. Times below = observed open/first damaging contact within volley one; dash = no open or damage.

| Pocket | A baseline | B baseline (defect) | C baseline | D baseline |
| --- | --- | --- | --- | --- |
| Left, seed 2 | 98/129 | **224/255** | — | 179/210 |
| Center, seed 0 | 95/127 | **216/247** | — | 177/209 |
| Right, seed 1 | 99/130 | **220/251** | — | 177/208 |

Every accepted strike changed the king from 64 to 36. Each C left him at 64. In B, each path registered one ring entry and one exit and never re-entered. The A/C/D controls passed; the three B assertions were the only failures (3/81). All eight predecessor files and every wings checkpoint stayed byte-identical. The unchanged production code preserved accumulated walked/frozen credit for the whole volley, even after retreat.

Reproduce after import: `GODOT_BIN=godot python3 scripts/run_smokes.py --no-import --jobs 1 throne_ward_crossing`. For a single route/seed and native renders on a machine with a working Godot display, set isolated HOME/XDG_DATA_HOME, create an output directory, and run `godot --fixed-fps 60 --single-threaded-scene --audio-driver Dummy --resolution 1280x720 --path . --script res://tests/playtest/throne_ward_crossing_smoke.gd -- pocket=1 route=B pics=/absolute/output`. The pictures are actual live viewport captures; this headless baseline produced no pictures. Do not substitute old screenshots.

## Candidate GREEN

The product diff is local to the ward. A retreat clearly outside on the approach side clears walked-and-frozen credit, including partial credit. A 0.12 m margin protects small edge adjustments and sideways exits. The same .52 m sheltered walk, frozen shard, existing 2.48 m king-range overlap, opening, backdraft and timings remain. No forced disc exit, center waypoint, new action, or save data.

| Case | Left / center / right: open tick → first HP loss |
| --- | --- |
| A, offset through | 98→129 / 95→127 / 99→130 (unchanged) |
| B, back out and skirt | none / none / none; actual K, boss 64 throughout |
| C, skirt only | none / none / none; boss 64, Kane 114 (unchanged) |
| D, abandon then re-enter | 179→210 / 177→209 / 177→208 (unchanged, same volley) |
| E, exit through flank beyond king range, then approach | 137→169 / 125→156 / 131→162 |

All positive cases used the actual Vesper hit (64→36). Physical near-bank edge samples retained armed credit before a clear retreat on B/D. A real center-pocket jump moved 1.35 m over 29 consecutive interior airborne frames and a dodge 1.96 m over 16 consecutive interior dodge frames without accruing sheltered walk or opening. Expanded matrix: 118/118 native checks. Existing native Throne course and pilot order: 2/2, no script errors. No previous gallery is being presented as evidence for this revision.

Optional graphical run: append `width=1280 height=720` (or 1920×1080) after `--` alongside `pics=` and configure the native window accordingly. It asserts both native window and image dimensions, and captures launch/freeze/entry/exit/open/strike/HP or refused-hit states as applicable. Optional `resize_width=960 resize_height=540` resizes and restores the real window while paused **after** the route and verifies ward age/HP did not advance. This executor has no working X11 socket; its local graphical gate is **NOT_RUN**, not a visual verdict. Independent release QA, visual disposition, export, hardware and human playtime are separate.

## Final independent release evidence · 31 Dec 2026

[QA dossier](throne-independent-qa.zip), SHA-256 fb53331d615b57be964b7af6746af147a04068baa8a14ef3ce6c643940e56fa4, [machine receipt](INDEPENDENT_QA.json). Exact remote candidate 3d383b0ebf63365dd97f9a63ae129a49db3e9ba2 / tree 2c3527ba44e8dc5adc41bb9ae3e296bcfc40c029. Fresh Astra 6.2 Ultra requested independent QA: SHIP, validator PASS, focused Throne8/8, independent partial-credit routes24/24 across pockets, canonical270/270 Linux serial 1484s (all exit0/script_errors0), fresh journey15/15 FINAL_VERIFIED, 96/96 capture hashes. Raw canonical log SHA-256 9276d7881194260443fee3d30b32622e1a7a5c2e9b094a5e9821f8ea475d1401. [Native comparison](native/README.md) and [delegated visual GO](native/VISUAL_REVIEW.md); [Win64 export integrity PASS](WINDOWS_EXPORT.md). OC + Advisor scope and delegated review GO. No personal owner viewing, human duration, Windows execution, physical controls or hardware performance claims. Integration follows the exact runtime; subsequent commits before merge are evidence/docs only.
