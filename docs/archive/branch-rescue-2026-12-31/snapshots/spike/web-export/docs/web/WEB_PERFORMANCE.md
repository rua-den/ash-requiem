# ASH-WEB browser performance precheck

Scope: browser-only verification, no production code, assets, launcher settings, balance, physics timing, or Windows behavior changed. Base `590816d0c590e4d9df6975ffd0bbb9bd885858b1`; first prototype build `4f67fee1c987e3fef2b5cdbfe4c2059cd66ba17c` is not the frozen integration candidate.

## Verified preliminary facts

- The first stock Godot 4.8 Web export manifest was verified; V4 PCK `107009732` bytes, WASM `32012415` bytes, `WebAssembly.validate` true. Total package directory `139480375` bytes, not a measured internet transfer.
- PCK has 795 entries and `106930168` file-body bytes. `Kagari R34` motion import is `59210562` bytes, about 55.4% of PCK. It is a selectable model referenced by both loader and preload; deleting it would undercut content parity. Imported `.ctex` files total `33219682` bytes. Tests/docs were excluded.
- Shell Chromium wrapper is not executable by itself. Verified Platform has isolated official Chrome 159 headless. Linux worker had no `/dev/dri`; platform's ANGLE renderer identified SwiftShader. No physical GPU, Windows, or player FPS threshold conclusion.
- Standalone software-only browser test uses one loopback-only HTTP server and Chromium process in the same isolated command. Managed browser failed to reach the private shell namespace; no public deploy is required for QA.

## Reproducible startup and frame-pacing measurement

1. Pin integrated source SHA and the emitted `build-manifest.json`; verify byte count and SHA-256 of each listed file. Start the browser only after completing manifest validation; do not measure under other render/export contention.
2. `ASH_WEB_CANDIDATE=<SHA> ASH_WEB_ARTIFACT=<absolute build dir> ASH_WEB_CHROMIUM=<absolute browser executable> ASH_WEB_OUTPUT=<separate receipt dir> ASH_WEB_SWIFTSHADER=1 node ash_web_probe.cjs` (QA test environment with Playwright, Node and Chromium; this external probe is a tester tool, not embedded in the game package). Source script serves only `127.0.0.1` on an ephemeral port. Default 1280x720, DPR 1, software backend explicitly recorded, no COOP/COEP headers for single-thread mode.
3. Each run emits browser version/renderer, effective canvas and CSS dimensions, cold + same-context reload timing, Resource Timing transfer/encoded/decoded bytes, original requests/MIME, optional motion key/focus event trace, browser JavaScript heap snapshots, errors/warnings, and boot PNGs. Verify screenshot visibly identifies menu before runtime PASS; a disappeared splash is not itself gameplay. Capture actual arena separately; a 5 s menu requestAnimationFrame sample is only menu compositor cadence, not game simulation FPS or hardware acceptance.
4. For optional precompressed sidecars, use `gzip -n -6 -c` on the exact `index.pck`, `index.wasm` and `index.js`, write `.gz` outside the artifact, compare `gzip -dc` hash to originals, then rerun with `ASH_WEB_GZIP_DIR=<verified sidecars dir>`. Browser observations, not estimated files, establish transfer bytes. This is a private origin experiment, not a host requirement.

## Specific weblane acceptance cases

- Confirm actual level loaded and movement/attack UI/state changed, not merely incoming browser key events. Use physical key codes W/A/S/D, J Light, K Heavy, F Dodge, hold Q to lock, E to switch. For actual tab-loss test hold W+Q, switch frontmost tab, release outside game, restore: movement and lock cease; fresh W+Q still work. If headless tab visibility isn't observable, mark tab-switch test UNVERIFIED, not PASS. Application/window focus-loss resetting already exists in checked baseline `game/player/player_input.gd`.
- Audio after an actual click: capture before/after `AudioContext` state and prove that browser activated. This verifies unlock only, not sound effects or mix. Verify audible attack/menu transitions manually or by actual tab audio capture if available.
- Resize CSS viewport; record actual canvas draw size/controls. Exercise the game's fullscreen control with trusted input (do not count browser chrome F11); capture `document.fullscreenElement` and keyboard return. Hard refresh only after safe known state.
- Same-origin settings test picks one harmless setting, reads it after reload and after reopening tab in the same profile. Fresh context default proves isolation. Denied IndexedDB/private profile graceful fallback and cycle are separate. Do not use real player saves.
- Only claim 60 FPS after matching physical reference GPU and the agreed real arena route. p50/p95/p99 and average/1% low by phase; the probe's JavaScript used-heap snapshot is not WASM, GPU, RSS, or a peak memory clock. Compare foreground frames separately from hidden throttling. Keep high-detail restart/30 minute soak as explicit independent cases.
