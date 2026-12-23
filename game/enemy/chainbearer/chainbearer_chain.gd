extends Node3D
## The Chainbearer's chain: a winding around the skull (where the high camera looks), a slack loop between the hands
## and the long lash with its spiked weight, which lies on the floor at rest, is drawn back through the windup and
## crosses the fan on the strike. Links and weight are low primitive meshes (the causeway's chain model has solid block
## links that do not read as a chain at this size). Presentation only: it reads the enemy and writes only its own two
## meshes; their materials join the body's so flash, tint and ash death reach them.

const SHADER := preload("res://game/enemy/models/enemy_model.gdshader")
const LINK_INNER := 0.045
const LINK_OUTER := 0.092
## A round ring drawn out along the chain.
const LINK_SCALE := Vector3(1.0, 1.0, 1.4)
const PITCH := 0.17
const WRAP_LINKS := 22
## The skull's middle above the head bone, and the winding's radius (metres at the look's scale).
const SKULL_LIFT := 0.62
const WRAP_RADIUS := 0.6
const LOOP_LINKS := 7
const LASH_LINKS := 26
const LINK_COLOR := Color(0.6, 0.62, 0.68)
const WEIGHT_COLOR := Color(0.38, 0.38, 0.47)
const RIM := Color(0.75, 0.62, 1.0)
const WEIGHT_RADIUS := 0.17
const SPIKE_RADIUS := 0.29
## Ticks either side of the strike over which the weight crosses the fan.
const SWING_TICKS := 6.0
## Sweep picture: from the right edge of the fan to the left one, this far out, this high.
const SWEEP_DEG := 75.0
const SWEEP_REACH := 3.4
const SWEEP_HEIGHT := 0.3
## Weight at rest and drawn back, in the enemy's own space (-Z ahead, +X right).
const REST_AT := Vector3(1.25, 0.2, -0.95)
## Where the slack lash first touches the floor at rest.
const REST_DROP := Vector3(0.55, 0.07, 0.05)
const DRAWN_AT := Vector3(1.55, 0.55, 0.35)
const FOLLOW := 16.0

static var _link_mesh: TorusMesh
static var _weight_mesh: ArrayMesh

var links := MultiMeshInstance3D.new()
var weight := MeshInstance3D.new()
var _enemy: AshGrunt
var _weight_at := REST_AT
var _count := 0
var _clock := 0.0

func setup(enemy: AshGrunt, tinted: Array, all: Array) -> void:
	_enemy = enemy
	if _link_mesh == null:
		_link_mesh = TorusMesh.new()
		_link_mesh.inner_radius = LINK_INNER
		_link_mesh.outer_radius = LINK_OUTER
		_link_mesh.rings = 8
		_link_mesh.ring_segments = 5
		_weight_mesh = _spiked_weight()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = _link_mesh
	multi.instance_count = WRAP_LINKS + LOOP_LINKS + LASH_LINKS
	links.name = "Links"
	links.multimesh = multi
	links.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(10, 10, 10))
	weight.name = "Weight"
	weight.mesh = _weight_mesh
	for pair: Array in [[links, LINK_COLOR], [weight, WEIGHT_COLOR]]:
		var node := pair[0] as GeometryInstance3D
		var color := pair[1] as Color
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter(&"albedo", color)
		material.set_shader_parameter(&"rest_albedo", color)
		material.set_shader_parameter(&"rim_color", Vector3(RIM.r, RIM.g, RIM.b))
		material.set_shader_parameter(&"rim_strength", 0.5)
		material.set_shader_parameter(&"roughness", 0.45)
		material.set_shader_parameter(&"metallic", 0.55)
		node.material_override = material
		tinted.append({"mat": material, "base": color})
		all.append(material)
		add_child(node)

## Lies slack at rest again (a pooled body is about to be reused).
func reset() -> void:
	_weight_at = REST_AT
	_clock = 0.0

## Posed on the physics tick, like the clips it hangs from, so physics interpolation smooths both.
func _physics_process(delta: float) -> void:
	if _enemy == null or not is_instance_valid(_enemy) or not _enemy.is_visible_in_tree():
		return
	if not _enemy.is_dead() and _enemy.receiver != null and _enemy.receiver.is_feedback_held():
		return # the chain freezes with the body
	_clock += delta
	var skeleton := _enemy.model.skeleton if _enemy.model != null else null
	if skeleton == null:
		return
	var right := _bone(skeleton, "handslot.r")
	var left := _bone(skeleton, "handslot.l")
	var floor_y := -_enemy.air_height()
	_move_weight(delta, floor_y)
	_count = 0
	_wrap(skeleton)
	_drape(left, right, 0.5, LOOP_LINKS, floor_y)
	if _slack():
		var drop := REST_DROP + Vector3.UP * floor_y
		_drape(right, drop, 0.05, ceili(right.distance_to(drop) / PITCH), floor_y)
		_drape(drop, _weight_at, 0.0, mini(ceili(drop.distance_to(_weight_at) / PITCH), LASH_LINKS), floor_y)
	else:
		var span := right.distance_to(_weight_at)
		_drape(right, _weight_at, clampf(1.1 - span * 0.45, 0.0, 0.8), mini(ceili(span / PITCH) + 1, LASH_LINKS), floor_y)
	links.multimesh.visible_instance_count = _count
	weight.position = _weight_at
	weight.rotation = Vector3(_weight_at.z * 2.0, 0.0, -_weight_at.x * 2.0)

