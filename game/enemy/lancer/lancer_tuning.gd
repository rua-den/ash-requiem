class_name AshLancerTuning
extends AshGruntTuning
## Tuning for the lancer. Edit lancer_tuning.tres, not the script defaults. The inherited grunt fields that the lancer
## reads (windup, cue, active, recovery, damage, speeds, ...) are set there too.

@export var max_health := 60.0
## Distance it likes to stand at while it waits for its turn.
@export var hold_range := 3.6
## It starts a thrust from this distance or closer...
@export var thrust_start_range := 2.9
## ...but never with the player nearer than this: it backs away instead.
@export var crowd_range := 2.2
## Start of the lane, measured from the body: a player hugging it is inside the spear head and is not hit.
@export var lane_near := 1.2
## End of the lane. Long enough that walking straight back does not escape a thrust.
@export var lane_reach := 6.2
@export var lane_half_width := 0.55
## The heading stops following the player this long before the strike.
@export var lock_seconds := 0.35
@export var strike_height := 2.0
## One back-pedal burst, slower than the player, then it has to stand for `retreat_rest_seconds`.
@export var retreat_speed := 3.2
@export var retreat_seconds := 0.7
@export var retreat_rest_seconds := 1.5
