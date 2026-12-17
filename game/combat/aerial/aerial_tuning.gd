class_name AshAerialTuning
extends Resource
## Every number of the aerial game (launch, hang, juggle limits, slam). Edit aerial_tuning.tres, not defaults.
## Enemies and the player read this; presentation never writes it.

const DEFAULT_PATH := "res://game/combat/aerial/aerial_tuning.tres"

static var _shared: AshAerialTuning

static func shared() -> AshAerialTuning:
	if _shared == null:
		_shared = load(DEFAULT_PATH) as AshAerialTuning
		if _shared == null:
			_shared = AshAerialTuning.new()
	return _shared

@export_group("Enemy air body")
@export var gravity_mps2 := 24.0
@export var fall_speed_max_mps := 35.0
@export var max_height_m := 3.0
## Gravity multiplier while a hit's hang time is running (reduced gravity = suspended).
@export var hang_gravity_scale := 0.12
## Gravity multiplier once the juggle budget is spent (forced fall).
@export var forced_fall_gravity_scale := 1.8
## Minimum downward speed of an air finisher / slam spike (the payload launch y overrides when larger).
@export var spike_min_speed_mps := 12.0
## Horizontal knock speed decay while airborne.
@export var air_knock_decay := 6.0

@export_group("Juggle limits")
## Hang time of the first juggle hit; each following hit multiplies it by hang_decay.
@export var hang_seconds := 0.55
@export var hang_decay := 0.7
@export var hit_pop_mps := 1.2
## Below this hang time the next hit forces the fall.
@export var min_hang_seconds := 0.12
## Hits after the launch; the hit after this many forces a fall.
@export var max_air_hits := 5
@export var max_air_seconds := 3.0

@export_group("Landing")
@export var getup_seconds := 0.6
@export var knockdown_getup_seconds := 1.1
## Launch immunity after the get-up window ends (no launch loops).
@export var relaunch_immunity_seconds := 1.5

@export_group("Player air")
@export var follow_jump_velocity_mps := 9.5
## Window after the launcher hit confirms in which a repeat press (or a held launcher) jumps.
@export var follow_jump_window_seconds := 0.4
## Fresh Jump only, after the same launcher finishes naturally with a victim still airborne.
@export_range(0, 12, 1) var follow_jump_grace_ticks: int = 0
@export var player_hang_gravity_scale := 0.1
@export var player_hang_seconds := 0.45
@export var player_hang_decay := 0.75
@export var player_hit_pop_mps := 1.8
## Air-chain actions per air time; reset on landing.
@export var player_max_air_actions := 6
@export var air_move_speed_mps := 3.0
@export var slam_speed_mps := 26.0
## Speed along the dive line of a committed air Heavy (vertical cleave or 45 degree kick).
@export var dive_speed_mps := 26.0
## Player must be at least this high (m above standing height) for a slam to start.
@export var slam_min_height_m := 0.35

@export_group("Readability")
@export var marker_min_height_m := 0.3
@export var marker_radius_m := 0.6
@export var marker_max_alpha := 0.55
