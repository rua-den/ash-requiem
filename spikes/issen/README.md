# P1-F04 Issen input and timing spike

Disposable Godot 4.7.2 scene for one overhead attack. The rules run at the project’s fixed 60 Hz physics rate and compare timing in integer ticks; engine time scale is never changed.

Run the scene with F6 or:

```text
GODOT_BIN --path . res://spikes/issen/issen_spike.tscn
```

Controls: `T` starts one overhead, `J` is the existing `attack` action, `L` is the existing `guard` action, `1/2/3` select 80/120/160 ms between rounds, `X` invalidates the target, and `R` resets. The HUD shows input/action clocks, contact tick 36, guard state, ordinary commitment, local freeze, follow-up token and result. Primitive colors distinguish True Issen (gold), Perfect Guard (green), Deflect Issen (cyan), received hit (red), and baseline overhead/guard states.

The scripted deterministic probe covers T02–T08:

```text
GODOT_BIN --headless --path . --script res://spikes/issen/issen_probe.gd
```

It emits `AR_P1_F04_NORMALIZED_TRACE {...}` followed by `AR_P1_F04_PROBE_SUMMARY PASS cases=7` on success. The normalized trace excludes wall time and is suitable for exact comparison.

The rendered route injects physical J/T events through `Input.parse_input_event`, then lets the actual scene receive them through its normal input route:

```text
GODOT_BIN --path . --disable-vsync --max-fps 60 --audio-driver Dummy --script res://spikes/issen/issen_probe.gd -- --render-driver --render-cap=60
```

Repeat with `--max-fps 30 --render-cap=30` and `--max-fps 120 --render-cap=120`. The driver schedules each physical event from the observed fixed-step state, flushes the normal input queue, checks measured cadence against the requested cap, and holds the rendered process for at least three seconds. Compare the `true_trace=` and `deflect_trace=` payloads in simulation order; renderer cadence and wall timing are not part of the normalized payload. Keep captures and logs outside the repository.

This is a local spike shortcut, not production input, action, guard, targeting, damage, AI, or hitstop infrastructure.