## Nothing is pulling on the lash, so part of it lies on the floor.
func _slack() -> bool:
	return _enemy.state in [AshGrunt.State.APPROACH, AshGrunt.State.CIRCLE, AshGrunt.State.CLOSE, AshGrunt.State.STAGGER,
		AshGrunt.State.HITSTUN, AshGrunt.State.DEAD, AshGrunt.State.GETUP]

func _move_weight(delta: float, floor_y: float) -> void:
	var goal := REST_AT + Vector3.UP * floor_y
	var exact := false
	var chainbearer := _enemy as AshChainbearer
	var past := chainbearer.ticks_past_strike()
	match _enemy.state:
		AshGrunt.State.WINDUP:
			if past < -SWING_TICKS:
				var warn: float = chainbearer.last_windup_seconds * AshGardenClock.PER_SECOND - SWING_TICKS
				var drawn := clampf((past + SWING_TICKS + warn) / (warn * 0.6), 0.0, 1.0)
				var turn := past * 0.42
				goal = REST_AT.lerp(DRAWN_AT, drawn) + Vector3(0.0, sin(turn), cos(turn)) * 0.25 * drawn
			else:
				goal = _swing(past)
				exact = true
		AshGrunt.State.ACTIVE:
			goal = _swing(past)
			exact = true
		AshGrunt.State.RECOVERY:
			# Lies where it ended, then is dragged back.
			var back := clampf((past / AshGardenClock.PER_SECOND - 0.45) / 0.6, 0.0, 1.0)
			goal = _swing(SWING_TICKS).lerp(REST_AT, back)
			goal.y = lerpf(0.16, REST_AT.y, back)
			exact = back <= 0.0 and past > SWING_TICKS * 2.0
		AshGrunt.State.AIRBORNE, AshGrunt.State.HITSTUN, AshGrunt.State.STAGGER, AshGrunt.State.DEAD:
			goal = Vector3(0.7, 0.16 + floor_y, 0.2)
	_weight_at = goal if exact else _weight_at.lerp(goal, 1.0 - exp(-FOLLOW * delta))
	_weight_at.y = maxf(_weight_at.y, floor_y + 0.16)

func _swing(ticks_past: float) -> Vector3:
	var s := clampf((ticks_past + SWING_TICKS) / (SWING_TICKS * 2.0), 0.0, 1.0)
	var at := AshGardenShape.point_on(lerpf(2.0, SWEEP_REACH, minf(s * 2.0, 1.0)), lerpf(SWEEP_DEG, -SWEEP_DEG, s))
	return at + Vector3.UP * SWEEP_HEIGHT

func _bone(skeleton: Skeleton3D, bone: String) -> Vector3:
	var index := skeleton.find_bone(bone)
	var world := skeleton.global_transform * skeleton.get_bone_global_pose(index).origin
	return global_transform.affine_inverse() * world

## A slanted winding around the skull, moving with the head.
func _wrap(skeleton: Skeleton3D) -> void:
	var head := global_transform.affine_inverse() * skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("head"))
	var turn := head.basis.orthonormalized()
	var centre := head.origin + turn.y * SKULL_LIFT
	var across := (turn.x + turn.y * 0.3).normalized()
	var ahead := (turn.z + turn.y * 0.55).normalized() # the front rides on the brow, clear of the eyes
	var previous := centre + across * WRAP_RADIUS
	for i in range(1, WRAP_LINKS + 1):
		var angle := TAU * float(i) / float(WRAP_LINKS)
		var point := centre + (across * cos(angle) + ahead * sin(angle)) * WRAP_RADIUS
		_place((previous + point) * 0.5, point - previous)
		previous = point

## `count` links along a hanging curve from `from` to `to` that drops `sag` metres at its middle, never under the floor.
func _drape(from: Vector3, to: Vector3, sag: float, count: int, floor_y: float) -> void:
	var control := (from + to) * 0.5 + Vector3.DOWN * sag * 2.0
	var previous := from
	for i in range(1, count + 1):
		var t := float(i) / float(count)
		var point := from.lerp(control, t).lerp(control.lerp(to, t), t)
		point.y = maxf(point.y, floor_y + 0.07)
		_place((previous + point) * 0.5, point - previous)
		previous = point

func _place(at: Vector3, along: Vector3) -> void:
	if _count >= links.multimesh.instance_count:
		return
	var forward := along.normalized() if along.length_squared() > 0.000001 else Vector3.FORWARD
	var up := Vector3.UP if absf(forward.y) < 0.95 else Vector3.RIGHT
	var basis := Basis.looking_at(forward, up)
	if _count % 2 == 1:
		basis = basis * Basis(Vector3.BACK, PI * 0.5) # neighbouring rings cross
	links.multimesh.set_instance_transform(_count, Transform3D(basis * Basis.from_scale(LINK_SCALE), at))
	_count += 1

## A twenty-sided iron lump with a point on every face.
static func _spiked_weight() -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = WEIGHT_RADIUS
	sphere.height = WEIGHT_RADIUS * 2.0
	sphere.radial_segments = 6
	sphere.rings = 3
	var arrays := sphere.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in range(0, indices.size(), 3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i + 1]]
		var c := vertices[indices[i + 2]]
		if (b - a).cross(c - a).length_squared() < 0.000001:
			continue
		var tip := (a + b + c).normalized() * SPIKE_RADIUS
		for edge: Array in [[a, b], [b, c], [c, a]]:
			for vertex: Vector3 in [edge[0], edge[1], tip]:
				st.set_uv(Vector2.ZERO)
				st.add_vertex(vertex)
	st.generate_normals()
	return st.commit()
