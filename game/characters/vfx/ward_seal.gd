class_name AshWardSeal
extends Node3D
## Ofuda ward: a ring of paper seals on the ground. Self-times in physics ticks, fades with a
## blink warning before it ends. Purely visual; the kit applies the slow.

signal expired

const GOLD := Color(1.0, 0.78, 0.35)
const CRIMSON := Color(0.95, 0.16, 0.14)
const PAPER := Color(0.96, 0.92, 0.84)
const CAST_SECONDS := 0.4
const FADE_SECONDS := 0.7

var radius := 3.2
var duration := 6.0
var remaining := 6.0
var _age := 0.0
var _glow: Node3D
var _spin_a: Node3D
var _spin_b: Node3D
var _tags: Node3D
var _mats: Array[StandardMaterial3D] = []
var _base_alpha: Array[float] = []
var _flash: MeshInstance3D
var _motes: CPUParticles3D

static func spawn(parent: Node, ground_pos: Vector3, p_radius: float, p_duration: float) -> AshWardSeal:
	var ward := AshWardSeal.new()
	ward.radius = p_radius
	ward.duration = p_duration
	ward.remaining = p_duration
	parent.add_child(ward)
	ward.global_position = ground_pos
	return ward

func extend(seconds: float) -> void:
	remaining += seconds
	duration += seconds

func contains_flat(pos: Vector3) -> bool:
	return Vector2(pos.x - global_position.x, pos.z - global_position.z).length() <= radius

