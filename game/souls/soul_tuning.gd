class_name AshSoulTuning
extends Resource
## Tuning for souls and manual absorption (P5-F06). All durations are sim ticks (60/s).

## Soul value by enemy kind.
@export var grunt_value := 1
@export var elite_value := 3
## How long a dropped soul waits before it fades.
@export var lifetime_ticks := 480
## Souls past this count drop the oldest first (cleanup bound).
@export var max_live_souls := 12
## Horizontal reach of an absorb.
@export var absorb_range := 2.2
## Held ticks needed to finish an absorb. The player is rooted and cannot dodge or guard meanwhile.
@export var absorb_commit_ticks := 42
## Most souls one absorb can take.
@export var max_souls_per_absorb := 3
## Health restored per soul value.
@export var heal_per_value := 6.0
## Hard cap on health restored by one absorb.
@export var max_heal_per_absorb := 15.0
