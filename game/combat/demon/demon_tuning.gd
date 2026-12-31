class_name AshDemonTuning
extends Resource
## Demon Energy gains and the Ultimate that spends it (R02-06). Numbers in demon_tuning.tres, all TEMPORARY.
## Times are simulation ticks (60/s).

const PATH := "res://game/combat/demon/demon_tuning.tres"

@export var max_energy := 100.0
## Energy per Style point of a confirmed hit or an Issen.
@export var energy_per_style_point := 0.18
## Energy per soul that reaches the player. Souls given to a companion pay nothing.
@export var energy_per_soul := 6.0
## A hit pays only while its move is this fresh in the Style history (1 = unused, lower = repeated).
@export var min_novelty := 0.6

@export var startup_ticks := 27
@export var active_ticks := 12
@export var recovery_ticks := 24
## Reach of the strike around the player, walls block it.
@export var radius_m := 4.0
@export var damage := 80.0
## Posture the strike adds to elites and bosses that have posture.
@export var posture_gain := 70.0
@export var knockback_mps := 8.0
@export var hitstun_seconds := 0.8
@export var hitstop_seconds := 0.12

static func shared() -> AshDemonTuning:
	return load(PATH) as AshDemonTuning
