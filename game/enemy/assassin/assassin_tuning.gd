class_name AshAssassinTuning
extends AshGruntTuning
## Tuning for the assassin. Edit assassin_tuning.tres, not the script defaults. The inherited grunt fields that the
## assassin reads (windup, cue, active, recovery, damage, approach speed, ...) are set there too.

@export var max_health := 40.0
## Distance at which the straight approach turns into the flanking orbit.
@export var flank_engage_range := 4.5
@export var flank_radius := 2.8
@export var flank_speed := 4.2
## Where around the player it wants to strike from, in degrees away from the player's facing.
@export var flank_angle_degrees := 105.0
@export var flank_tolerance_degrees := 25.0
## Strike anyway after orbiting this long, so a player who keeps turning is still attacked.
@export var flank_timeout := 1.6
@export var lunge_start_range := 3.2
## The heading stops following the player this long before the strike.
@export var lock_seconds := 0.3
@export var lunge_speed := 14.0
@export var lunge_distance := 4.5
@export var lunge_half_width := 0.6
## How far ahead of the body the blade reaches.
@export var lunge_reach := 1.0
@export var strike_height := 2.0
@export var retreat_speed := 4.4
@export var retreat_distance := 5.0
@export var retreat_seconds := 1.4
## Look while the windup cue or the strike is lit (presentation only). Low tint and glow keep the silhouette dark;
## the rim draws the cue around it.
@export var cue_color := Color(1.0, 0.8, 0.28)
@export_range(0.0, 1.0) var cue_tint_weight := 0.03
@export var cue_glow_energy := 0.05
@export var cue_rim_strength := 1.6
@export var cue_rim_power := 2.8
