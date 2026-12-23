class_name AshChainbearerTuning
extends AshGruntTuning
## Tuning for the Chainbearer. Edit chainbearer_tuning.tres, not the script defaults. The sweep itself (radii, angle,
## damage, warning) is `arc`. The inherited grunt fields that it reads (speeds, cue, active, recovery, hitstun, ...)
## are set in the .tres too; windup_seconds and attack_damage are not read, the arc owns both.

@export var arc: AshGardenLowArcDef
@export var max_health := 60.0
## The first sweep of each life starts even when crowded and is not stopped by light hits, so the fight shows it.
@export var first_sweep_forced := true
## Distance it likes to stand at while it waits for its turn.
@export var hold_range := 3.0
## It starts a sweep from this distance or closer: near enough that stepping in works and stepping back does not...
@export var sweep_start_range := 2.4
## ...but never with the player nearer than this: it backs away instead.
@export var crowd_range := 1.9
## It does not start a sweep at a player standing this far above or below its own floor.
@export var strike_height := 1.0
## One back-pedal burst, slower than the player, then it has to stand for `retreat_rest_seconds`.
@export var retreat_speed := 2.4
@export var retreat_seconds := 0.6
@export var retreat_rest_seconds := 1.8
