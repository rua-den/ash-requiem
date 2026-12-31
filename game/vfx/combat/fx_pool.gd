class_name AshFxPool
extends Node3D
## Every combat effect, built once and reused. Particles are MultiMesh instances whose motion runs in the shader
## (fx_particle.gdshaderinc): one draw call per family however many are alive, nothing built and no script work per
## particle after birth. The few shaped effects (floor marks, cuts, lashes, ripples, lights) are small node pools.
## Every kind has a hard cap; when it is full the oldest is taken over. The pool runs on scaled process time, so
## pause and slow motion treat it like everything else. It owns its random stream: never the combat or global one.

enum { SMOKE, WISP, INK, SPARK, MOTE, CHIP, GLINT }

const PARTICLES: Array[StringName] = [&"smoke", &"wisp", &"ink", &"spark", &"mote", &"chip", &"glint"]
## kind -> live cap.
const CAPS := {&"smoke": 96, &"wisp": 64, &"ink": 32, &"spark": 256, &"mote": 384, &"chip": 48, &"glint": 24,
	&"decal": 10, &"cut": 16, &"lash": 8, &"ripple": 3, &"light": 4}

const IVORY := Color(1.0, 0.94, 0.83)
const GOLD := Color(0.95, 0.68, 0.27)
const EMBER := Color(0.92, 0.38, 0.1)
const BLOOD := Color(0.3, 0.035, 0.035)
const INK_DARK := Color(0.085, 0.05, 0.05)
const ASH := Color(0.17, 0.145, 0.14)
const DUST := Color(0.55, 0.45, 0.39)
const SOOT := Color(0.17, 0.14, 0.14)
const STONE := Color(0.25, 0.2, 0.18)
const CHAR := Color(0.09, 0.065, 0.055)

const SHADERS: Array[Shader] = [
	preload("res://game/vfx/combat/fx_smoke.gdshader"), preload("res://game/vfx/combat/fx_smoke.gdshader"),
	preload("res://game/vfx/combat/fx_ink.gdshader"), preload("res://game/vfx/combat/fx_spark.gdshader"),
	preload("res://game/vfx/combat/fx_mote.gdshader"), preload("res://game/vfx/combat/fx_chip.gdshader"),
	preload("res://game/vfx/combat/fx_glint.gdshader"),
]
const DECAL := preload("res://game/vfx/combat/fx_decal.gdshader")
const CUT := preload("res://game/vfx/combat/fx_cut.gdshader")
const LASH := preload("res://game/vfx/combat/fx_lash.gdshader")
const RIPPLE := preload("res://game/vfx/combat/fx_ripple.gdshader")

const PUFF_SHEET := preload("res://game/vfx/textures/unity/puff_5x5.png")
const WISP_SHEET := preload("res://game/vfx/textures/unity/wisp_8x8.png")
const INK_SHEET := preload("res://game/vfx/textures/mixed/ink_2x2.png")
const STROKES := preload("res://game/vfx/textures/dino/strokes_1x2.png")
const STAR := preload("res://game/vfx/textures/xsxb/star.png")
const THREAD := preload("res://game/vfx/textures/xsxb/thread.png")
const NOISE := preload("res://game/vfx/textures/xsxb/noise.png")
const DECAL_SHEET := preload("res://game/vfx/textures/project/decal_2x2.png")

## Draw order among the effects: floor, air bending, smoke, ink, then the bright things.
const PRIORITY: Array[int] = [0, 1, 2, 4, 3, 0, 6]

static var _meshes: Dictionary = {}

var _now := 0.0
var _busy_until := 0.0
var _rng := RandomNumberGenerator.new()
var _scale := 1.0

var _multi: Array[MultiMesh] = []
var _layer: Array[MultiMeshInstance3D] = []
var _next := PackedInt32Array()
var _until := PackedFloat32Array()
var _dies: Array[PackedFloat32Array] = []
var _clocked: Array[ShaderMaterial] = []

## kind -> pooled nodes, their end times and the next slot.
var _nodes: Dictionary = {}
var _ends: Dictionary = {}
var _slot: Dictionary = {}
var _light_birth := PackedFloat32Array()
var _light_life := PackedFloat32Array()
var _light_peak := PackedFloat32Array()

