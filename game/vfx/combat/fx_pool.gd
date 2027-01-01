class_name AshFxPool
extends Node3D
## Every combat effect node, built once and reused: strokes, rings, cracks, spark crowns and particle bursts. Each
## kind has a hard live cap; when all are busy the oldest is taken over. The pool is a child of the fight, so leaving
## the scene frees everything.

const STROKE := preload("res://game/vfx/combat/fx_stroke.gdshader")
const RING := preload("res://game/vfx/combat/fx_ring.gdshader")
const CRACK := preload("res://game/vfx/combat/fx_crack.gdshader")
const CROWN := preload("res://game/vfx/combat/fx_crown.gdshader")

## kind -> live cap.
const CAPS := {&"stroke": 24, &"arc": 8, &"ring": 10, &"crack": 6, &"crown": 6,
	&"lash": 6, &"needles": 8, &"ash": 6, &"petals": 4, &"debris": 4, &"motes": 6, &"frozen": 6}
## particle kind -> [base amount at Normal effects, lifetime].
const BURSTS := {&"needles": [18, 0.3], &"ash": [26, 0.55], &"petals": [34, 1.4], &"debris": [12, 0.6], &"motes": [18, 0.9], &"frozen": [9, 0.8]}

static var _meshes: Dictionary = {}

var _free: Dictionary = {}
var _next: Dictionary = {}
var _rng := RandomNumberGenerator.new() # presentation only, never the combat or global stream

func _ready() -> void:
	# A pooled node jumps to wherever it is needed next. Interpolated, it was drawn on the way there (from the world
	# origin the first time) for the first frames, metres from the blow. Children inherit this.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rng.seed = 7
	for kind: StringName in CAPS:
		var list: Array = []
		for i in int(CAPS[kind]):
			var node := _make(kind)
			add_child(node)
			list.append(node)
		_free[kind] = list
		_next[kind] = 0

func _make(kind: StringName) -> Node3D:
	if BURSTS.has(kind):
		return _make_burst(kind)
	match kind:
		&"arc": return AshFxStroke.new(STROKE, _shape(&"arc"))
		&"ring": return AshFxStroke.new(RING, _shape(&"flat"))
		&"crack": return AshFxStroke.new(CRACK, _shape(&"flat"))
		&"crown": return AshFxStroke.new(CROWN, _shape(&"quad"))
		&"lash": return AshFxStroke.new(STROKE, _shape(&"arc"))
	return AshFxStroke.new(STROKE, _shape(&"quad"))

## Next idle node of `kind`, or the oldest one when all are busy.
func _take(kind: StringName) -> Node3D:
	var list: Array = _free[kind]
	var start := int(_next[kind])
	for i in list.size():
		var k := (start + i) % list.size()
		var node: Node3D = list[k]
		var busy: bool = (node as AshFxStroke).busy() if node is AshFxStroke else (node as CPUParticles3D).emitting
		if not busy:
			_next[kind] = (k + 1) % list.size()
			return node
	_next[kind] = (start + 1) % list.size()
	return list[start]

## Live effect nodes of one kind (test hook).
func live(kind: StringName) -> int:
	var n := 0
	for node: Node3D in _free[kind]:
		if (node as AshFxStroke).busy() if node is AshFxStroke else (node as CPUParticles3D).emitting:
			n += 1
	return n

# ---- shapes placed in the world --------------------------------------------

## A brush stroke that faces the camera, `angle` radians from screen-right.
func stroke(at: Vector3, angle: float, length: float, width: float, seconds: float, delay := 0.0, params := {}) -> AshFxStroke:
	var s := _take(&"stroke") as AshFxStroke
	var cam := get_viewport().get_camera_3d()
	var basis := cam.global_basis.orthonormalized() if cam != null else Basis.IDENTITY
	basis = basis * Basis(Vector3.BACK, angle)
	s.global_transform = Transform3D(Basis(basis.x * length, basis.y * width, basis.z), at)
	_dress(s, {&"ink": Color(0.03, 0.015, 0.02), &"edge": Color(1.0, 0.95, 0.82), &"bleed": Color(0.62, 0.03, 0.05), &"ink_width": 1.0, &"boost": 1.35, &"lean": 0.0, &"weight": 1.0, &"opacity": 1.0}, params)
	s.play(seconds, delay)
	return s

