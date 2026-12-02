# P1-F01 Camera Spike

Disposable camera comparison lab for ASH REQUIEM P1-F01. Nothing under this directory is production camera code.

## Manual scene

Open/run `res://spikes/camera/camera_spike.tscn` with Godot 4.7.2. The spike uses unshaded debug materials so the arena/player/subject remain clearly visible without production lighting.

Controls:

- `1` / `2`: orthographic / perspective
- `3` / `4`: fixed / limited yaw
- `5` / `6`: static / dynamic framing
- `7` / `8`: occlusion off / boom shorten
- `[` / `]`: previous / next scenario
- `R`: reset scenario
- `Space`: pause scripted motion
- `F1`: metric HUD

## Headless probe

```text
GODOT_BIN --headless --path . --script res://spikes/camera/camera_probe.gd
```

Expected final marker:

```text
AR_P1_F01_AUTOMATED_SUMMARY PASS cases=56
```

The probe records frame-bound, safe-margin, jitter, yaw-rate, dynamic camera-step, occlusion and deterministic world-state metrics for the locked P1-F01 scenario/variant matrix.


## What the spike is measuring

- **BLUE / PLAYER** is the player anchor.
- **ORANGE / SUBJECT** is the relevant combat subject supplied by the scenario.
- The scene compares projection, yaw, framing and simple occlusion handling only. It does not implement targeting or gameplay movement.
- The HUD states the current scenario, what to watch, camera parameters, focus position, normalized actor positions, on-screen/safe-margin flags and occlusion distance.

For `CAM-S06-MOTION`, the two markers cross mirrored paths over four seconds. Compare `STATIC` versus `DYNAMIC` framing and watch whether both remain readable without camera snap/jerk. For `CAM-S05-OCCLUSION`, compare `OFF` versus `BOOM_SHORTEN` and watch whether the blocker is handled without camera penetration.
