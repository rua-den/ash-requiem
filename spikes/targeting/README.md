# P1-F02 targeting spike

Disposable manual-direction, soft-assist, and hard-lock comparison. It owns no production targeting, movement, attack, damage, or camera-follow code.

## Run the probe

```text
GODOT_BIN --headless --path . --script res://spikes/targeting/targeting_probe.gd
GODOT_BIN --path . --disable-vsync --max-fps 60 --audio-driver Dummy --script res://spikes/targeting/targeting_probe.gd -- --render-driver --render-cap=60
GODOT_BIN --path . --disable-vsync --max-fps 60 --audio-driver Dummy --write-movie D:/temp/ash-p1-f02-qa/playtest.avi --fixed-fps 60 --script res://spikes/targeting/targeting_probe.gd -- --playtest
```

Headless emits `AR_P1_F02_PROBE_SUMMARY PASS` only when every deterministic check passes; any failure exits non-zero. Rendered routes use the scene's normal input path and emit expected/actual tick and frame traces. `--render-cap=N` is diagnostic; simulation authority remains the physics tick.

## Controls and input route

Keyboard: WASD aim, J sample, Q acquire/release lock, E cycle, R reset, 1/2/3 select Manual/Soft/Lock, and F1–F6 select fixtures. Keyboard echo is ignored and a release is required before a later one-shot edge. Joypad uses standard Godot stick motion with a radial 0.25 dead zone; south/A samples, right shoulder acquires/releases, and left shoulder cycles. Events are injected with `Input.parse_input_event` so rendered proof exercises the scene's normal route.

## Fixtures and rules

The fixed orthographic camera is at `(0, 8, 10)` looking at the origin; player is `(0, 0, 0)`. F1 is front A; F2 symmetric A/B; F3 a close three-target cluster; F4 front A plus wall-blocked B; F5 front/side/rear view candidates; F6 low/high targets and a disable/invalidation diagnostic. The HUD shows mode, fixture, raw/resolved aim, IDs, challenger streak, tick, device, reason, latency, score, ray count, and correction.

Assisted eligibility is alive, enabled, in front, on screen, within 8 m horizontal range, within ±2 m height, and clear of the one world-only line-of-sight ray. Soft uses the inclusive 50° cone, `0.75 * intent + 0.25 * distance`, stable-ID epsilon ties, six-tick/0.10 persistence, and a 15° correction cap. Manual never selects. Hard lock acquires the best soft-eligible target, keeps it while globally eligible, and cycles stable IDs outside the cone.

## Evidence replay

Declare intended direction, expected ID, mode, and reason before each rendered row. Replay Manual → Soft → Lock and Lock → Soft → Manual for keyboard and joypad routes. Keep every meaningful sample or transition visible for at least 60 rendered frames. Record candidate SHA/tree, engine/build, hardware, viewport, render cap, device, repetitions, duration, raw input, expected/actual snapshots, tick/frame, latency, correction, and ray count. Keep AVI/log artifacts outside the product tree and hash them in feature evidence.

The deterministic probe covers manual/zero aim, inclusive range/height and coincident bounds, ties and three-score epsilon chains in both orders, six-tick persistence, LOS/visibility invalidation, lock acquire/cycle/wrap/release, reset cleanup, and identical replay. Rendered traces cover real keyboard events, fixture/mode changes, telemetry, and the playtest matrix. Physical-device ergonomics remain outside this disposable spike's claim.