func _mat(color: Color, alpha: float, additive := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mats.append(m)
	_base_alpha.append(alpha)
	return m

func _add(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _ready() -> void:
	_glow = Node3D.new()
	add_child(_glow)
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.01
	disc.radial_segments = 48
	disc.rings = 1
	_add(_glow, disc, _mat(GOLD, 0.05), Vector3(0, 0.02, 0))
	var outer := TorusMesh.new()
	outer.inner_radius = radius - 0.05
	outer.outer_radius = radius
	outer.rings = 48
	outer.ring_segments = 6
	_add(_glow, outer, _mat(GOLD, 0.8), Vector3(0, 0.04, 0))
	var mid := TorusMesh.new()
	mid.inner_radius = radius * 0.62 - 0.035
	mid.outer_radius = radius * 0.62
	mid.rings = 40
	mid.ring_segments = 5
	_add(_glow, mid, _mat(CRIMSON, 0.85), Vector3(0, 0.04, 0))
	# Slowly turning seal glyph: two counter-rotating triangles (a hexagram) plus spokes.
	_spin_a = Node3D.new()
	_glow.add_child(_spin_a)
	_spin_b = Node3D.new()
	_glow.add_child(_spin_b)
	var glyph_mat := _mat(CRIMSON, 0.8)
	var glyph_mat2 := _mat(GOLD, 0.7)
	var r := radius * 0.62
	for t in 2:
		var holder := _spin_a if t == 0 else _spin_b
		var mat := glyph_mat if t == 0 else glyph_mat2
		for i in 3:
			var a0 := TAU * float(i) / 3.0 + (PI / 3.0 if t == 1 else 0.0)
			var a1 := a0 + TAU / 3.0
			var p0 := Vector3(cos(a0), 0, sin(a0)) * r
			var p1 := Vector3(cos(a1), 0, sin(a1)) * r
			var seg := BoxMesh.new()
			seg.size = Vector3(p0.distance_to(p1), 0.012, 0.05)
			var mid_p := (p0 + p1) * 0.5
			_add(holder, seg, mat, mid_p + Vector3(0, 0.05, 0), Vector3(0, -atan2(p1.z - p0.z, p1.x - p0.x), 0))
	var core := TorusMesh.new()
	core.inner_radius = 0.18
	core.outer_radius = 0.26
	core.rings = 24
	core.ring_segments = 4
	_add(_spin_b, core, _mat(PAPER, 0.9), Vector3(0, 0.05, 0))
	# Ofuda strips stand on the outer ring and bob.
	_tags = Node3D.new()
	add_child(_tags)
	var tag_count := 10
	for i in tag_count:
		var a := TAU * float(i) / float(tag_count)
		var holder := Node3D.new()
		holder.position = Vector3(cos(a) * radius, 0.0, sin(a) * radius)
		holder.rotation.y = -a + PI * 0.5
		_tags.add_child(holder)
		var paper := BoxMesh.new()
		paper.size = Vector3(0.2, 0.62, 0.015)
		var pm := StandardMaterial3D.new()
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.albedo_color = PAPER
		pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats.append(pm)
		_base_alpha.append(1.0)
		_add(holder, paper, pm, Vector3(0, 0.45, 0), Vector3(0, 0, 0.06 * (1.0 if i % 2 == 0 else -1.0)))
		var mark := BoxMesh.new()
		mark.size = Vector3(0.06, 0.3, 0.02)
		_add(holder, mark, _mat(CRIMSON, 1.0, false), Vector3(0, 0.45, -0.012))
	# Cast flash ring.
	var flash_mesh := TorusMesh.new()
	flash_mesh.inner_radius = 0.9
	flash_mesh.outer_radius = 1.0
	flash_mesh.rings = 48
	flash_mesh.ring_segments = 4
	_flash = _add(self, flash_mesh, _mat(Color(1, 0.95, 0.8), 1.0), Vector3(0, 0.06, 0))
	# Rising gold motes.
	_motes = CPUParticles3D.new()
	_motes.amount = 36
	_motes.lifetime = 1.8
	_motes.local_coords = true
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	_motes.emission_sphere_radius = radius * 0.9
	_motes.direction = Vector3.UP
	_motes.spread = 8.0
	_motes.gravity = Vector3(0, 0.4, 0)
	_motes.initial_velocity_min = 0.3
	_motes.initial_velocity_max = 0.9
	var spark := SphereMesh.new()
	spark.radius = 0.04
	spark.height = 0.08
	spark.radial_segments = 6
	spark.rings = 3
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = GOLD
	spark.material = sm
	_motes.mesh = spark
	add_child(_motes)
	_apply(0.0)

func _physics_process(delta: float) -> void:
	_age += delta
	remaining -= delta
	if remaining <= 0.0:
		expired.emit()
		queue_free()

func _process(delta: float) -> void:
	_spin_a.rotation.y += delta * 0.7
	_spin_b.rotation.y -= delta * 1.1
	_tags.rotation.y += delta * 0.25
	for i in _tags.get_child_count():
		var holder := _tags.get_child(i) as Node3D
		holder.position.y = sin(_age * 2.4 + float(i)) * 0.06
	_apply(delta)

func _apply(_delta: float) -> void:
	var cast := clampf(_age / CAST_SECONDS, 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - cast, 3.0)
	_glow.scale = Vector3(ease_out, 1.0, ease_out) * Vector3(1, 1, 1)
	_tags.scale = Vector3(ease_out, ease_out, ease_out)
	var fade := clampf(remaining / FADE_SECONDS, 0.0, 1.0)
	var blink := 1.0
	if remaining < 1.4:
		blink = 0.55 + 0.45 * absf(sin(remaining * 11.0))
	var life := fade * blink
	for i in _mats.size():
		var c := _mats[i].albedo_color
		_mats[i].albedo_color = Color(c.r, c.g, c.b, _base_alpha[i] * life)
	var fk := clampf(_age / 0.5, 0.0, 1.0)
	_flash.scale = Vector3.ONE * (radius * (0.3 + fk * 0.9))
	_flash.visible = fk < 1.0
	if _flash.visible:
		var fc := _mats[_mats.size() - 1].albedo_color
		_mats[_mats.size() - 1].albedo_color = Color(fc.r, fc.g, fc.b, (1.0 - fk))
	_motes.emitting = remaining > 0.6
