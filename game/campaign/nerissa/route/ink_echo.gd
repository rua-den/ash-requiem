extends Node3D
## Snapshots the original grounded footprint/direction/action once. It never re-aims.
## The player's first echo is harmless; the tower echo strikes along the old soldier's blade.
const RULES := preload("res://game/campaign/nerissa/logic/tide_rules.tres")
var last_action := ""
var recorded := 0
var resolved := 0
var harmful_hits := 0
var last_origin := Vector3.ZERO
var last_target := Vector3.ZERO
var _runner_id := 0
var _life := -1.0
var _rest := 0.0
var _show_damage := false
var _player: Node
const Imprint := preload("res://game/campaign/nerissa/route/imprint_actor.gd")
var soldier := Imprint.new()
var _after := 0.0
var _delay := 1.0
var _last_heading := Vector3.FORWARD
var _heavy := false
var _pool: MeshInstance3D
var _reflection: Node3D


func setup(player: Node) -> void:
	_player = player
	# The old straight soldier's sword remains visible when Kane turns his present blade.
	global_position = Vector3(1.6,0,-4)
	# A shallow lenticular pool and the incomplete, tilted imprint of the old
	# soldier are visible before the first swing. Neither is a combat target.
	var pool := CylinderMesh.new()
	pool.top_radius = 1.85
	pool.bottom_radius = 1.85
	pool.height = 0.035
	_pool = AshGardenShape.instance(pool,AshGardenShape.material(Color("283e49")))
	get_parent().add_child(_pool)
	preload("res://game/campaign/nerissa/art/lake_look.gd").water_imprint(_pool)
	_pool.position = global_position + Vector3.UP*0.025
	_pool.scale.z = 0.76
	add_child(soldier)
	soldier.make(true)
	soldier.rotation.y = -2.6
	# The pool stays in place while the temporary reflection sits under the original footprint.
	_reflection = Node3D.new()
	_reflection.name = "BrokenEchoReflection"
	_reflection.hide()
	_pool.add_sibling(_reflection)
	var body := soldier.find_child("Body", true, false) as MeshInstance3D
	for shard: Vector4 in [Vector4(-0.39, -0.12, 0.17, 0.06), Vector4(0.10, 0.10, 0.14, 0.04),
			Vector4(0.37, -0.16, 0.10, 0.05)]:
		var fragment := AshGardenShape.instance(pool, body.material_override)
		fragment.position = Vector3(shard.x, 0.0, shard.y)
		fragment.scale = Vector3(shard.z, 0.08, shard.w)
		_reflection.add_child(fragment)

func step(delta: float, danger: bool) -> void:
	var ticks := AshGardenClock.ticks(delta)
	_rest = maxf(0.0,_rest - ticks)
	if _after > 0.0:
		_after = maxf(0,_after-ticks)
		soldier.swing(_heavy,lerpf(_strike_fraction(),0.96,1.0-_after/23.0))
		if _after <= 0.0:
			soldier.pose_idle()
			_reflection.hide()
		elif _reflection.visible:
			_reflection.scale = Vector3(_after / 23.0, 1.0, _after / 23.0)
	if _life >= 0.0:
		_life -= ticks
		soldier.swing(_heavy,_strike_fraction()*clampf(1.0-_life/_delay,0,1))
		if _life <= 0.0:
			_resolve()
		return
	var runner: ActionRunner = _player.action_runner
	if runner == null or runner.current_action == null or runner.instance_id == _runner_id:
		return
	_runner_id = runner.instance_id
	if _rest > 0.0:
		return
	var id := String(runner.current_action_id)
	# Only committed attacks, not dodge/movement/the raw key that might be refused.
	if runner.current_action.hit_windows.is_empty():
		return
	var motor: Node3D = _player.motor
	_reflection.hide()
	last_action = id
	recorded += 1
	_heavy = id.contains("heavy") or id.contains("slam")
	_last_heading = Vector3(motor.facing.x,0,motor.facing.z).normalized()
	if _last_heading.is_zero_approx():
		_last_heading = Vector3.FORWARD
	last_origin = Vector3(motor.global_position.x,0,motor.global_position.z)
	last_target = last_origin + _last_heading * RULES.echo_reach
	global_position = last_origin
	rotation.y = AshGardenShape.yaw_of(_last_heading)
	_show_damage = danger and recorded > 1 # first echo is harmless even when first tried at the tower
	_life = RULES.echo_delay * (1.25 if _heavy else 1.0)
	_delay = _life
	soldier.rotation.y = 0.0
	_rest = RULES.echo_cooldown
	soldier.swing(_heavy,0.0)

func _strike_fraction() -> float:
	return 0.48 if _heavy else SuperheroAnimator.SWORD_STRIKE

func _resolve() -> void:
	_life = -1.0
	resolved += 1
	_after = 23.0
	var motor: CharacterBody3D = _player.motor
	var p := motor.global_position - last_origin
	var along := p.dot(_last_heading)
	var side := absf(p.dot(Vector3(-_last_heading.z,0,_last_heading.x)))
	var within_reach := along >= 0.0 and along <= RULES.echo_reach
	if within_reach and side > RULES.echo_radius and motor.is_on_floor():
		_reflection.global_position = Vector3(last_origin.x, _pool.global_position.y + 0.02, last_origin.z)
		_reflection.rotation.y = rotation.y
		_reflection.scale = Vector3.ONE
		_reflection.reset_physics_interpolation()
		_reflection.show()
	if _show_damage and within_reach and side <= RULES.echo_radius and p.y < 2.2:
		var result := String(_player.receive_enemy_attack({"damage": RULES.echo_damage, "attacker_position":last_origin,
			"attacker_id":7500,"attack":"nerissa_echo_"+last_action}))
		if result == "hit":
			harmful_hits += 1

func clear() -> void:
	_show_damage = false
	_life = -1.0
	_reflection.hide()
	hide()
