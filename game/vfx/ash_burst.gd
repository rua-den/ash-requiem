class_name AshBurst
extends Node3D
## Death effect: grey ash flakes and ember sparks drift upward while a scorched ember mark glows
## on the floor. Pooled and pre-built (see AshVfxWarmup) so a kill allocates nothing.

const LIFETIME := 2.0
const MARK_SIZE := 1.9
const ASH_SHADER := preload("res://game/vfx/shaders/ash_mark.gdshader")

static var _pool: Array = []
static var _pool_closed: bool = false
static var _ash_mesh: QuadMesh
static var _ember_mesh: QuadMesh
static var _mark_mesh: QuadMesh
static var _ash_ramp: Gradient
static var _ember_ramp: Gradient

var _ash: CPUParticles3D
var _ember: CPUParticles3D
var _mark: MeshInstance3D
var _mark_mat: ShaderMaterial
var _age := 0.0
var _pooled := false

static func _build_shared() -> void:
	if _ash_mesh != null:
		return
	_ash_mesh = QuadMesh.new()
	_ash_mesh.size = Vector2(0.16, 0.16)
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.vertex_color_use_as_albedo = true
	am.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	am.billboard_keep_scale = true
	_ash_mesh.material = am
	_ash_ramp = Gradient.new()
	_ash_ramp.set_color(0, Color(0.46, 0.45, 0.44, 0.95))
	_ash_ramp.set_color(1, Color(0.22, 0.21, 0.2, 0.0))
	_ember_mesh = QuadMesh.new()
	_ember_mesh.size = Vector2(0.09, 0.09)
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	em.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	em.vertex_color_use_as_albedo = true
	em.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	em.billboard_keep_scale = true
	_ember_mesh.material = em
	_ember_ramp = Gradient.new()
	_ember_ramp.set_color(0, Color(1.0, 0.8, 0.35, 1.0))
	_ember_ramp.set_color(1, Color(0.9, 0.15, 0.02, 0.0))
	_mark_mesh = QuadMesh.new()
	_mark_mesh.size = Vector2(MARK_SIZE, MARK_SIZE)
	_mark_mesh.orientation = PlaneMesh.FACE_Y

static func _make() -> AshBurst:
	_build_shared()
	var b := AshBurst.new()
	b.name = "AshBurst"
	b._pooled = true
	b._ash = CPUParticles3D.new()
	b._ash.emitting = false
	b._ash.amount = 44
	b._ash.lifetime = 1.1
	b._ash.one_shot = true
	b._ash.explosiveness = 0.0
	b._ash.randomness = 0.6
	b._ash.local_coords = false
	b._ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	b._ash.emission_box_extents = Vector3(0.38, 0.7, 0.32)
	b._ash.direction = Vector3.UP
	b._ash.spread = 70.0
	b._ash.initial_velocity_min = 0.2
	b._ash.initial_velocity_max = 0.9
	b._ash.gravity = Vector3(0.5, 0.35, 0.15)
	b._ash.damping_min = 0.4
	b._ash.damping_max = 1.0
	b._ash.angle_min = 0.0
	b._ash.angle_max = 360.0
	b._ash.scale_amount_min = 0.5
	b._ash.scale_amount_max = 1.7
	b._ash.mesh = _ash_mesh
	b._ash.color_ramp = _ash_ramp
	b.add_child(b._ash)
	b._ash.position = Vector3(0, 0.9, 0)
	b._ember = CPUParticles3D.new()
	b._ember.emitting = false
	b._ember.amount = 28
	b._ember.lifetime = 1.1
	b._ember.one_shot = true
	b._ember.explosiveness = 0.15
	b._ember.randomness = 0.7
	b._ember.local_coords = false
	b._ember.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	b._ember.emission_box_extents = Vector3(0.35, 0.65, 0.3)
	b._ember.direction = Vector3.UP
	b._ember.spread = 55.0
	b._ember.initial_velocity_min = 0.4
	b._ember.initial_velocity_max = 1.5
	b._ember.gravity = Vector3(0.2, 1.8, 0.0)
	b._ember.scale_amount_min = 0.5
	b._ember.scale_amount_max = 1.5
	b._ember.mesh = _ember_mesh
	b._ember.color_ramp = _ember_ramp
	b.add_child(b._ember)
	b._ember.position = Vector3(0, 0.9, 0)
	b._mark = MeshInstance3D.new()
	b._mark.mesh = _mark_mesh
	b._mark_mat = ShaderMaterial.new()
	b._mark_mat.shader = ASH_SHADER
	b._mark.material_override = b._mark_mat
	b._mark.position = Vector3(0, 0.03, 0)
	b._mark.visible = false
	b.add_child(b._mark)
	b.set_process(false)
	return b

static func prewarm(count: int) -> void:
	if _pool_closed:
		return
	_watch_pool()
	for i in count:
		_pool.append(_make())

static func spawn(parent: Node, pos: Vector3) -> AshBurst:
	if parent == null or not is_instance_valid(parent):
		return null
	var b: AshBurst = null
	while not _pool.is_empty():
		var c: Variant = _pool.pop_back()
		if is_instance_valid(c) and not (c as Node).is_inside_tree():
			b = c
			break
	if b == null:
		b = _make()
	b._pooled = false
	b._age = 0.0
	b._ash.emitting = false
	b._ember.emitting = false
	b._mark_mat.set_shader_parameter("fade", 1.0)
	b._mark_mat.set_shader_parameter("time_offset", randf() * 50.0)
	b._mark.rotation.y = randf() * TAU
	parent.add_child(b)
	b.global_position = pos
	b._ash.restart()
	b._ash.emitting = true
	b._ember.restart()
	b._ember.emitting = true
	b._mark.visible = true
	b.set_process(true)
	return b

func _process(delta: float) -> void:
	_age += delta
	var k := clampf(_age / LIFETIME, 0.0, 1.0)
	_mark_mat.set_shader_parameter("fade", 1.0 - k * k)
	if _age >= LIFETIME:
		recycle()

func recycle() -> void:
	if _pooled or _pool_closed or is_queued_for_deletion():
		return
	_watch_pool()
	_pooled = true
	set_process(false)
	_ash.emitting = false
	_ember.emitting = false
	_mark.visible = false
	var p := get_parent()
	if p != null:
		p.remove_child(self)
	_pool.append(self)

static func _watch_pool() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and not tree.root.tree_exiting.is_connected(_close_pool):
		tree.root.tree_exiting.connect(_close_pool)

static func _close_pool() -> void:
	_pool_closed = true
	for burst: Variant in _pool:
		if is_instance_valid(burst):
			burst.free()
	_pool.clear()
	_ash_mesh = null
	_ember_mesh = null
	_mark_mesh = null
	_ash_ramp = null
	_ember_ramp = null

static func reclaim_under(node: Node) -> void:
	for c in node.get_children():
		if c is AshBurst:
			(c as AshBurst).recycle()
