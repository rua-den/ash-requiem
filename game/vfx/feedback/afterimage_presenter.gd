class_name AshAfterimagePresenter
extends Node
## Presentation only: ember-tinted ghost copies of the character plus an ash streak on every dodge and dash attack.
## Polls the player's state label each physics tick (no combat writes). Ghosts are a fixed pool built once:
## a duplicate of the live Skeleton3D (skinned meshes only) whose bone pose is copied at spawn, so no per-frame
## allocation. Falls back to a capsule silhouette when the character has no skeleton.
## Usage: add as a child and call bind(player).

const TUNING_PATH := "res://game/vfx/feedback/afterimage_tuning.tres"
const DASH_LABEL := "attack:dash_attack"

class Ghost extends Node3D:
	var mats: Array[StandardMaterial3D] = []
	var skeleton: Skeleton3D
	var age := 0.0
	var active := false

var tuning: AshAfterimageTuning
var player: Node3D
var ghosts: Array[Ghost] = []
## Ghosts currently visible (read by tests).
var active_count := 0
## Total ghosts spawned since bind (read by tests).
var spawned_total := 0
var _source: Skeleton3D
var _streak: CPUParticles3D
var _tick := 0
var _prev_active := false
var _left := 0
var _next_tick := 0

func _init() -> void:
	tuning = load(TUNING_PATH) as AshAfterimageTuning
	if tuning == null:
		tuning = AshAfterimageTuning.new()

func bind(p_player: Node3D) -> void:
	player = p_player
	_streak = _make_streak()
	add_child(_streak)

## Pure-presentation trigger, also callable directly by tests.
func start_trail() -> void:
	_left = tuning.ghost_count
	_next_tick = _tick
	_emit_streak()

func _physics_process(_delta: float) -> void:
	_tick += 1
	if player == null or not is_instance_valid(player):
		return
	var label := String(player.call("get_state_label")) if player.has_method("get_state_label") else ""
	var moving := label == "dodge" or label == DASH_LABEL
	if moving and not _prev_active:
		start_trail()
	_prev_active = moving
	if _left > 0 and moving and _tick >= _next_tick:
		_spawn_ghost()
		_left -= 1
		_next_tick = _tick + maxi(tuning.spawn_interval_ticks, 1)
	elif _left > 0 and not moving:
		_left = 0

func _process(delta: float) -> void:
	if active_count == 0:
		return
	var life := maxf(tuning.ghost_seconds, 0.01)
	for ghost in ghosts:
		if not ghost.active:
			continue
		ghost.age += delta
		if ghost.age >= life:
			ghost.active = false
			ghost.visible = false
			active_count -= 1
			continue
		var a := tuning.start_alpha * (1.0 - ghost.age / life)
		for mat in ghost.mats:
			mat.albedo_color.a = a

func _spawn_ghost() -> void:
	_ensure_pool()
	var ghost: Ghost = null
	for g in ghosts:
		if not g.active:
			ghost = g
			break
	if ghost == null:
		return  # pool exhausted: skip rather than allocate
	_snapshot(ghost)
	ghost.age = 0.0
	ghost.active = true
	ghost.visible = true
	active_count += 1
	spawned_total += 1
	for mat in ghost.mats:
		mat.albedo_color = Color(tuning.tint.r, tuning.tint.g, tuning.tint.b, tuning.start_alpha)

func _snapshot(ghost: Ghost) -> void:
	if ghost.skeleton != null and is_instance_valid(_source):
		ghost.global_transform = _source.global_transform
		for i in _source.get_bone_count():
			ghost.skeleton.set_bone_pose_position(i, _source.get_bone_pose_position(i))
			ghost.skeleton.set_bone_pose_rotation(i, _source.get_bone_pose_rotation(i))
			ghost.skeleton.set_bone_pose_scale(i, _source.get_bone_pose_scale(i))
	else:
		ghost.global_transform = player.global_transform

func _ensure_pool() -> void:
	var skeleton := _find_skeleton()
	if not ghosts.is_empty() and skeleton == _source:
		return
	for g in ghosts:
		g.queue_free()
	ghosts.clear()
	active_count = 0
	_source = skeleton
	for i in tuning.ghost_count:
		var ghost := _build_ghost(skeleton)
		ghost.visible = false
		add_child(ghost)
		ghosts.append(ghost)

func _find_skeleton() -> Skeleton3D:
	if player == null:
		return null
	for s in player.find_children("*", "Skeleton3D", true, false):
		return s as Skeleton3D
	return null

func _build_ghost(skeleton: Skeleton3D) -> Ghost:
	var ghost := Ghost.new()
	if skeleton == null:
		var mi := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.35
		capsule.height = 1.8
		mi.mesh = capsule
		_skin(ghost, mi)
		ghost.add_child(mi)
		return ghost
	var copy := skeleton.duplicate() as Skeleton3D
	ghost.add_child(copy)
	# The ghost root takes the source's global transform at spawn; a leftover local offset on the copy
	# (rig lunge, model offset) would be applied twice and park the ghost away from the player.
	copy.transform = Transform3D.IDENTITY
	ghost.skeleton = copy
	for child in copy.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).visible:
			_skin(ghost, child as MeshInstance3D)
		else:
			copy.remove_child(child)
			child.free()
	return ghost

func _skin(ghost: Ghost, mi: MeshInstance3D) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(tuning.tint.r, tuning.tint.g, tuning.tint.b, tuning.start_alpha)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.mats.append(mat)

func _make_streak() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.8
	p.amount = tuning.streak_amount
	p.lifetime = tuning.streak_seconds
	p.local_coords = false
	p.spread = 25.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, 0.6, 0)
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.55, 0.2, 0.9))
	ramp.set_color(1, Color(0.25, 0.2, 0.2, 0.0))
	p.color_ramp = ramp
	var mesh := SphereMesh.new()
	mesh.radius = 0.06
	mesh.height = 0.12
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	p.mesh = mesh
	return p

func _emit_streak() -> void:
	if _streak == null or player == null:
		return
	var motor := player.get_node_or_null("Motor") as Node3D
	var body: Node3D = motor if motor != null else player
	var back := body.global_transform.basis.z  # the player faces -Z
	var v: Variant = body.get("velocity")
	if v is Vector3 and Vector2((v as Vector3).x, (v as Vector3).z).length() > 0.1:
		back = Vector3(-(v as Vector3).x, 0.0, -(v as Vector3).z).normalized()
	_streak.global_position = body.global_position + Vector3(0, 0.9, 0)
	_streak.direction = back
	_streak.restart()
	_streak.emitting = true
