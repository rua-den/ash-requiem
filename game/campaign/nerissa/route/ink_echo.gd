extends Node3D
## Snapshots the original grounded footprint/direction/action once. It never re-aims.
## The player's first echo is harmless; the tower echo strikes along the old soldier's blade.
const RULES := preload("res://game/campaign/nerissa/logic/tide_rules.tres")
const RECOVERY_TICKS := 23.0
const WAKE_CREST_TICKS := 5.0
const WAKE_FOAM_TICKS := 11.0
const WAKE_SURFACE_HEIGHT := 0.028
# Each crest sample holds progress, lateral offset, signed thickness and lifted height in metres
# (progress runs from the commitment to the actual contact).
const LEADING_CREST: Array[Vector4] = [
	Vector4(0.00, 0.00, 0.00, 0.00), Vector4(0.12, 0.14, 0.07, 0.01),
	Vector4(0.27, 0.27, 0.15, 0.035), Vector4(0.41, 0.39, 0.20, 0.09),
	Vector4(0.52, 0.44, 0.12, 0.065), Vector4(0.61, 0.45, 0.22, 0.125),
	Vector4(0.70, 0.41, 0.19, 0.145), Vector4(0.79, 0.29, 0.14, 0.115),
	Vector4(0.89, 0.17, 0.09, 0.06), Vector4(1.00, 0.00, 0.00, 0.00),
]
const TRAILING_CREST: Array[Vector4] = [
	Vector4(0.00, 0.00, 0.00, 0.00), Vector4(0.09, -0.18, -0.07, 0.012),
	Vector4(0.20, -0.36, -0.21, 0.07), Vector4(0.28, -0.45, -0.13, 0.098),
	Vector4(0.41, -0.39, -0.24, 0.073), Vector4(0.50, -0.29, -0.10, 0.05),
	Vector4(0.64, -0.27, -0.15, 0.028), Vector4(0.74, -0.11, -0.06, 0.018),
	Vector4(0.83, -0.08, 0.00, 0.00),
]
# Progress and outer edges of the displaced water below the foam.
const TROUGH: Array[Vector3] = [
	Vector3(0.00, 0.00, 0.00), Vector3(0.12, -0.30, 0.27),
	Vector3(0.29, -0.62, 0.53), Vector3(0.45, -0.58, 0.66),
	Vector3(0.61, -0.39, 0.68), Vector3(0.74, -0.25, 0.55),
	Vector3(0.87, -0.12, 0.33), Vector3(1.00, 0.00, 0.00),
]
const FOAM_SHAPES: Array[Vector4] = [
	Vector4(0.20, -0.59, -0.09, 0.08), Vector4(0.39, -0.65, -0.10, 0.10),
	Vector4(0.52, -0.49, -0.07, 0.07), Vector4(0.52, 0.63, 0.12, 0.09),
	Vector4(0.68, 0.69, 0.10, 0.10), Vector4(0.83, 0.43, 0.07, 0.07),
]
const TROUGH_TINTS: Array[Color] = [
	Color("24434c00"), Color("183940d0"), Color("162e38e8"), Color("25515b00"),
]
const CREST_TINTS: Array[Color] = [
	Color("31586400"), Color("5b8790d9"), Color("c8dfdfed"), Color("7aa5afdf"), Color("41687300"),
]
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
var _wake: MeshInstance3D
var _wake_crest_material: StandardMaterial3D
var _wake_foam_material: StandardMaterial3D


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
	for shard: Vector4 in [Vector4(-1.38, -0.42, 0.17, 0.06), Vector4(0.10, 0.10, 0.14, 0.04),
			Vector4(1.20, 0.19, 0.10, 0.05)]:
		var fragment := AshGardenShape.instance(pool, body.material_override)
		fragment.position = Vector3(shard.x, 0.0, shard.y)
		fragment.scale = Vector3(shard.z, 0.08, shard.w)
		_reflection.add_child(fragment)
	_wake_crest_material = AshGardenShape.material(Color.WHITE)
	_wake_crest_material.vertex_color_use_as_albedo = true
	_wake_crest_material.vertex_color_is_srgb = true
	_wake_foam_material = _wake_crest_material.duplicate() as StandardMaterial3D
	_wake = AshGardenShape.instance(null, null)
	_wake.name = "EchoHitWake"
	_wake.hide()
	_reflection.add_sibling(_wake)
	_player.died.connect(hide_hit_wake)

## An action committed away from the shore is never replayed, not even once it has ended.
func ignore_committed() -> void:
	var runner: ActionRunner = _player.action_runner
	if runner != null:
		_runner_id = runner.instance_id

func step(delta: float, danger: bool) -> void:
	var ticks := AshGardenClock.ticks(delta)
	_rest = maxf(0.0,_rest - ticks)
	if _after > 0.0:
		_after = maxf(0,_after-ticks)
		soldier.swing(_heavy,lerpf(_strike_fraction(),0.96,1.0-_after/RECOVERY_TICKS))
		if _after <= 0.0:
			soldier.pose_idle()
			_reflection.hide()
			hide_hit_wake()
		else:
			var remaining: float = _after / RECOVERY_TICKS
			if _reflection.visible:
				_reflection.scale = Vector3(remaining, 1.0, remaining)
			if _wake.visible:
				_fold_hit_wake()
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
	hide_hit_wake()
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
	_after = RECOVERY_TICKS
	var motor: CharacterBody3D = _player.motor
	var impact: Vector3 = motor.global_position
	var p := impact - last_origin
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
			if not _player.is_dead():
				_show_hit_wake(Vector3(impact.x, last_origin.y, impact.z))

