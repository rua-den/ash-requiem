# Native combat rework A/B capture and independent performance probe

Harness only; no production changes. The source is the same in both frozen checkouts. It enters the actual authored Enter Lab arena in ordinary LAB mode with saved Kane and one weapon selected through the public character/loadout API. The 5 native practice actors, normal camera yaw/pitch/16.5 zoom, UI, camera shake on, damage numbers, Effects preset, and 100% render scale are retained. Native keyboard edges drive actual movement, light/heavy and aerial moves. No target/position/HP setters, combat-state writes, fake emit/force_start or isolated effect stages in visual runs. The flank path walks toward the real west brazier-lit approach and turns toward the pursuing lancer through actual movement; it does not claim the campaign's paler floor (campaign locks Vesper), and apparent floor brightness requires graphical review. Both sides use identical native fixture, settings, seed and timeline; inputs and per-tick state must match.

Baseline headless source 770aa120, Godot 4.8 stable:
- Mars center: 5 accepted target hits, light, heavy spin, grapple.
- Mars west flank: 4 accepted target hits, light1/2, heavy spin, grapple.
- Jupiter center: 4 accepted target hits, light, charged draw / release.
- Jupiter west flank: 5 accepted target hits, light, charged draw / release.
- Slam hit: actual jump and I near authored grunt, two accepted landing hits.
- Slam miss: actual jump and I in empty center, one landed Slam and zero accepted contacts.
- Separate explicit 12-foe Training fixture dry input: 300 ticks, 28 actual accepted hits, Kane120 HP. This headless run is **NOT** rendered performance. Local renderer unavailable (no Xvfb, previous X11 socket restrictions).

Input driver asserts a single increment of Engine physics frames for each source frame, real hits and actual Slam landing signal. Native full viewport JPEGs (quality .95), 60 sequential source renders/second, no crop or interpolation, encode 60 fps silent MP4 and validate ffprobe exact dimensions/frame count/duration. The capture includes the ordinary approach, real attack and recovery; 5s center, 6s flank, 4s Slam. Use 1280x720 first, then representative 1920x1080 if needed. Frame hashes and event/pose/camera traces accompany each MP4. Headless cannot claim graphical acceptance.

## Hosted commands (serial, one Godot process)

Prepare a real distinct baseline worktree at exact 770aa120 and frozen candidate at the reviewed integration SHA. The Python runner validates Git identity and the source harness SHA, copies only the test harness into older baseline, and refuses runtime edits. Caller supplies an existing X11 display (e.g. xvfb-run -a -s "-screen 0 1920x1080x24"), Godot 4.8, ffmpeg and ffprobe. One new output folder per invocation. The default uses project-native Forward Plus and checks actual renderer/driver. A deliberate --rendering-method gl_compatibility fallback is explicitly labelled preliminary, not native visual/performance approval. Representative first review:

```sh
python3 scripts/run_vfx_rework.py --baseline /absolute/baseline --baseline-sha 770aa120 \
  --candidate /absolute/candidate --candidate-sha EXACT_SHA --out /absolute/ab-center \
  --mode capture --cases mars-center jupiter-center --size 1280x720 --effects 1 --import
```

After imports, subsequent calls omit --import and use different --out folders. --mode trace runs headless without frame readback (use --effects 0 2 for same input Low/High combat/parity); --mode capture supports all six cases; --mode perf is distinct and uses no frame readback/movie. Full software performance command (supply the same exact paths/SHAs):

```sh
python3 scripts/run_vfx_rework.py --baseline /absolute/baseline --baseline-sha 770aa120 \
  --candidate /absolute/candidate --candidate-sha EXACT_SHA --out /absolute/ab-perf \
  --mode perf --effects 0 2 --repeat 3 --size 1280x720
```

Perf explicitly spawns 12 normal full-health active grunt foes through the existing public Training spawn hook and tops up on actual deaths; the beginning of every sampled tick asserts 12. This is a workload fixture, not a normal encounter or a visual capture. Actual physical attack/heavy/dodge/guard input, unchanged HP/combat, no direct VFX calls. It reports engine physics and process monitors, measured physics-await and frame-with-render wall times separately, total draw calls, foe counts and repeats; p95/median/mean/min/max over 300 samples. Fixed simulation, vsync off, software adapter recorded. No hardware/general GPU claim. Baseline/candidate interleaved serially to limit host-load drift. Compare repeated noise, exact combat and draw costs; no arbitrary FPS threshold or perf claim from headless.

Output comparison.json and base|candidate/<case>-fx<level>-r<rep>/receipt.json, trace.jsonl, native.log, take.mp4 and frames/ for captures. Retain original MP4/trace/receipt from both builds; no generated media committed by harness. Nonzero exit for actual failed take, script error, missing/duplicate source tick or parity difference; investigate rather than hide a mismatch. Performance comparisons are on software renderer with no capture. Candidate, graphical/MP4 and actual 12-foe render/performance gates not yet locally run.