## A crescent cut on a level plane, its middle pointing along `toward`.
func arc(at: Vector3, toward: Vector3, radius: float, seconds: float, params := {}) -> void:
	var s := _take(&"arc") as AshFxStroke
	var yaw := atan2(-toward.z, toward.x)
	var mirror := -1.0 if _rng.randf() < 0.5 else 1.0
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, mirror * 0.22)
	s.global_transform = Transform3D(basis * Basis.from_scale(Vector3(radius, radius, radius * mirror)), at)
	_dress(s, {&"ink": Color(0.03, 0.015, 0.02), &"edge": Color(1.0, 0.95, 0.82), &"bleed": Color(0.62, 0.03, 0.05), &"ink_width": 1.25, &"boost": 1.4, &"lean": 0.42, &"weight": 1.7, &"opacity": 1.0}, params)
	s.play(seconds)

## A band of `degrees` between two radii on a level plane, drawn from one end to the other (mirrored: from the other).
func lash(at: Vector3, toward: Vector3, inner: float, outer: float, degrees: float, mirrored: bool, seconds: float, params := {}) -> void:
	var s := _take(&"lash") as AshFxStroke
	s.mesh = _band(degrees, inner / maxf(outer, 0.01))
	var mirror := -1.0 if mirrored else 1.0
	var basis := Basis(Vector3.UP, atan2(-toward.z, toward.x))
	s.global_transform = Transform3D(basis * Basis.from_scale(Vector3(outer, outer, outer * mirror)), at)
	_dress(s, {&"ink": Color(0.03, 0.015, 0.02), &"edge": Color(1.0, 0.95, 0.82), &"bleed": Color(0.62, 0.03, 0.05), &"ink_width": 1.0, &"boost": 1.35, &"lean": 0.35, &"weight": 1.0, &"opacity": 1.0}, params)
	s.play(seconds)

## A shock ring of `radius` metres: flat on the floor, or facing the camera.
func ring(at: Vector3, radius: float, seconds: float, facing := false, params := {}, delay := 0.0) -> void:
	var s := _take(&"ring") as AshFxStroke
	var basis := Basis.IDENTITY
	var cam := get_viewport().get_camera_3d()
	if facing and cam != null:
		basis = cam.global_basis.orthonormalized() * Basis(Vector3.RIGHT, PI * 0.5)
	s.global_transform = Transform3D(basis.scaled_local(Vector3.ONE * radius * 2.0), at)
	s.material.render_priority = 1
	_dress(s, {&"edge": Color(1.0, 0.93, 0.78), &"ink": Color(0.04, 0.02, 0.02), &"width": 0.14, &"boost": 1.2, &"strength": 1.0}, params)
	s.play(seconds, delay)

func crack(floor_at: Vector3, radius: float, seconds: float) -> void:
	var s := _take(&"crack") as AshFxStroke
	var basis := Basis(Vector3.UP, _rng.randf() * TAU)
	s.global_transform = Transform3D(basis.scaled_local(Vector3.ONE * radius * 2.0), floor_at + Vector3(0, 0.035, 0))
	s.material.render_priority = -1
	_dress(s, {}, {})
	s.play(seconds)

## A burst of needle sparks around one point, facing the camera.
func crown(at: Vector3, size: float, seconds: float, color: Color, spikes := 14.0) -> void:
	var s := _take(&"crown") as AshFxStroke
	var cam := get_viewport().get_camera_3d()
	var basis := cam.global_basis.orthonormalized() if cam != null else Basis.IDENTITY
	s.global_transform = Transform3D(basis.scaled_local(Vector3(size, size, 1.0)), at)
	_dress(s, {&"edge": color, &"spikes": spikes}, {})
	s.play(seconds)

func _dress(s: AshFxStroke, defaults: Dictionary, params: Dictionary) -> void:
	s.material.set_shader_parameter(&"seed", _rng.randf() * 7.0)
	for key: StringName in defaults:
		s.material.set_shader_parameter(key, params.get(key, defaults[key]))

# ---- particle bursts ---------------------------------------------------------

## One shot of particles of `kind` thrown along `dir` in a cone of `spread` degrees.
func burst(kind: StringName, at: Vector3, dir: Vector3, spread: float, speed: float, color: Color) -> void:
	var p := _take(kind) as CPUParticles3D
	p.emitting = false
	var amount := maxi(roundi(float(BURSTS[kind][0]) * GameSettings.effects_scale()), 3)
	if p.amount != amount:
		p.amount = amount
	p.global_position = at
	p.direction = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.color = color
	p.restart()
	p.emitting = true

