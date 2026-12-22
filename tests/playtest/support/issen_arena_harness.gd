extends SmokeBase
## Real Combat Lab arena (Training, no wave scheduling) with the stock player, camera and enemies, for the
## Issen batteries. Keys go through the player's own collector.

const ARENA := preload("res://game/playtest/playtest_arena.tscn")

var _arena: Node3D
var _player: Node3D


func _open_arena(weapon: StringName, seed_value: int) -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = seed_value
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false
	seed(seed_value)
	Engine.time_scale = 1.0
	_arena = ARENA.instantiate() as Node3D
	root.add_child(_arena)
	current_scene = _arena
	_arena.set_physics_process(false)  # no waves; actors, input and projectiles keep running
	_player = _arena.get("player") as Node3D
	input_target = _player
	_check(bool(_player.call("set_loadout", WeaponRegistry.build_loadout([weapon]))) and _player.active_weapon().id == weapon,
		"arena equips %s" % weapon)
	await _frames(12)


func _close_arena() -> void:
	input_target = null
	_arena.queue_free()
	for i in 3:
		await process_frame
	Engine.time_scale = 1.0


func _place_player(at: Vector3, facing: Vector3 = Vector3.FORWARD) -> void:
	_player.motor.global_position = Vector3(at.x, _player.motor.global_position.y, at.z)
	_player.motor.velocity = Vector3.ZERO
	_player.motor.facing = facing
	_player.motor.reset_physics_interpolation()


## Flat offset from the player to a node.
func _offset(node: Node3D) -> Vector3:
	var off: Vector3 = node.global_position - _player.motor.global_position
	return Vector3(off.x, 0.0, off.z)
