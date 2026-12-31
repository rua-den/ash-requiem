# Authentic Gharoth cold-return driver

Independent native test, not a canonical smoke: requires an actual fresh I–V progression (five earned files, not a synthetic save), and tests multiple cold processes. The scripts are copied to ignored scratch by `prepare.py`; they never edit production state or the player profile. Each input is an ordinary menu/key edge. Use an isolated editor import once. Use a clean worktree, Godot 4.8 Stable, and serial jobs.

```bash
python tests/tools/gharoth_cold_return/prepare.py
mkdir -p .agent-work/cart/editor
h="$PWD/.agent-work/cart/editor"
env HOME="$h" XDG_DATA_HOME="$h" XDG_CACHE_HOME="$h" XDG_CONFIG_HOME="$h" godot --headless --editor --import --audio-driver Dummy --max-fps 0
bash .agent-work/10c/prefix.sh
bash .agent-work/cart/prefix.sh
# Actual M8_GROVE checkpoint prep. Check each emitted bit value.
bash .agent-work/cart/focus/run_prep.sh prep0 Prep0 3
bash .agent-work/cart/focus/run_prep.sh prep1 PrepFlank 3
bash .agent-work/cart/focus/run_prep.sh prep2d PrepEast 3
bash .agent-work/cart/focus/run_prep.sh prep3 C 3
# RED expected exit 1 for 0,1,2; PASS expected for all3. On fixed candidate all succeed.
bash .agent-work/cart/focus/run_focus.sh red0 prep0 focus 0 0
bash .agent-work/cart/focus/run_focus.sh red1 prep1 focus 1 0
bash .agent-work/cart/focus/run_focus.sh red2 prep2d focus 2 0
bash .agent-work/cart/focus/run_focus.sh red3 prep3 focus 3 0
```

Expected RED sole failure on baseline: `RESTORE_UNPAID_ORIGINAL_IDS`. Use actual checkpoint bits as a gate, not the desired prep label. The east prep first accidentally severs wheel while hitting guard1, then waits for neutral light attacks to kill only guard1; guard0 remains alive. Initial focused entry checks ordinary CP, exact guard IDs, HP, no invented credit/save/cold cart and prior byte hashes. Other actions: `return`, `fault`, `die`, `partial_return`, `east`, `west`, `idle`, `repaired_direct`. Warm direct controls `run_prep.sh NAME MODE 3 east|west` continue original scene. Actual repaired checkpoint prep `run_prep.sh NAME MODE 3 repair` (Prep0, PrepFlank, PrepEast, C). With a supported native display set `NATIVE_CAPTURE=1280x720` or `1920x1080` for unmodified viewport PNGs. No render fallback. These are harness entry points; not a claim all acceptance actions have passed.

[RED machine evidence](../../../docs/campaign/part1-depth/evidence/gharoth-cold-return/red/manifest.json). No user profile, raw save or archive save included in deliverable.


### Native resize scope

Hosted run **52942877955** returned exit 1 for `candidate-720-return0` solely because the attempted **960×540** shrink was not acknowledged. Retained original raw run-log SHA-256: `edab1504dc84c4e8e35031d69dbe0240375f5d9ff7e641936dbc0b96fe54c75e`. Native 1280×720 frames, real two guard payments, repair/read (HP80), active ration subtitle, state freeze and restored 1280×720 all passed in that run; its resize verdict remains FAIL. The old log did not record the observed size on timeout, so the exact reason for the refusal is not proven. 960×540 is below the game's supported resolution options; it is not counted as a verified size.

The revised test requests only supported 1280×720 → 1920×1080 → 1280×720 (or reverse), uses the real root `Window.size` setter, checks both actual native window and framebuffer at every capture, and logs exact observed dimensions on timeout. Paused snapshot/save/subtitle invariants remain mandatory. `30-resize-alternate.png` and `31-resize-restored.png` must both be written at exact dimensions for resize verification. This harness revision has not run locally; hosted retest is required.


### First visible play (not a loading cover)

`ready_ok` marks synchronous arena initialization, including route start and restoration, **not** an uncovered image. The real `AshLoadingScreen` lives in the arena's CanvasLayer 100 while its VFX warmup exists. It queues the layer for deletion naturally when warmed, so this observer counts it as visible until it actually leaves/hides. `VI_READY_OVERLAY visible=true` means `00-entry.png` documents the ready-but-loading state only, **not** gameplay evidence.

A separate native `focus-visible` case waits for the naturally absent cover through normal process frames, without sending movement/combat input or changing the camera, actors or pause. It captures `01-first-visible.png` and logs the guard set, tick deltas and state in `VI_VISIBLE_ENTRY`. Example:

```bash
NATIVE_CAPTURE=1280x720 bash .agent-work/cart/focus/run_focus.sh show0-720 prep0 focus-visible 0 0
NATIVE_CAPTURE=1920x1080 bash .agent-work/cart/focus/run_focus.sh show0-1080 prep0 focus-visible 0 0
```

Repeat with authentic bit1/bit2/bit3 sources as needed. For other native route actions, a passive process-frame callback captures the first observed cover-free viewport without adding waits or changing the previously validated input timing; the record identifies held keys and is not the idle control. A route stopping before the cover has cleared logs NOT_REACHED (capture with the separate focus-visible case instead). No screenshot of a visible loading overlay is labelled first visible gameplay. No native execution of this added observer locally.


For the repaired cold visual parity comparator, use the same observer on the baseline and candidate runtime, same authentic repaired0 file and renderer: `NATIVE_CAPTURE=1280x720 .../run_focus.sh repaired0-visible-720 repair0 focus-visible 0 1` and the 1920x1080 equivalent. This dedicated case also performs the supported paused resize/restore **after** the cover naturally clears. The earlier repaired direct t0 image/resize may have been covered and does not establish visual parity. Compare only `01-first-visible.png`, `30-resize-alternate.png` and `31-resize-restored.png` with matching state/dimensions; report the actual result, never presume byte/pixel equality. Baseline unrepaired focus-visible retains the intentional restoration FAIL (exit1); on that case the observer still produces the native first-visible image before exiting. Do not relabel the expected RED as a failed capture; verify it is the sole failed assertion and that the image and visible state are genuine.