func _ready() -> void:
	_rng.seed = 7
	process_priority = 100 # after whatever spawned this frame, so a new effect shows on its first frame
	for i in PARTICLES.size():
		_build_layer(i)
	_build_nodes(&"decal", _material(DECAL, {&"sheet": DECAL_SHEET, &"noise_tex": NOISE}, -3), _plane())
	_build_nodes(&"cut", _material(CUT, {&"thread_tex": THREAD, &"noise_tex": NOISE, &"stroke_tex": STROKES}, 5), _strip_mesh())
	_build_nodes(&"lash", _material(LASH, {&"thread_tex": THREAD, &"noise_tex": NOISE}, 4), null)
	_build_nodes(&"ripple", _material(RIPPLE, {}, -2), _quad())
	_build_lights()

func _material(shader: Shader, textures: Dictionary, priority: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	for key: StringName in textures:
		m.set_shader_parameter(key, textures[key])
	m.render_priority = priority
	m.set_shader_parameter(&"fx_now", 0.0)
	_clocked.append(m)
	return m

func _build_layer(i: int) -> void:
	var textures := {&"noise_tex": NOISE}
	match i:
		SMOKE: textures.merge({&"sheet": PUFF_SHEET, &"grid": 5.0})
		WISP: textures.merge({&"sheet": WISP_SHEET, &"grid": 8.0})
		INK: textures.merge({&"sheet": INK_SHEET})
		GLINT: textures = {&"star_tex": STAR}
		SPARK, CHIP: textures = {}
	var count := int(CAPS[PARTICLES[i]])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _chip_mesh() if i == CHIP else _quad()
	mm.instance_count = count
	var idle := Transform3D(Basis(Vector3.ZERO, Vector3(-10.0, 0.001, 0.0), Vector3.ZERO), Vector3.ZERO)
	for k in count:
		mm.set_instance_transform(k, idle)
		mm.set_instance_color(k, Color(0, 0, 0, 0))
		mm.set_instance_custom_data(k, Color(1, 0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _material(SHADERS[i], textures, PRIORITY[i])
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader reads the instance transform as data, so the node itself must stay at the origin.
	node.top_level = true
	node.custom_aabb = AABB(Vector3(-500, -100, -500), Vector3(1000, 200, 1000))
	node.visible = false
	add_child(node)
	_multi.append(mm)
	_layer.append(node)
	_next.append(0)
	_until.append(0.0)
	var dies := PackedFloat32Array()
	dies.resize(count)
	_dies.append(dies)

func _build_nodes(kind: StringName, material: ShaderMaterial, mesh: Mesh) -> void:
	var list: Array[MeshInstance3D] = []
	for i in int(CAPS[kind]):
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 6.0
		node.visible = false
		add_child(node)
		list.append(node)
	_nodes[kind] = list
	var ends := PackedFloat32Array()
	ends.resize(list.size())
	_ends[kind] = ends
	_slot[kind] = 0

func _build_lights() -> void:
	var list: Array[OmniLight3D] = []
	for i in int(CAPS[&"light"]):
		var light := OmniLight3D.new()
		light.shadow_enabled = false
		light.light_specular = 0.25
		light.omni_attenuation = 1.4
		light.visible = false
		add_child(light)
		list.append(light)
	_nodes[&"light"] = list
	var ends := PackedFloat32Array()
	ends.resize(list.size())
	_ends[&"light"] = ends
	_slot[&"light"] = 0
	_light_birth.resize(list.size())
	_light_life.resize(list.size())
	_light_peak.resize(list.size())

func _process(delta: float) -> void:
	_now += delta
	if _now > _busy_until + 0.5:
		return
	for m: ShaderMaterial in _clocked:
		m.set_shader_parameter(&"fx_now", _now)
	for i in _layer.size():
		if _layer[i].visible and _now >= _until[i]:
			_layer[i].visible = false
	for kind: StringName in _nodes:
		var list: Array = _nodes[kind]
		var ends: PackedFloat32Array = _ends[kind]
		for i in list.size():
			var node: Node3D = list[i]
			if node.visible and _now >= ends[i]:
				node.visible = false
	var lights: Array = _nodes[&"light"]
	for i in lights.size():
		var light: OmniLight3D = lights[i]
		if not light.visible:
			continue
		var age := _now - _light_birth[i]
		var k := clampf(age / _light_life[i], 0.0, 1.0)
		light.light_energy = _light_peak[i] * (1.0 - k) * (1.0 - k) if age >= 0.0 else 0.0

## Live effects of one kind (test hook). Anything born later (delayed) counts as live.
func live(kind: StringName) -> int:
	var n := 0
	var layer := PARTICLES.find(kind)
	if layer >= 0:
		for die: float in _dies[layer]:
			if die > _now:
				n += 1
		return n
	for end: float in _ends[kind]:
		if end > _now:
			n += 1
	return n

# ---- particles ---------------------------------------------------------------

func _count(base: int) -> int:
	return maxi(roundi(float(base) * _scale), 1) if base > 0 else 0

## Call once before a group of emits: reads the Effects setting and keeps a sleeping pool's clock current.
func begin() -> void:
	_scale = GameSettings.effects_scale()
	if _now > _busy_until + 0.5:
		for m: ShaderMaterial in _clocked:
			m.set_shader_parameter(&"fx_now", _now)

func _emit(layer: int, at: Vector3, vel: Vector3, life: float, size0: float, size1: float, roll: float, color: Color,
		floor_y: float, drag: float, gravity: float, spin: float, mode: float, delay: float) -> void:
	var i := _next[layer]
	var mm := _multi[layer]
	_next[layer] = (i + 1) % mm.instance_count
	var birth := _now + delay
	mm.set_instance_transform(i, Transform3D(Basis(vel, Vector3(birth, life, floor_y), Vector3(size0, size1, roll)), at))
	var tint := color.srgb_to_linear()
	tint.a = color.a
	mm.set_instance_color(i, tint)
	mm.set_instance_custom_data(i, Color(drag, gravity, spin, mode))
	_dies[layer][i] = birth + life
	_until[layer] = maxf(_until[layer], birth + life)
	_busy_until = maxf(_busy_until, birth + life)
	_layer[layer].visible = true

## A random direction within `degrees` of `dir`.
func _cone(dir: Vector3, degrees: float) -> Vector3:
	var axis := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.UP
	var z := lerpf(1.0, cos(deg_to_rad(degrees)), _rng.randf())
	var phi := _rng.randf() * TAU
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var side := u * cos(phi) + axis.cross(u) * sin(phi)
	return axis * z + side * sqrt(maxf(1.0 - z * z, 0.0))

func _jitter(radius: float) -> Vector3:
	return Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * radius

## Struck sparks in a cone: few, uneven, stretched along their flight and skipping off the floor.
func sparks(at: Vector3, dir: Vector3, spread: float, speed: float, count: int, floor_y: float, life := 0.3,
		color := GOLD, delay := 0.0, width := 0.04) -> void:
	for i in _count(count):
		# Most are short and quick; a few fly far and outlast the rest.
		var u := _rng.randf()
		var s := speed * (0.3 + u * u * 0.9)
		var lasts := life * (_rng.randf_range(0.45, 0.9) if _rng.randf() < 0.75 else _rng.randf_range(1.1, 1.7))
		_emit(SPARK, at + _jitter(0.1), _cone(dir, spread) * s, lasts, width * _rng.randf_range(0.6, 1.5), width * 0.3,
			0.0, color, floor_y, 2.4, 14.0, 0.0, _rng.randf_range(0.03, 0.075), delay)

## Live coals that drift up (`rise` > 0) or sift down (`rise` < 0), flicker and go red.
func embers(at: Vector3, dir: Vector3, spread: float, speed: float, count: int, floor_y: float, life := 1.0,
		color := EMBER, rise := 0.8, delay := 0.0, scatter := 0.25, drag := 3.0, still := false) -> void:
	for i in _count(count):
		var size := _rng.randf_range(0.045, 0.1)
		_emit(MOTE, at + _jitter(scatter), _cone(dir, spread) * speed * _rng.randf_range(0.3, 1.0),
			life * _rng.randf_range(0.55, 1.15), size, size * 0.45, 0.0, color, floor_y, drag, -rise, 0.0,
			2.0 if still else 1.0, delay + _rng.randf() * 0.06)

## Ash flakes: thrown, braked by the air, then settling slowly. They stay where they were born and drift.
func ash(at: Vector3, dir: Vector3, spread: float, speed: float, count: int, floor_y: float, life := 1.4,
		delay := 0.0, scatter := 0.3, color := ASH, size := 0.1) -> void:
	for i in _count(count):
		var s := size * _rng.randf_range(0.55, 1.7)
		var tint := color.lightened(_rng.randf() * 0.16) if _rng.randf() < 0.3 else color
		_emit(MOTE, at + _jitter(scatter), _cone(dir, spread) * speed * _rng.randf_range(0.15, 1.0),
			life * _rng.randf_range(0.6, 1.2), s, s * 0.65, _rng.randf() * TAU, tint, floor_y, 3.6,
			_rng.randf_range(0.3, 1.1), _rng.randf_range(-4.0, 4.0), 0.0, delay + _rng.randf() * 0.05)

## One billow of dust or smoke. `low` flattens it into a skirt that hugs the floor.
func puff(at: Vector3, vel: Vector3, size0: float, size1: float, life: float, color: Color, floor_y: float,
		delay := 0.0, drag := 3.0, rise := 0.25, low := false) -> void:
	_emit(SMOKE, at, vel, life * _rng.randf_range(0.85, 1.15), size0, size1 * _rng.randf_range(0.85, 1.2),
		_rng.randf_range(-0.6, 0.6), color, floor_y, drag, -rise, _rng.randf_range(-0.5, 0.5),
		_rng.randf_range(0.1, 0.42) + (1.0 if low else 0.0), delay)

## A thread of smoke: thinner and more torn than a puff.
func wisp(at: Vector3, vel: Vector3, size0: float, size1: float, life: float, color: Color, floor_y: float,
		delay := 0.0, drag := 3.0, rise := 0.35, low := false) -> void:
	_emit(WISP, at, vel, life * _rng.randf_range(0.85, 1.15), size0, size1, _rng.randf() * TAU, color, floor_y, drag,
		-rise, _rng.randf_range(-0.7, 0.7), _rng.randf_range(0.0, 0.3) + (1.0 if low else 0.0), delay)

## A low wall of dust pushed outward along the floor; it reaches about `radius` and hangs there. Uneven on
## purpose: thick billows and torn wisps, different reaches and weights, so it never reads as a ring of balls.
func dust_ring(floor_at: Vector3, radius: float, count: int, color: Color, life: float, delay := 0.0) -> void:
	var n := _count(count)
	var turn := _rng.randf() * TAU
	var drag := 6.5
	var size := clampf(radius * 0.42, 0.45, 1.5)
	for i in n:
		var a := turn + TAU * (float(i) + _rng.randf_range(-0.6, 0.6)) / float(n)
		var ray := Vector3(cos(a), 0.0, sin(a))
		var start := radius * 0.2
		var reach := _rng.randf_range(0.62, 1.1)
		var vel := ray * (radius * reach - start) * drag
		var tint := color.darkened(_rng.randf() * 0.25)
		tint.a = color.a * _rng.randf_range(0.45, 1.0)
		var grown := size * _rng.randf_range(0.7, 1.35)
		var at := floor_at + ray * start + Vector3(0, 0.1, 0)
		var when := delay + _rng.randf() * 0.04
		if i % 3 == 2:
			wisp(at, vel, grown * 0.8, grown * 2.1, life * 1.15, tint, floor_at.y, when, drag, 0.2, true)
		else:
			puff(at, vel, grown * 0.55, grown * 1.7, life * _rng.randf_range(0.75, 1.1), tint, floor_at.y, when, drag, 0.12, true)

## An ink splash from the atlas (0 thrown splash, 1 ash wisps, 2 body burst, 3 spatter). `stretch` draws it out along
## `roll` (radians from screen-right); `rim` puts an ember edge on the part that is burning away.
func ink(at: Vector3, vel: Vector3, size0: float, size1: float, life: float, color: Color, cell: int, floor_y: float,
		roll := 0.0, stretch := 0.0, rim := 0.0, delay := 0.0) -> void:
	_emit(INK, at, vel, life, size0, size1, roll, color, floor_y, 7.0, 0.0, stretch,
		float(cell) + clampf(rim, 0.0, 0.99), delay)

## The contact star: a few frames, small hot heart.
func glint(at: Vector3, size: float, life: float, color := GOLD, roll := 0.0, delay := 0.0) -> void:
	_emit(GLINT, at, Vector3.ZERO, life, size * 0.75, size * 1.1, roll, color, at.y, 1.0, 0.0, 0.0, 0.0, delay)

## A handful of stone chips knocked off the floor.
func chips(floor_at: Vector3, dir: Vector3, spread: float, speed: float, count: int, color := STONE) -> void:
	for i in _count(count):
		var tint := color.lightened(_rng.randf() * 0.14)
		_emit(CHIP, floor_at + Vector3(0, 0.12, 0) + _jitter(0.2) * Vector3(1, 0, 1), _cone(dir, spread) * speed * _rng.randf_range(0.45, 1.0),
			_rng.randf_range(0.8, 1.3), _rng.randf_range(0.1, 0.22), 0.0, _rng.randf() * TAU, tint, floor_at.y, 0.6,
			17.0, _rng.randf_range(-14.0, 14.0), 0.0, 0.0)

# ---- shaped effects ----------------------------------------------------------

func _take(kind: StringName, seconds: float, delay: float) -> Node3D:
	var list: Array = _nodes[kind]
	var ends: PackedFloat32Array = _ends[kind]
	var start := int(_slot[kind])
	var pick := start
	for i in list.size():
		var k := (start + i) % list.size()
		if ends[k] <= _now:
			pick = k
			break
	_slot[kind] = (pick + 1) % list.size()
	ends[pick] = _now + delay + seconds
	_ends[kind] = ends
	_busy_until = maxf(_busy_until, ends[pick])
	var node: Node3D = list[pick]
	node.visible = true
	return node

## Scorch and cracks set into the floor, with embers cooling in them.
func scorch(floor_at: Vector3, radius: float, seconds: float, glow := 1.0, delay := 0.0, cracked := 1.0,
		burnt := 1.0) -> void:
	var node := _take(&"decal", seconds, delay) as MeshInstance3D
	var basis := Basis(Vector3.UP, _rng.randf() * TAU)
	node.global_transform = Transform3D(basis.scaled_local(Vector3.ONE * radius * 2.0), floor_at + Vector3(0, 0.03, 0))
	node.set_instance_shader_parameter(&"timing", Vector4(_now + delay, seconds, glow, float(_rng.randi() % 2)))
	node.set_instance_shader_parameter(&"marks", Vector4(burnt, cracked, 0.0, 0.0))
	node.set_instance_shader_parameter(&"tint", CHAR)

## A splash of ink or blood lying on the floor, thrown toward `toward`.
func stain(floor_at: Vector3, toward: Vector3, radius: float, seconds: float, color: Color, delay := 0.0) -> void:
	var node := _take(&"decal", seconds, delay) as MeshInstance3D
	var basis := Basis(Vector3.UP, atan2(-toward.z, toward.x) + _rng.randf_range(-0.2, 0.2))
	node.global_transform = Transform3D(basis.scaled_local(Vector3.ONE * radius * 2.0), floor_at + Vector3(0, 0.022, 0))
	node.set_instance_shader_parameter(&"timing", Vector4(_now + delay, seconds, 0.0, float(2 + _rng.randi() % 2)))
	node.set_instance_shader_parameter(&"marks", Vector4(1.2, 0.0, 0.0, 0.0))
	node.set_instance_shader_parameter(&"tint", color)

## A camera-facing cut through `at`, `angle` radians from screen-right, bowed `bow` metres at the middle.
## `look` weighs its parts: x the razor core, y the threads around it, z the ink that bleeds out.
func cut(at: Vector3, angle: float, length: float, width: float, bow: float, seconds: float, delay := 0.0,
		core := IVORY, body := GOLD, ink_color := INK_DARK, look := Vector3.ONE) -> void:
	var node := _take(&"cut", seconds, delay) as MeshInstance3D
	var cam := get_viewport().get_camera_3d()
	var basis := cam.global_basis.orthonormalized() if cam != null else Basis.IDENTITY
	basis = basis * Basis(Vector3.BACK, angle)
	node.global_transform = Transform3D(Basis(basis.x * length, basis.y * width * 0.5, basis.z), at)
	node.set_instance_shader_parameter(&"timing", Vector4(_now + delay, seconds, bow / maxf(width * 0.5, 0.01), _rng.randf() * 9.0))
	node.set_instance_shader_parameter(&"look", Vector4(look.x, look.y, look.z, 0.0))
	node.set_instance_shader_parameter(&"core_color", core)
	node.set_instance_shader_parameter(&"body_color", body)
	node.set_instance_shader_parameter(&"ink_color", ink_color)

## A band of `degrees` between two radii on a level plane, drawn from one end to the other (mirrored: from the other).
func lash(at: Vector3, toward: Vector3, inner: float, outer: float, degrees: float, mirrored: bool, seconds: float,
		delay := 0.0, opacity := 1.0) -> void:
	var node := _take(&"lash", seconds, delay) as MeshInstance3D
	node.mesh = _band(degrees, inner / maxf(outer, 0.01))
	var mirror := -1.0 if mirrored else 1.0
	var basis := Basis(Vector3.UP, atan2(-toward.z, toward.x))
	node.global_transform = Transform3D(basis * Basis.from_scale(Vector3(outer, outer, outer * mirror)), at)
	node.set_instance_shader_parameter(&"timing", Vector4(_now + delay, seconds, opacity, _rng.randf() * 9.0))

## Bent air: a ring of `size` metres across that distorts what is behind it. Off at Low effects.
func ripple(at: Vector3, size: float, seconds: float, strength := 1.0, delay := 0.0) -> void:
	if GameSettings.effects_level() == 0:
		return
	var node := _take(&"ripple", seconds, delay) as MeshInstance3D
	var cam := get_viewport().get_camera_3d()
	var basis := cam.global_basis.orthonormalized() if cam != null else Basis.IDENTITY
	node.global_transform = Transform3D(basis.scaled_local(Vector3.ONE * size), at)
	node.set_instance_shader_parameter(&"timing", Vector4(_now + delay, seconds, strength, 0.0))

## A short local light on the floor and the bodies. Off at Low effects; never casts shadows.
func flare(at: Vector3, color: Color, energy: float, reach: float, seconds: float, delay := 0.0) -> void:
	if GameSettings.effects_level() == 0:
		return
	var light := _take(&"light", seconds, delay) as OmniLight3D
	var i: int = (_nodes[&"light"] as Array).find(light)
	light.global_position = at
	light.light_color = color
	light.omni_range = reach
	_light_birth[i] = _now + delay
	_light_life[i] = seconds
	_light_peak[i] = energy
	light.light_energy = energy if delay <= 0.0 else 0.0

# ---- shared meshes -----------------------------------------------------------

static func _quad() -> Mesh:
	var m: Mesh = _meshes.get(&"quad")
	if m == null:
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		m = q
		_meshes[&"quad"] = m
	return m

static func _plane() -> Mesh:
	var m: Mesh = _meshes.get(&"plane")
	if m == null:
		var p := PlaneMesh.new()
		p.size = Vector2.ONE
		m = p
		_meshes[&"plane"] = m
	return m

## A strip for the cuts: x -0.5..0.5 in 33 steps so it can bow, y -1..1.
static func _strip_mesh() -> Mesh:
	var m: Mesh = _meshes.get(&"strip")
	if m != null:
		return m
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i in 33:
		var k := float(i) / 32.0
		verts.append(Vector3(k - 0.5, -1.0, 0.0))
		uvs.append(Vector2(k, 0.0))
		verts.append(Vector3(k - 0.5, 1.0, 0.0))
		uvs.append(Vector2(k, 1.0))
	m = _strip_from(verts, uvs)
	_meshes[&"strip"] = m
	return m

static func _strip_from(verts: PackedVector3Array, uvs: PackedVector2Array) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	return mesh

## A knocked-off shard: an uneven octahedron with flat faces.
static func _chip_mesh() -> Mesh:
	var m: Mesh = _meshes.get(&"chip")
	if m != null:
		return m
	var tips: Array[Vector3] = [Vector3(0.62, 0.05, 0.02), Vector3(-0.45, -0.04, 0.08), Vector3(0.05, 0.46, -0.04),
		Vector3(-0.06, -0.3, 0.0), Vector3(0.1, 0.02, 0.55), Vector3(-0.08, 0.06, -0.38)]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	for x in [0, 1]:
		for y in [2, 3]:
			for z in [4, 5]:
				var a := tips[x]
				var b := tips[y]
				var c := tips[z]
				var n := (b - a).cross(c - a).normalized()
				if n.dot(a + b + c) < 0.0:
					n = -n
				for v: Vector3 in [a, b, c]:
					verts.append(v)
					normals.append(n)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_meshes[&"chip"] = mesh
	return mesh

## A band of `degrees` around +X between `inner` and 1; UV.x runs along it, UV.y from the outer edge inward.
static func _band(degrees: float, inner: float) -> Mesh:
	var key := "band%.0f_%.2f" % [degrees, inner]
	var mesh: Mesh = _meshes.get(key)
	if mesh != null:
		return mesh
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i in 33:
		var k := float(i) / 32.0
		var a := deg_to_rad(degrees) * (k - 0.5)
		var ray := Vector3(cos(a), 0.0, sin(a))
		verts.append(ray)
		uvs.append(Vector2(k, 0.0))
		verts.append(ray * inner)
		uvs.append(Vector2(k, 1.0))
	mesh = _strip_from(verts, uvs)
	_meshes[key] = mesh
	return mesh
