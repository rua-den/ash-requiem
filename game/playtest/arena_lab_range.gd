extends RefCounted
## The deliberate Enter Lab roster. The authored challenge, tutorial and legacy Training do not use this controller.

const LINEUP := {
	&"grunt": Vector3(-3.0, 0.0, -4.5),
	&"caster": Vector3(0.0, 0.0, -4.5),
	&"elite": Vector3(3.0, 0.0, -4.5),
}
const RESPAWN_SECONDS := 2.0

var _arena: Node
var _roster: Dictionary[StringName, Node] = {}
var _remaining: Dictionary[StringName, float] = {}

func _init(arena: Node) -> void:
	_arena = arena

func start() -> void:
	for kind: StringName in LINEUP:
		_spawn(kind)

func advance(delta: float) -> void:
	for kind: StringName in LINEUP:
		var enemy: Node = _roster.get(kind)
		if is_instance_valid(enemy) and _arena.grunts.has(enemy):
			continue
		var left := float(_remaining.get(kind, RESPAWN_SECONDS)) - delta
		if left <= 0.0:
			_spawn(kind)
		else:
			_remaining[kind] = left

func _spawn(kind: StringName) -> void:
	var enemy: Node = _arena.spawn_enemy(kind, LINEUP[kind])
	if enemy is AshGrunt:
		(enemy as AshGrunt).practice_dummy = true
	elif enemy is AshCaster:
		(enemy as AshCaster).practice_stationary = true
	_roster[kind] = enemy
	_remaining.erase(kind)