func _make_burst(kind: StringName) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = false
	p.amount = maxi(roundi(float(BURSTS[kind][0]) * GameSettings.effects_scale()), 3)
	p.lifetime = float(BURSTS[kind][1])
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.mesh = _shape(kind)
	p.color_ramp = _ramp()
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.35
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22
	match kind:
		&"needles":
			p.particle_flag_align_y = true
			p.gravity = Vector3(0, -5.0, 0)
			p.damping_min = 6.0
			p.damping_max = 14.0
		&"ash":
			p.particle_flag_align_y = true
			p.gravity = Vector3(0, -0.6, 0)
			p.damping_min = 7.0
			p.damping_max = 13.0
			p.emission_sphere_radius = 0.45
		&"petals":
			p.gravity = Vector3(0.5, -0.9, 0.25)
			p.damping_min = 2.5
			p.damping_max = 4.5
			p.angle_min = 0.0
			p.angle_max = 360.0
			p.angular_velocity_min = -220.0
			p.angular_velocity_max = 220.0
			p.emission_sphere_radius = 0.8
			p.explosiveness = 0.85
		&"debris":
			p.gravity = Vector3(0, -16.0, 0)
			p.angle_min = 0.0
			p.angle_max = 360.0
		&"motes":
			p.gravity = Vector3(0.0, 1.6, 0.0)
			p.damping_min = 1.5
			p.damping_max = 3.0
			p.emission_sphere_radius = 0.6
			p.explosiveness = 0.6
		&"frozen": # thrown, then stopped dead in the air
			p.angle_min = 0.0
			p.angle_max = 360.0
			p.gravity = Vector3.ZERO
			p.damping_min = 14.0
			p.damping_max = 22.0
			p.explosiveness = 1.0
	return p

static func _ramp() -> Gradient:
	var g: Gradient = _meshes.get(&"ramp")
	if g == null:
		g = Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
		_meshes[&"ramp"] = g
	return g

static func _shape(key: StringName) -> Mesh:
	var m: Mesh = _meshes.get(key)
	if m != null:
		return m
	match key:
		&"quad":
			var q := QuadMesh.new()
			q.size = Vector2.ONE
			m = q
		&"flat":
			var f := PlaneMesh.new()
			f.size = Vector2.ONE
			m = f
		&"arc": m = _arc_mesh()
		&"needles": m = _sliver(0.07, 0.62, true)
		&"ash": m = _sliver(0.11, 0.8, false)
		&"petals": m = _sliver(0.11, 0.2, false, true)
		&"debris":
			var b := BoxMesh.new()
			b.size = Vector3(0.13, 0.1, 0.11)
			b.material = _unshaded(false, false)
			m = b
		&"motes": m = AshCinderFxLib.ember_mesh(0.16)
		&"frozen": m = _sliver(0.06, 0.24, true, true)
	_meshes[key] = m
	return m

static func _unshaded(additive: bool, billboard: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = Color(1.5, 1.5, 1.5)
	if billboard:
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.billboard_keep_scale = true
	return mat

## A thin pointed diamond along +Y: two crossed blades for streaks, one camera-facing flake for petals.
static func _sliver(width: float, length: float, additive: bool, flake := false) -> ArrayMesh:
	var w := width * 0.5
	var h := length * 0.5
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	for side: Vector3 in ([Vector3.RIGHT] if flake else [Vector3.RIGHT, Vector3.BACK]):
		for v: Vector3 in [Vector3(0, h, 0), side * w, -side * w, side * w, Vector3(0, -h, 0), -side * w]:
			verts.append(v)
			colors.append(Color.WHITE)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _unshaded(additive, flake))
	return mesh

## A 160 degree crescent of radius 1 on XZ around +X; UV.x runs along it, UV.y across.
static func _arc_mesh() -> ArrayMesh:
	return _band(160.0, 0.52, 1.12)

## A band of `degrees` around +X between `inner` and `outer` (outer is 1 for a plain band), cached by its shape.
static func _band(degrees: float, inner: float, outer := 1.0) -> ArrayMesh:
	var key := "band%.0f_%.2f_%.2f" % [degrees, inner, outer]
	var mesh: ArrayMesh = _meshes.get(key)
	if mesh != null:
		return mesh
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i in 33:
		var k := float(i) / 32.0
		var a := deg_to_rad(degrees) * (k - 0.5)
		var ray := Vector3(cos(a), 0.0, sin(a))
		verts.append(ray * outer)
		uvs.append(Vector2(k, 0.0))
		verts.append(ray * inner)
		uvs.append(Vector2(k, 1.0))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	_meshes[key] = mesh
	return mesh
