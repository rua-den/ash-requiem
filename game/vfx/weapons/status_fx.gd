class_name AshStatusFx
extends Node3D
## Enemy status visuals built from primitives: burn (flickering flames + rising embers), chill
## (frost shell, ice shards, low mist) and the shatter / steam burst. Child of the afflicted enemy.

const AURA_SHADER := preload("res://game/vfx/weapons/weapon_aura.gdshader")
const FLAME_COUNT := 7
const SHARD_COUNT := 6

var height_scale := 1.0
var _burning := false
var _chilled := false
var _flames: Array[MeshInstance3D] = []
var _flame_seed: Array[float] = []
var _shards: Array[MeshInstance3D] = []
var _shell: MeshInstance3D
var _embers: CPUParticles3D
var _mist: CPUParticles3D
var _time := 0.0
var _fire_mat: StandardMaterial3D
var _ice_mat: StandardMaterial3D

func _init() -> void:
	name = "StatusFx"

func _ready() -> void:
	_fire_mat = _unshaded_add(Color(1.0, 0.42, 0.07, 0.6))
	_ice_mat = _unshaded_add(Color(0.42, 0.72, 1.0, 0.4))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.1
	cone.height = 0.42
	cone.radial_segments = 5
	cone.rings = 1
	cone.material = _fire_mat
	for i in FLAME_COUNT:
		var flame := MeshInstance3D.new()
		flame.mesh = cone
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.visible = false
		add_child(flame)
		_flames.append(flame)
		_flame_seed.append(float(i) * 1.7 + 0.3)
	var shard := CylinderMesh.new()
	shard.top_radius = 0.0
	shard.bottom_radius = 0.07
	shard.height = 0.36
	shard.radial_segments = 4
	shard.rings = 1
	shard.material = _ice_mat
	for i in SHARD_COUNT:
		var s := MeshInstance3D.new()
		s.mesh = shard
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.visible = false
		add_child(s)
		_shards.append(s)
	var shell_mesh := SphereMesh.new()
	shell_mesh.radius = 0.62
	shell_mesh.height = 1.5
	shell_mesh.radial_segments = 14
	shell_mesh.rings = 7
	_shell = MeshInstance3D.new()
	_shell.mesh = shell_mesh
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shell_mat := ShaderMaterial.new()
	shell_mat.shader = AURA_SHADER
	shell_mat.set_shader_parameter("color", Color(0.4, 0.7, 1.0, 1.0))
	shell_mat.set_shader_parameter("energy", 0.9)
	shell_mat.set_shader_parameter("base_alpha", 0.05)
	shell_mat.set_shader_parameter("fresnel_power", 2.2)
	shell_mat.set_shader_parameter("noise_scale", 3.5)
	shell_mat.set_shader_parameter("scroll", Vector2(0.05, 0.15))
	_shell.material_override = shell_mat
	_shell.visible = false
	add_child(_shell)
	_embers = _make_particles(Color(1.0, 0.55, 0.12), 0.05, Vector3(0, 1.4, 0), 0.9, 16)
	_embers.gravity = Vector3(0, 1.2, 0)
	_embers.emitting = false
	_mist = _make_particles(Color(0.6, 0.82, 1.0, 0.25), 0.085, Vector3(0, 0.25, 0), 1.2, 10)
	_mist.gravity = Vector3(0, -0.15, 0)
	_mist.emitting = false
	set_process(_burning or _chilled)

