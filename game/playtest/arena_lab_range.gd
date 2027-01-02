extends RefCounted
## The deliberate Enter Lab roster. The authored challenge, tutorial and legacy Training do not use this controller.

const LINEUP := {
	&"grunt": Vector3(-3.0, 0.0, -4.5),
	&"caster": Vector3(0.0, 0.0, -4.5),
	&"elite": Vector3(3.0, 0.0, -4.5),
	&"lancer": Vector3(-7.5, 0.0, 1.0),
	&"burster": Vector3(7.5, 0.0, 1.0),
}
## These two must act to be worth practising, but only once the player walks up to their station (or hits them from
## afar), so they never interrupt practice on the other three.
const WAKING: Array[StringName] = [&"lancer", &"burster"]
const WAKE_RADIUS := 4.0
## A player this close to another kind's station has gone to practise there: a woken one goes home, a waiting one waits.
const BUSY_RADIUS := 3.5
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
			if kind in WAKING:
				_wake(enemy as AshGrunt, kind)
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
	_arena.hud.bind_lab_hint_source(enemy)
	_roster[kind] = enemy
	_remaining.erase(kind)

func _wake(enemy: AshGrunt, kind: StringName) -> void:
	var motor := _arena.player.get_node_or_null("Motor") as Node3D
	if motor == null:
		return
	if _practising_elsewhere(motor.global_position, kind):
		# Never mid-attack or mid-juggle: what the player is looking at finishes first.
		if not enemy.practice_dummy and enemy.state in [AshGrunt.State.APPROACH, AshGrunt.State.CIRCLE, AshGrunt.State.CLOSE, AshGrunt.State.RECOVERY]:
			_arena.despawn_enemy(enemy)
			_spawn(kind)
		return
	if not enemy.practice_dummy:
		return
	var offset := motor.global_position - LINEUP[kind] as Vector3
	if Vector2(offset.x, offset.z).length() <= WAKE_RADIUS or enemy.receiver.hit_count > 0:
		enemy.practice_dummy = false

func _practising_elsewhere(at: Vector3, kind: StringName) -> bool:
	for other: StringName in LINEUP:
		var offset: Vector3 = at - LINEUP[other]
		if other != kind and Vector2(offset.x, offset.z).length() <= BUSY_RADIUS:
			return true
	return false
