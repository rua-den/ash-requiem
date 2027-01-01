extends Node3D
## One pillar-crossing pair of the chapter's stone hands (boss/pairs.gd) as a leg hazard: timing, damage and
## footprint are the chapter's own. While stopped the six palms stay resting over the banks.

const Hands := preload("res://game/campaign/azrakar/boss/pairs.gd")
const Look := preload("res://game/campaign/azrakar/art/slope_road_look.gd")
const DUST := Color("#6e6258")

## Ticks of rest added before the first descent, so two fields do not strike together.
var offset_ticks := 0
var hands := Hands.new()
var _origin := Vector3.ZERO
var _strikes := 0

func configure(player: Node, origin: Vector3, seed_value: int) -> void:
	_origin = origin
	add_child(hands)
	hands.build(player, seed_value)
	for k: int in 2:
		var line := Hands.pillar_print(origin, k)
		Look.palm_print(self, line[0], line[1], Hands.PRINT_HALF, -1.0 if k == 0 else 1.0)
	stop()

func start_live() -> void:
	hands.zone(Hands.Kind.PILLARS, _origin)
	hands.time = -offset_ticks
	_strikes = hands.strikes
	set_physics_process(true)

func stop() -> void:
	set_physics_process(false)
	hands.zone(Hands.Kind.REST, _origin)
	hands.show()

func _physics_process(delta: float) -> void:
	hands.advance(delta)
	if hands.strikes == _strikes:
		return
	_strikes = hands.strikes
	for k: int in 2:
		for point: Vector3 in Hands.pillar_print(_origin, k):
			AshHitSpark.spawn(self, point + Vector3.UP * 0.15, Vector3.UP, DUST, 6, 2.6, 0.08)
