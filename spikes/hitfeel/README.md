# P1-F03 One-Hit-Feel Spike

Disposable melee-hit experiment for ASH REQUIEM P1-F03. Nothing under this directory is production combat code.

## Run manually

Open:

`res://spikes/hitfeel/hitfeel_spike.tscn`

with Godot 4.7.2 and press **F6 / Run Current Scene**.

### Controls

- `J` / existing `attack` action — start one attack when IDLE
- `P` — presentation ON/OFF
- `[` / `]` — previous/next scenario
- `R` — reset scenario and counters
- `F1` — toggle HUD/query-point debug

The attack is intentionally tiny:

- 0.100 s startup
- 0.100 s active
- 0.200 s recovery
- 0.90 m authored displacement
- receiver-level per-instance hit registry
- sampled swept sphere query against `enemy_hurtbox` (mask 16)
- 50 ms local hitstop when presentation is ON
- bounded camera impulse and target flash/reaction

These are spike inputs, not accepted production tuning.

## Scenarios

- `HIT-S01-CENTER` — normal hit
- `HIT-S02-WHIFF` — clear whiff
- `HIT-S03-HIGH-SPEED` — automated anti-tunneling fixture
- `HIT-S04-DUAL-HURTBOX` — one receiver, two hurtboxes
- `HIT-S05-TWO-RECEIVERS` — two receivers in one swing
- `HIT-S06-PRESENTATION` — compare ON/OFF
- `HIT-S07-REPEAT` — repeated-hit soak fixture

## What to watch

A normal hit should show a clear yellow weapon sweep, orange dummy reaction, local freeze and small camera kick when presentation is ON. A whiff must not flash, freeze, kick the camera or create a hit event.

Presentation OFF is the important logic control: hit legality, attack-instance IDs, receiver registry, damage event and target reaction remain the same; only hitstop/camera/flash are removed.

## Automated probe

```text
GODOT_BIN --headless --path . --script res://spikes/hitfeel/hitfeel_probe.gd
```

The per-process probe owns P1-F03-T01 through T08 and ends with:

```text
AR_P1_F03_PROBE_SUMMARY PASS cases=8
```

P1-F03-T09 requires separate 30/60/120 Godot processes and cross-process result comparison. P1-F03-T10 is manual. P1-F03-T11 is canonical project regression/scope review.