func _show_hit_wake(impact: Vector3) -> void:
	var offset: Vector3 = impact - last_origin
	var span: float = offset.length()
	var overlapping: bool = is_zero_approx(span)
	var direction: Vector3 = _last_heading if overlapping else offset / span
	var rear: float = 0.29 if overlapping else 0.0
	var front: float = -0.37 if overlapping else -span
	var width: float = 1.0 if overlapping else lerpf(0.76, 1.0, clampf(span, 0.0, 1.0))

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_wake_crest_material)
	var previous := PackedVector3Array()
	for sample: Vector3 in TROUGH:
		var z: float = lerpf(rear, front, sample.x)
		var left: float = sample.y * width
		var right: float = sample.z * width
		var row := PackedVector3Array([
			Vector3(left, 0.0, z), Vector3(left * 0.52, 0.0, z),
			Vector3(right * 0.45, 0.0, z), Vector3(right, 0.0, z),
		])
		_wake_strip(surface, previous, row, TROUGH_TINTS)
		previous = row
	_add_crest(surface, LEADING_CREST, rear, front, width)
	_add_crest(surface, TRAILING_CREST, rear, front, width)
	var mesh: ArrayMesh = surface.commit()

	var foam := SurfaceTool.new()
	foam.begin(Mesh.PRIMITIVE_TRIANGLES)
	foam.set_material(_wake_foam_material)
	for flake: Vector4 in FOAM_SHAPES:
		var base := Vector3(flake.y * width, 0.023, lerpf(rear, front, flake.x))
		var tip := Vector3((flake.y + flake.z) * width, 0.028, lerpf(rear, front, flake.x + flake.w))
		var edge := Vector3(flake.y * width, 0.011, lerpf(rear, front, flake.x + flake.w * 0.66))
		_wake_vertex(foam, base, Color("75929b22"))
		_wake_vertex(foam, tip, Color("b8d6d5c8"))
		_wake_vertex(foam, edge, Color("5b848d22"))

	_wake.mesh = foam.commit(mesh)
	_wake.global_position = last_origin + Vector3.UP * WAKE_SURFACE_HEIGHT
	_wake.rotation.y = AshGardenShape.yaw_of(direction)
	_wake.scale = Vector3.ONE
	_wake_crest_material.albedo_color = Color.WHITE
	_wake_foam_material.albedo_color = Color.WHITE
	_wake.reset_physics_interpolation()
	_wake.show()

func _fold_hit_wake() -> void:
	var age: float = RECOVERY_TICKS - _after
	if age >= WAKE_FOAM_TICKS:
		hide_hit_wake()
		return
	# The crest settles vertically. Ground coordinates stay fixed as the isolated foam fades.
	var crest_left: float = 1.0 - smoothstep(0.0, WAKE_CREST_TICKS, age)
	_wake.scale.y = lerpf(0.10, 1.0, crest_left)
	_wake_crest_material.albedo_color.a = crest_left
	_wake_foam_material.albedo_color.a = 1.0 - smoothstep(1.0, WAKE_FOAM_TICKS, age)

func _add_crest(surface: SurfaceTool, profile: Array[Vector4], rear: float, front: float, width: float) -> void:
	var previous := PackedVector3Array()
	for sample: Vector4 in profile:
		var z: float = lerpf(rear, front, sample.x)
		var center: float = sample.y * width
		var thickness: float = sample.z * width
		var height: float = sample.w
		# The pale lip folds toward the inner face and falls into a translucent outer wash.
		var row := PackedVector3Array([
			Vector3(center - thickness, 0.004, z),
			Vector3(center - thickness * 0.59, height * 0.5 + 0.005, z),
			Vector3(center - thickness * 0.31, height + 0.008, z),
			Vector3(center + thickness * 0.18, height * 0.69 + 0.006, z),
			Vector3(center + thickness, 0.004, z),
		])
		_wake_strip(surface, previous, row, CREST_TINTS)
		previous = row

func _wake_strip(surface: SurfaceTool, previous: PackedVector3Array, row: PackedVector3Array, tints: Array[Color]) -> void:
	if previous.is_empty():
		return
	for index in range(row.size() - 1):
		_wake_vertex(surface, previous[index], tints[index])
		_wake_vertex(surface, row[index], tints[index])
		_wake_vertex(surface, row[index + 1], tints[index + 1])
		_wake_vertex(surface, previous[index], tints[index])
		_wake_vertex(surface, row[index + 1], tints[index + 1])
		_wake_vertex(surface, previous[index + 1], tints[index + 1])

func _wake_vertex(surface: SurfaceTool, at: Vector3, tint: Color) -> void:
	surface.set_color(tint)
	surface.add_vertex(at)

func hide_hit_wake() -> void:
	_wake.hide()

func clear() -> void:
	_show_damage = false
	_life = -1.0
	_reflection.hide()
	hide_hit_wake()
	hide()