func _unshaded_add(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	return m

func _make_particles(color: Color, size: float, pos: Vector3, life: float, amount: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	p.position = pos
	var sm := SphereMesh.new()
	sm.radius = size
	sm.height = size * 2.0
	sm.radial_segments = 6
	sm.rings = 3
	var mat := _unshaded_add(color)
	mat.vertex_color_use_as_albedo = true
	sm.material = mat
	p.mesh = sm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	add_child(p)
	return p

func set_height_scale(value: float) -> void:
	height_scale = value
	scale = Vector3.ONE * value

func set_burning(on: bool) -> void:
	if on == _burning:
		return
	_burning = on
	for flame in _flames:
		flame.visible = on
	if _embers != null:
		_embers.emitting = on
	set_process(_burning or _chilled)

func set_chilled(on: bool) -> void:
	if on == _chilled:
		return
	_chilled = on
	for shard in _shards:
		shard.visible = on
	if _shell != null:
		_shell.visible = on
	if _mist != null:
		_mist.emitting = on
	set_process(_burning or _chilled)

func is_burning() -> bool:
	return _burning

func is_chilled() -> bool:
	return _chilled

func _process(delta: float) -> void:
	_time += delta
	if _burning:
		for i in _flames.size():
			var s: float = _flame_seed[i]
			var flick := 0.65 + 0.35 * sin(_time * 17.0 + s * 3.0) * sin(_time * 9.0 + s)
			var angle := s * 2.4 + _time * 0.8
			var r := 0.32 + 0.08 * sin(_time * 5.0 + s)
			var y := 0.35 + (float(i) / float(FLAME_COUNT)) * 1.25
			_flames[i].position = Vector3(cos(angle) * r, y, sin(angle) * r)
			_flames[i].scale = Vector3(flick, 0.6 + flick * 0.9, flick)
	if _chilled:
		for i in _shards.size():
			var a := float(i) / float(SHARD_COUNT) * TAU + 0.4
			_shards[i].position = Vector3(cos(a) * 0.42, 0.45 + 0.18 * float(i % 3), sin(a) * 0.42)
			_shards[i].rotation = Vector3(sin(a) * 0.5, 0.0, -cos(a) * 0.5)
		_shell.position = Vector3(0.0, 0.9, 0.0)
		_shell.scale = Vector3.ONE * (1.0 + 0.03 * sin(_time * 3.0))

## Steam + ice-shard burst when fire and ice meet on one enemy.
static func shatter_burst(parent: Node, pos: Vector3, scale_factor := 1.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	AshHitSpark.spawn(parent, pos, Vector3.UP, Color(0.7, 0.92, 1.0), int(34.0 * scale_factor), 9.0, 0.09)
	AshHitSpark.spawn(parent, pos, Vector3.UP, Color(1.0, 0.7, 0.3), int(18.0 * scale_factor), 6.0, 0.08)
	var steam := _acquire_steam(int(22.0 * scale_factor))
	parent.add_child(steam)
	steam.global_position = pos
	steam.restart()
	steam.emitting = true

static var _steam_pool: Array = [] # pooled steam puffs (outside the tree), one build per puff ever
static var _steam_pool_closed: bool = false

static func _acquire_steam(amount: int) -> CPUParticles3D:
	while not _steam_pool.is_empty():
		var c: Variant = _steam_pool.pop_back()
		if is_instance_valid(c) and not (c as Node).is_inside_tree():
			(c as CPUParticles3D).amount = amount
			return c
	var steam := CPUParticles3D.new()
	steam.amount = amount
	steam.lifetime = 0.8
	steam.one_shot = true
	steam.explosiveness = 0.85
	steam.local_coords = false
	steam.direction = Vector3.UP
	steam.spread = 70.0
	steam.initial_velocity_min = 0.8
	steam.initial_velocity_max = 2.4
	steam.gravity = Vector3(0, 1.0, 0)
	steam.scale_amount_min = 0.7
	steam.scale_amount_max = 1.8
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	sm.radial_segments = 8
	sm.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.9, 0.95, 1.0, 0.7)
	sm.material = mat
	steam.mesh = sm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.65))
	ramp.set_color(1, Color(0.8, 0.9, 1.0, 0.0))
	steam.color_ramp = ramp
	steam.finished.connect(_recycle_steam.bind(steam), CONNECT_DEFERRED)
	return steam

static func _recycle_steam(steam: Variant) -> void:
	if _steam_pool_closed or not is_instance_valid(steam):
		return
	var puff: CPUParticles3D = steam
	if puff.is_queued_for_deletion() or _steam_pool.has(puff):
		return
	_watch_steam_pool()
	puff.emitting = false
	var p: Node = puff.get_parent()
	if p != null:
		p.remove_child(puff)
	_steam_pool.append(puff)

## Pre-builds `count` steam puffs so the first shatter does not allocate.
static func prewarm_steam(count: int) -> void:
	if _steam_pool_closed:
		return
	_watch_steam_pool()
	# Take them all before returning any, or each acquire hands back the puff just pooled.
	var puffs: Array = []
	for i in count:
		puffs.append(_acquire_steam(22))
	_steam_pool.append_array(puffs)

static func _watch_steam_pool() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and not tree.root.tree_exiting.is_connected(_close_steam_pool):
		tree.root.tree_exiting.connect(_close_steam_pool)

static func _close_steam_pool() -> void:
	_steam_pool_closed = true
	for puff: Variant in _steam_pool:
		if is_instance_valid(puff):
			puff.free()
	_steam_pool.clear()

## Returns every steam puff still under `node` to the pool (used when the hidden warmup holder goes away).
static func reclaim_under(node: Node) -> void:
	for c in node.get_children():
		if c is CPUParticles3D and c.has_signal("finished") and c.lifetime == 0.8 and c.one_shot:
			_recycle_steam(c)
