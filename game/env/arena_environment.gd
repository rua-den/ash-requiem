class_name AshArenaEnvironment
extends RefCounted
## ASH REQUIEM: ruined shrine arena of a fallen clan under a blood moon. Cold ash-grey
## stone, falling ash, embers and crimson maple leaves, warm lantern pools.
## Everything is built from primitives and shaders in code.
## All props sit outside the 24x24 play floor and have no collision.

const STONE_SHADER := preload("res://game/vfx/shaders/stone_floor.gdshader")
const BANNER_SHADER := preload("res://game/vfx/shaders/banner_sway.gdshader")
const MIST_SHADER := preload("res://game/vfx/shaders/mist.gdshader")
const VIGNETTE_SHADER := preload("res://game/vfx/shaders/vignette_grain.gdshader")
const FLAME_SHADER := preload("res://game/vfx/shaders/flame_glow.gdshader")

const HALF := 12.0
const MOON_DIR_DEG := Vector3(-55, -35, 0)

static var _rng := RandomNumberGenerator.new()

static func build(root: Node3D) -> void:
	_rng.seed = 20261210
	if root.is_inside_tree():
		AshEnvQuality.apply_aa(root.get_viewport())
	_add_environment(root)
	_add_sky(root)
	_add_lights(root)
	_add_outer_ground(root)
	_add_torii(root, Vector3(0, 0, -16.2), 0.0)
	_add_pillars(root)
	_add_lanterns(root)
	_add_banners(root)
	_add_rubble(root)
	_add_katanas(root)
	_add_debris(root)
	_add_trees(root)
	_add_weather(root)
	_add_mist(root)
	_add_post_fx(root)

# ---------------------------------------------------------------- floor / walls

static func make_stone(kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STONE_SHADER
	match kind:
		"floor":
			m.set_shader_parameter("tile_size", 3.0)
			m.set_shader_parameter("ring_strength", 0.35)
			m.set_shader_parameter("glyph_strength", 1.0)
			m.set_shader_parameter("puddle_amount", 0.5)
			m.set_shader_parameter("crack_glow", 0.6 * float(AshEnvQuality.preset()["ember_cracks"]))
			m.set_shader_parameter("dust_amount", 0.55)
		"wall":
			m.set_shader_parameter("tile_size", 0.9)
			m.set_shader_parameter("stone_a", Color(0.27, 0.265, 0.28))
			m.set_shader_parameter("stone_b", Color(0.18, 0.175, 0.2))
			m.set_shader_parameter("puddle_amount", 0.0)
			m.set_shader_parameter("moss_amount", 0.6)
		"ground":
			m.set_shader_parameter("tile_size", 3.0)
			m.set_shader_parameter("grid_strength", 0.0)
			m.set_shader_parameter("stone_a", Color(0.2, 0.2, 0.22))
			m.set_shader_parameter("stone_b", Color(0.12, 0.12, 0.135))
			m.set_shader_parameter("edge_half", 18.5)
			m.set_shader_parameter("moss_amount", 0.6)
			m.set_shader_parameter("puddle_amount", 0.3)
			m.set_shader_parameter("crack_glow", 0.7 * float(AshEnvQuality.preset()["ember_cracks"]))
			m.set_shader_parameter("crack_scale", 0.4)
			m.set_shader_parameter("dust_amount", 0.7)
		"prop":
			m.set_shader_parameter("tile_size", 0.7)
			m.set_shader_parameter("stone_a", Color(0.31, 0.3, 0.32))
			m.set_shader_parameter("stone_b", Color(0.21, 0.205, 0.225))
			m.set_shader_parameter("puddle_amount", 0.0)
			m.set_shader_parameter("moss_amount", 0.5)
	return m

static func restyle_floor(body: Node) -> void:
	var mesh := _first_mesh(body)
	if mesh != null:
		mesh.material_override = make_stone("floor")

## Keeps the wall's collision box; swaps the visible box for low broken chunks.
static func restyle_wall(body: Node3D) -> void:
	var mesh := _first_mesh(body)
	if mesh == null:
		return
	var size := (mesh.mesh as BoxMesh).size
	mesh.visible = false
	var along_x := size.x > size.z
	var length := size.x if along_x else size.z
	var outward := body.position.normalized()
	var mat := make_stone("wall")
	var x := -length * 0.5
	while x < length * 0.5 - 0.1:
		var w := minf(_rng.randf_range(1.1, 2.8), length * 0.5 - x)
		var h := _rng.randf_range(0.28, size.y)
		if _rng.randf() < 0.35:
			h = size.y
		var depth := 0.5
		var chunk := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, h, depth) if along_x else Vector3(depth, h, w)
		chunk.mesh = bm
		chunk.material_override = mat
		var off := (depth - 0.2) * 0.5  # inner face stays flush with the collision box
		var local_out := Vector3(0, 0, signf(outward.z)) if along_x else Vector3(signf(outward.x), 0, 0)
		var along := Vector3(x + w * 0.5, 0, 0) if along_x else Vector3(0, 0, x + w * 0.5)
		chunk.position = along + local_out * off + Vector3(0, h * 0.5 - size.y * 0.5, 0)
		chunk.rotation.y = _rng.randf_range(-0.02, 0.02)
		body.add_child(chunk)
		x += w + 0.02

static func _first_mesh(body: Node) -> MeshInstance3D:
	for c in body.get_children():
		if c is MeshInstance3D:
			return c
	return null

# ---------------------------------------------------------------- environment

static func _add_environment(root: Node3D) -> void:
	var q := AshEnvQuality.preset()
	var env := Environment.new()
	# the sky is a canvas layer drawn behind the 3D world (see _add_sky)
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.52, 0.53, 0.58)  # cold blue-grey night fill
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.glow_enabled = bool(q["glow"])
	env.glow_intensity = 0.8
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.ssao_enabled = bool(q["ssao"])
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.ssao_power = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.2, 0.2, 0.26)
	env.fog_density = 0.004
	env.fog_sky_affect = 0.0
	if bool(q["volumetric_fog"]):
		# light ash-smoke haze: lamps and the ember kicker catch it, the arena stays readable
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.012
		env.volumetric_fog_albedo = Color(0.55, 0.52, 0.55)
		env.volumetric_fog_emission = Color(0.05, 0.03, 0.03)
		env.volumetric_fog_emission_energy = 0.4
		env.volumetric_fog_length = 40.0
		env.volumetric_fog_anisotropy = 0.45
		env.volumetric_fog_ambient_inject = 0.0
	else:
		env.volumetric_fog_enabled = false
	# grade: desaturated ash, firm contrast, cold-blue shadows and ash-gold highlights
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 0.86
	env.adjustment_brightness = 1.0
	env.adjustment_color_correction = grade_curve()
	var we := WorldEnvironment.new()
	we.name = "ArenaEnvironment"
	we.environment = env
	root.add_child(we)

static var _grade: GradientTexture1D

## Procedural per-channel colour curve (1D LUT): lifted blue in the shadows, warm gold in the
## highlights. The red channel stays near identity so red telegraphs keep their punch.
static func grade_curve() -> GradientTexture1D:
	if _grade == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.2, 0.5, 0.8, 1.0])
		g.colors = PackedColorArray([
			Color(0.0, 0.004, 0.02), Color(0.19, 0.2, 0.235), Color(0.5, 0.497, 0.49),
			Color(0.81, 0.78, 0.72), Color(1.0, 0.97, 0.88)])
		_grade = GradientTexture1D.new()
		_grade.gradient = g
		_grade.width = 64
	return _grade

static func _add_sky(root: Node3D) -> void:
	var layer := CanvasLayer.new()
	layer.name = "SkyBackdrop"
	layer.layer = -5
	layer.add_child(AshSkyBackdrop.new())
	root.add_child(layer)

static func _add_lights(root: Node3D) -> void:
	var moon := DirectionalLight3D.new()
	moon.name = "Moonlight"
	moon.rotation_degrees = MOON_DIR_DEG
	moon.light_color = Color(0.78, 0.82, 0.96)
	moon.light_energy = 1.2
	moon.shadow_enabled = true
	moon.shadow_blur = 1.6
	moon.shadow_opacity = 0.85
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 40.0
	moon.light_volumetric_fog_energy = 1.0
	root.add_child(moon)
	# faint crimson-ember kicker from the far side so shadows are not dead flat
	var fill := DirectionalLight3D.new()
	fill.name = "EmberFill"
	fill.rotation_degrees = Vector3(-30, 150, 0)
	fill.light_color = Color(1.0, 0.42, 0.28)
	fill.light_energy = 0.3
	fill.light_specular = 0.0
	fill.light_volumetric_fog_energy = 0.6
	root.add_child(fill)
	# cold rim from behind the fighters (screen-top side): separates silhouettes from the floor
	var rim := DirectionalLight3D.new()
	rim.name = "RimLight"
	rim.rotation_degrees = Vector3(-18, 225, 0)
	rim.light_color = Color(0.55, 0.68, 1.0)
	rim.light_energy = 0.35
	rim.light_specular = 1.0
	rim.light_volumetric_fog_energy = 0.0
	root.add_child(rim)

static func _add_outer_ground(root: Node3D) -> void:
	var m := MeshInstance3D.new()
	m.name = "OuterGround"
	var pm := PlaneMesh.new()
	pm.size = Vector2(50, 50)
	m.mesh = pm
	m.material_override = make_stone("ground")
	m.position = Vector3(0, -0.04, 0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)

# ---------------------------------------------------------------- helpers

static func _lit(color: Color, rough := 0.8, emit := Color(0, 0, 0), emit_energy := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_energy
	return m

static func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

static func _cyl(top: float, bottom: float, h: float, seg := 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c

# ---------------------------------------------------------------- props

static func _add_torii(root: Node3D, at: Vector3, yaw_deg: float) -> void:
	var g := Node3D.new()
	g.name = "Torii"
	g.position = at
	g.rotation_degrees.y = yaw_deg
	root.add_child(g)
	var lacquer := _lit(Color(0.42, 0.06, 0.05), 0.55)
	var black := _lit(Color(0.05, 0.05, 0.06), 0.5)
	var stone := make_stone("prop")
	for sx in [-1.0, 1.0]:
		var x: float = sx * 3.3
		_mesh(g, _cyl(0.36, 0.42, 6.2, 14), lacquer, Vector3(x, 3.1, 0))
		_mesh(g, _cyl(0.5, 0.5, 0.35, 14), black, Vector3(x, 0.17, 0))
		_mesh(g, _box(Vector3(1.2, 0.4, 1.2)), stone, Vector3(x, -0.1, 0))
		_mesh(g, _cyl(0.4, 0.4, 0.25, 14), black, Vector3(x, 5.2, 0))
	_mesh(g, _box(Vector3(8.0, 0.32, 0.4)), lacquer, Vector3(0, 5.0, 0))   # nuki
	_mesh(g, _box(Vector3(10.6, 0.34, 0.8)), black, Vector3(0, 6.35, 0))   # kasagi (lower)
	_mesh(g, _box(Vector3(11.2, 0.22, 1.0)), black, Vector3(0, 6.62, 0), Vector3(0, 0, 0))
	_mesh(g, _box(Vector3(2.2, 0.22, 1.0)), black, Vector3(-5.9, 6.78, 0), Vector3(0, 0, 14))
	_mesh(g, _box(Vector3(2.2, 0.22, 1.0)), black, Vector3(5.9, 6.78, 0), Vector3(0, 0, -14))
	_mesh(g, _box(Vector3(0.5, 1.1, 0.35)), lacquer, Vector3(0, 5.75, 0))   # gakuzuka
	_add_shimenawa(g)
	# red banners hanging inside the gate
	_add_banner(g, Vector3(-1.6, 4.9, 0.1), 0.0, 1.0)
	_add_banner(g, Vector3(1.6, 4.9, 0.1), 0.0, 1.0)

static func _add_pillars(root: Node3D) -> void:
	var stone := make_stone("prop")
	var spots := [
		[Vector3(-15.5, 0, -9.0), 4.2, 8.0, true], [Vector3(-14.5, 0, 4.0), 2.6, 3.0, false],
		[Vector3(15.0, 0, -4.5), 5.0, -6.0, true], [Vector3(15.6, 0, 9.0), 2.2, 10.0, false],
		[Vector3(9.5, 0, -15.0), 3.4, 0.0, true], [Vector3(-9.0, 0, 15.5), 4.4, -4.0, true],
		[Vector3(5.5, 0, 15.5), 2.0, 5.0, false], [Vector3(-16.0, 0, -15.0), 3.0, 0.0, true],
	]
	for s in spots:
		var p: Vector3 = s[0]
		var h: float = s[1]
		var g := Node3D.new()
		g.position = p
		root.add_child(g)
		_mesh(g, _box(Vector3(1.5, 0.35, 1.5)), stone, Vector3(0, 0.1, 0))
		_mesh(g, _cyl(0.46, 0.52, h, 10), stone, Vector3(0, h * 0.5 + 0.28, 0))
		if s[3]:
			# snapped top and a toppled drum beside it
			_mesh(g, _cyl(0.4, 0.44, 0.5, 10), stone, Vector3(0, h + 0.5, 0), Vector3(14, 0, 10))
			_mesh(g, _cyl(0.46, 0.46, 1.3, 10), stone, Vector3(1.4, 0.46, 0.8), Vector3(0, 40, 90))
		else:
			_mesh(g, _box(Vector3(0.7, 0.3, 0.6)), stone, Vector3(0.1, h + 0.4, 0), Vector3(8, 20, 22))

static func _add_lanterns(root: Node3D) -> void:
	var stone := make_stone("prop")
	var spots := [
		Vector3(-8, 0, -13.2), Vector3(8, 0, -13.2), Vector3(13.2, 0, -7), Vector3(13.2, 0, 7),
		Vector3(-13.2, 0, 6), Vector3(-13.2, 0, -6), Vector3(-6, 0, 13.2), Vector3(7, 0, 13.2),
	]
	var seed_i := 0
	for p in spots:
		var g := Node3D.new()
		g.name = "StoneLantern"
		g.position = p
		root.add_child(g)
		var win := ShaderMaterial.new()
		win.shader = FLAME_SHADER
		win.set_shader_parameter("seed", float(seed_i) * 1.7)
		seed_i += 1
		_mesh(g, _box(Vector3(0.7, 0.22, 0.7)), stone, Vector3(0, 0.11, 0))
		_mesh(g, _cyl(0.13, 0.16, 0.9, 8), stone, Vector3(0, 0.67, 0))
		_mesh(g, _box(Vector3(0.62, 0.14, 0.62)), stone, Vector3(0, 1.19, 0))
		_mesh(g, _box(Vector3(0.4, 0.38, 0.4)), stone, Vector3(0, 1.45, 0))
		_mesh(g, _box(Vector3(0.28, 0.26, 0.46)), win, Vector3(0, 1.45, 0), Vector3.ZERO, false)
		_mesh(g, _box(Vector3(0.46, 0.26, 0.28)), win, Vector3(0, 1.45, 0), Vector3.ZERO, false)
		_mesh(g, _cyl(0.04, 0.58, 0.34, 4), stone, Vector3(0, 1.8, 0), Vector3(0, 45, 0))
		_mesh(g, _cyl(0.0, 0.1, 0.14, 8), stone, Vector3(0, 2.04, 0))
		var l := AshFlickerLight.new()
		l.light_color = Color(1.0, 0.58, 0.28)
		l.light_energy = 2.4
		l.omni_range = 9.0
		l.omni_attenuation = 1.3
		l.shadow_enabled = false
		l.position = Vector3(0, 1.55, 0)
		g.add_child(l)
		var pool := MeshInstance3D.new()
		var pq := QuadMesh.new()
		pq.size = Vector2(3.8, 3.8)
		pool.mesh = pq
		pool.material_override = _glow_material(Color(1.0, 0.5, 0.2, 0.26))
		pool.rotation_degrees.x = -90
		pool.position = Vector3(0, 0.03, 0)
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(pool)

static func _add_banner(parent: Node3D, pos: Vector3, yaw_deg: float, size_mul: float) -> void:
	var h := 3.0 * size_mul
	var q := PlaneMesh.new()
	q.size = Vector2(1.1 * size_mul, h)
	q.orientation = PlaneMesh.FACE_Z
	q.subdivide_depth = 12
	q.subdivide_width = 2
	var m := ShaderMaterial.new()
	m.shader = BANNER_SHADER
	m.set_shader_parameter("height", h)
	m.set_shader_parameter("phase", _rng.randf() * 6.0)
	m.set_shader_parameter("speed", _rng.randf_range(1.0, 1.7))
	var mi := MeshInstance3D.new()
	mi.name = "Banner"
	mi.mesh = q
	mi.material_override = m
	mi.position = pos - Vector3(0, h * 0.5, 0)
	mi.rotation_degrees.y = yaw_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

static func _add_banners(root: Node3D) -> void:
	var wood := _lit(Color(0.12, 0.08, 0.06), 0.8)
	# [position, yaw facing the arena]
	var spots := [
		[Vector3(-3.5, 0, -13.8), 0.0], [Vector3(3.5, 0, -13.8), 0.0],
		[Vector3(13.8, 0, -2.5), 90.0], [Vector3(13.8, 0, 3.0), 90.0],
		[Vector3(-13.8, 0, -3.0), 270.0], [Vector3(-13.8, 0, 2.5), 270.0],
		[Vector3(-2.0, 0, 13.8), 180.0], [Vector3(4.0, 0, 13.8), 180.0],
	]
	for s in spots:
		var g := Node3D.new()
		g.position = s[0]
		g.rotation_degrees.y = s[1]
		root.add_child(g)
		_mesh(g, _cyl(0.06, 0.08, 4.6, 6), wood, Vector3(0, 2.3, 0))
		_mesh(g, _box(Vector3(1.4, 0.07, 0.07)), wood, Vector3(0, 4.35, 0))
		_mesh(g, _cyl(0.0, 0.12, 0.2, 6), _lit(Color(0.7, 0.55, 0.2), 0.4), Vector3(0, 4.7, 0))
		_add_banner(g, Vector3(0, 4.3, 0.04), 0.0, 1.0)

static func _add_rubble(root: Node3D) -> void:
	var stone := make_stone("prop")
	for i in 46:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(12.6, 21.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var s := _rng.randf_range(0.25, 0.8)
		_mesh(root, _box(Vector3(s * 1.3, s * 0.7, s)), stone, p + Vector3(0, s * 0.25, 0),
			Vector3(_rng.randf_range(-12, 12), _rng.randf_range(0, 180), _rng.randf_range(-12, 12)))
	# a few outer fallen wall blocks near the corners
	for c in [Vector3(-12.9, 0, -12.9), Vector3(12.9, 0, -12.9), Vector3(12.9, 0, 12.9), Vector3(-12.9, 0, 12.9)]:
		_mesh(root, _box(Vector3(1.4, 0.8, 1.4)), stone, c + Vector3(0, 0.2, 0), Vector3(6, 25, -8))

# ---------------------------------------------------------------- shimenawa / helpers

static var _soft_tex: GradientTexture2D
static var _leaf_tex: ImageTexture

static func soft_dot() -> GradientTexture2D:
	if _soft_tex == null:
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		grad.offsets = PackedFloat32Array([0.0, 1.0])
		_soft_tex = GradientTexture2D.new()
		_soft_tex.gradient = grad
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(1.0, 0.5)
		_soft_tex.width = 64
		_soft_tex.height = 64
	return _soft_tex

## Procedural five-lobed maple leaf silhouette (alpha cut), white so it can be tinted.
static func leaf_texture() -> ImageTexture:
	if _leaf_tex == null:
		var n := 48
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var dx := (x + 0.5) / n - 0.5
				var dy := (y + 0.5) / n - 0.5
				var r := sqrt(dx * dx + dy * dy)
				var th := atan2(dy, dx)
				var edge := 0.3 + 0.17 * pow(absf(cos(2.5 * (th + PI * 0.5))), 1.5)
				var stalk := absf(dx) < 0.02 and dy > 0.0 and dy < 0.46
				var a := 1.0 if (r < edge or stalk) else 0.0
				var vein := 0.75 if absf(dx) < 0.012 else 1.0
				img.set_pixel(x, y, Color(vein, vein, vein, a))
		_leaf_tex = ImageTexture.create_from_image(img)
	return _leaf_tex

static func _glow_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	m.albedo_texture = soft_dot()
	return m

static func _add_shimenawa(g: Node3D) -> void:
	var rope_a := _lit(Color(0.6, 0.5, 0.32), 0.95)
	var rope_b := _lit(Color(0.4, 0.32, 0.2), 0.95)
	var paper := _lit(Color(0.86, 0.83, 0.76), 0.9, Color(0.9, 0.85, 0.75), 0.18)
	var segs := 14
	var half := 3.55
	var prev := Vector3(-half, 4.62, 0.32)
	for i in range(1, segs + 1):
		var t := float(i) / segs
		var x := lerpf(-half, half, t)
		var y := 4.62 - 0.5 * sin(t * PI)
		var cur := Vector3(x, y, 0.32)
		var mid := (prev + cur) * 0.5
		var seg_len := prev.distance_to(cur)
		var ang := atan2(cur.y - prev.y, cur.x - prev.x)
		_mesh(g, _cyl(0.085, 0.085, seg_len * 1.04, 6), rope_a if i % 2 == 0 else rope_b, mid, Vector3(0, 0, rad_to_deg(ang) + 90.0), false)
		prev = cur
	# shide: zigzag paper streamers hanging from the rope
	for i in 6:
		var t := (i + 0.5) / 6.0
		var x := lerpf(-half, half, t)
		var top := 4.62 - 0.5 * sin(t * PI) - 0.08
		for k in 3:
			var flip := 1.0 if k % 2 == 0 else -1.0
			_mesh(g, _box(Vector3(0.24, 0.2, 0.012)), paper, Vector3(x + flip * 0.05, top - 0.14 - k * 0.19, 0.34), Vector3(0, 0, flip * 28.0), false)

# ---------------------------------------------------------------- dressing

static func _add_katanas(root: Node3D) -> void:
	var blade := _lit(Color(0.72, 0.74, 0.8), 0.3)
	blade.metallic = 0.75
	var wrap := _lit(Color(0.07, 0.06, 0.07), 0.8)
	var guard := _lit(Color(0.16, 0.13, 0.1), 0.5)
	guard.metallic = 0.6
	var cloth := _lit(Color(0.5, 0.06, 0.07), 0.95, Color(0.5, 0.05, 0.05), 0.12)
	var ember := _lit(Color(0.2, 0.05, 0.02), 0.9, Color(1.0, 0.35, 0.1), 2.2)
	# [position, yaw, lean (deg), visible blade length]
	var spots := [
		[Vector3(-10.9, 0, -3.5), 20.0, 12.0, 0.85], [Vector3(-6.4, 0, 10.9), -30.0, -14.0, 0.5],
		[Vector3(10.7, 0, 5.0), 100.0, 10.0, 0.9], [Vector3(3.5, 0, -10.9), 170.0, 16.0, 0.6],
		[Vector3(-10.6, 0, 8.5), 60.0, -9.0, 0.7], [Vector3(10.9, 0, -8.5), 140.0, 14.0, 0.45],
		[Vector3(-13.6, 0, -9.0), 15.0, 12.0, 0.9], [Vector3(13.8, 0, 11.0), 80.0, -8.0, 0.8],
		[Vector3(-4.0, 0, -13.4), 0.0, 10.0, 0.6],
	]
	for s in spots:
		var g := Node3D.new()
		g.name = "BrokenKatana"
		g.position = s[0]
		g.rotation_degrees = Vector3(0, s[1], s[2])
		root.add_child(g)
		var bl: float = s[3]
		_mesh(g, _box(Vector3(0.04, bl, 0.012)), blade, Vector3(0, bl * 0.5 - 0.12, 0))
		_mesh(g, _box(Vector3(0.04, 0.12, 0.012)), blade, Vector3(0.012, bl - 0.08, 0), Vector3(0, 0, -28))
		var top := bl - 0.12
		_mesh(g, _cyl(0.085, 0.085, 0.014, 10), guard, Vector3(0, top + 0.04, 0))
		_mesh(g, _box(Vector3(0.034, 0.3, 0.034)), wrap, Vector3(0, top + 0.2, 0))
		_mesh(g, _box(Vector3(0.036, 0.04, 0.036)), cloth, Vector3(0, top + 0.2, 0))
		_mesh(g, _box(Vector3(0.012, 0.32, 0.1)), cloth, Vector3(0.03, top + 0.0, 0.03), Vector3(8, 0, 12), false)
		# glowing cracks where it pierces the stone
		_mesh(g, _box(Vector3(0.2, 0.012, 0.03)), ember, Vector3(0, -0.1, 0), Vector3(0, 30, 0), false)
		_mesh(g, _box(Vector3(0.03, 0.012, 0.16)), ember, Vector3(0, -0.1, 0), Vector3(0, 30, 0), false)

static func _beam(parent: Node3D, length: float, pos: Vector3, rot: Vector3, mat: Material, glow: Material) -> void:
	_mesh(parent, _box(Vector3(length, 0.26, 0.26)), mat, pos, rot)
	# ember seam along the charred wood
	_mesh(parent, _box(Vector3(length * 0.6, 0.02, 0.05)), glow, pos + Vector3(0, 0.13, 0), rot, false)

static func _add_debris(root: Node3D) -> void:
	var char_wood := _lit(Color(0.06, 0.05, 0.05), 0.95)
	var tile := _lit(Color(0.1, 0.1, 0.115), 0.7)
	var ember := _lit(Color(0.2, 0.05, 0.02), 0.9, Color(1.0, 0.35, 0.1), 1.8)
	var clusters := [
		[Vector3(-14.0, 0, -2.0), 20.0], [Vector3(-8.5, 0, -14.2), -15.0], [Vector3(6.5, 0, -14.0), 40.0],
		[Vector3(14.8, 0, 3.0), 85.0], [Vector3(14.2, 0, -10.5), 10.0], [Vector3(-14.5, 0, 10.0), 55.0],
		[Vector3(0.5, 0, 14.5), 5.0], [Vector3(-11.8, 0, -11.8), 45.0],
	]
	for c in clusters:
		var g := Node3D.new()
		g.name = "ShrineDebris"
		g.position = c[0]
		g.rotation_degrees.y = c[1]
		root.add_child(g)
		_beam(g, 2.6, Vector3(0, 0.3, 0), Vector3(0, 0, 8), char_wood, ember)
		_beam(g, 1.9, Vector3(0.5, 0.18, 0.55), Vector3(0, 35, -4), char_wood, ember)
		_beam(g, 3.2, Vector3(-0.3, 0.55, -0.4), Vector3(0, -12, 24), char_wood, ember)
		for i in 5:
			_mesh(g, _box(Vector3(0.5, 0.05, 0.38)), tile, Vector3(_rng.randf_range(-1.6, 1.6), 0.05 + i * 0.01, _rng.randf_range(0.7, 1.6)), Vector3(0, _rng.randf_range(0, 180), _rng.randf_range(-10, 10)))
		_mesh(g, _cyl(0.18, 0.18, 1.4, 8), char_wood, Vector3(0.2, 0.18, -1.0), Vector3(0, 20, 90))

static func _add_trees(root: Node3D) -> void:
	# dead maples; only on the far (screen-top / left) sides so the camera never looks through them
	var bark := _lit(Color(0.07, 0.055, 0.055), 0.95)
	var leaf_mats: Array[StandardMaterial3D] = []
	for col in [Color(0.34, 0.04, 0.06), Color(0.45, 0.07, 0.06), Color(0.26, 0.03, 0.05)]:
		var lmat := _lit(col, 0.9, Color(0.6, 0.05, 0.05), 0.08)
		lmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		leaf_mats.append(lmat)
	var spots := [
		[Vector3(-15.2, 0, -6.5), 6.0], [Vector3(-13.6, 0, -14.8), 7.2], [Vector3(10.2, 0, -14.6), 5.4],
		[Vector3(-16.4, 0, 5.5), 5.6], [Vector3(16.0, 0, -11.8), 6.4], [Vector3(-6.0, 0, -16.8), 5.0],
	]
	for s in spots:
		var g := Node3D.new()
		g.name = "DeadMaple"
		g.position = s[0]
		g.rotation_degrees.y = _rng.randf_range(0, 360)
		root.add_child(g)
		var h: float = s[1] * 0.55
		_mesh(g, _cyl(0.2, 0.42, h, 7), bark, Vector3(0, h * 0.5, 0), Vector3(0, 0, _rng.randf_range(-6, 6)))
		for i in 5:
			var ang := float(i) / 5.0 * 360.0 + _rng.randf_range(-20, 20)
			var tilt := _rng.randf_range(38, 62)
			var bl := _rng.randf_range(1.2, 2.1)
			var arm := Node3D.new()
			arm.position = Vector3(0, h * _rng.randf_range(0.8, 1.0), 0)
			arm.rotation_degrees = Vector3(0, ang, tilt)
			g.add_child(arm)
			_mesh(arm, _cyl(0.05, 0.14, bl, 5), bark, Vector3(0, bl * 0.5, 0))
			for k in 3:
				var sm := SphereMesh.new()
				sm.radius = 0.55
				sm.height = 0.7
				sm.radial_segments = 12
				sm.rings = 6
				var tuft := _mesh(arm, sm, leaf_mats[(i + k) % 3], Vector3(_rng.randf_range(-0.4, 0.4), bl + _rng.randf_range(-0.1, 0.5), _rng.randf_range(-0.4, 0.4)), Vector3(_rng.randf_range(-20, 20), 0, 0), false)
				tuft.scale = Vector3(_rng.randf_range(1.0, 1.5), 0.55, _rng.randf_range(1.0, 1.4))
	# fallen leaves on the ground (MultiMesh, one draw call)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(0.2, 0.2)
	q.orientation = PlaneMesh.FACE_Y
	mm.mesh = q
	mm.instance_count = 100
	for i in 100:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(10.6, 19.0)
		if _rng.randf() < 0.2:
			r = _rng.randf_range(2.0, 11.0)
		var pos := Vector3(cos(a) * r, 0.02 + _rng.randf() * 0.01, sin(a) * r)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), pos))
		mm.set_instance_color(i, Color(0.3, 0.035, 0.04).lerp(Color(0.5, 0.08, 0.05), _rng.randf()))
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = leaf_texture()
	fm.vertex_color_use_as_albedo = true
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	fm.alpha_scissor_threshold = 0.5
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.roughness = 1.0
	var inst := MultiMeshInstance3D.new()
	inst.name = "FallenLeaves"
	inst.multimesh = mm
	inst.material_override = fm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(inst)

# ---------------------------------------------------------------- weather

static func _particles(parent: Node3D, node_name: String, amount: int, lifetime: float, at: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = node_name
	p.amount = AshEnvQuality.scaled(amount)
	p.lifetime = lifetime
	p.preprocess = lifetime
	p.position = at
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-28, -14, -28), Vector3(56, 28, 56))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p

static func _ramp(stops: Array) -> GradientTexture1D:
	var ramp := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for s in stops:
		offs.append(s[0])
		cols.append(s[1])
	ramp.offsets = offs
	ramp.colors = cols
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	return rt

static func _flake_quad(size: float, additive: bool, color: Color) -> QuadMesh:
	var qm := QuadMesh.new()
	qm.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = soft_dot()
	m.albedo_color = color
	m.disable_receive_shadows = true
	qm.material = m
	return qm

static func _falling(pm: ParticleProcessMaterial, extents: Vector3, vmin: float, vmax: float, wind: Vector3) -> void:
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(0.25, -1, 0.1)
	pm.spread = 14.0
	pm.initial_velocity_min = vmin
	pm.initial_velocity_max = vmax
	pm.gravity = wind
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	pm.turbulence_noise_scale = 1.8

static func _add_weather(root: Node3D) -> void:
	var rig := AshAtmosphereRig.new()
	rig.name = "Weather"
	root.add_child(rig)
	var top := Vector3(0, 10, 0)
	var ext := Vector3(19, 0.3, 19)
	# fine grey ash flakes, slow and drifting
	var flakes := _particles(rig, "AshFlakes", 520, 9.0, top)
	var fm := ParticleProcessMaterial.new()
	_falling(fm, ext, 0.8, 1.3, Vector3(0.12, 0.0, 0.04))
	fm.scale_min = 0.5
	fm.scale_max = 1.5
	fm.color_ramp = _ramp([[0.0, Color(1, 1, 1, 0.0)], [0.08, Color(1, 1, 1, 1.0)], [0.85, Color(1, 1, 1, 1.0)], [1.0, Color(1, 1, 1, 0.0)]])
	flakes.process_material = fm
	flakes.draw_pass_1 = _flake_quad(0.075, false, Color(0.82, 0.83, 0.9))
	# a few big soft foreground flakes for depth
	var big := _particles(rig, "AshFlakesNear", 36, 9.0, top)
	var bm := ParticleProcessMaterial.new()
	_falling(bm, ext, 1.0, 1.6, Vector3(0.2, 0.0, 0.06))
	bm.color_ramp = _ramp([[0.0, Color(1, 1, 1, 0.0)], [0.1, Color(1, 1, 1, 0.28)], [0.85, Color(1, 1, 1, 0.28)], [1.0, Color(1, 1, 1, 0.0)]])
	big.process_material = bm
	big.draw_pass_1 = _flake_quad(0.26, false, Color(0.75, 0.76, 0.84))
	# glowing embers drifting down with the ash
	var glow := _particles(rig, "EmberFlakes", 70, 9.0, top)
	var gm := ParticleProcessMaterial.new()
	_falling(gm, ext, 0.5, 0.9, Vector3(0.1, 0.0, 0.04))
	gm.scale_min = 0.6
	gm.scale_max = 1.3
	gm.color_ramp = _ramp([[0.0, Color(1, 0.7, 0.3, 0.0)], [0.1, Color(1, 0.6, 0.25, 1.0)], [0.5, Color(1, 0.4, 0.15, 0.9)], [1.0, Color(0.8, 0.15, 0.05, 0.0)]])
	glow.process_material = gm
	glow.draw_pass_1 = _flake_quad(0.09, true, Color(2.6, 1.0, 0.3))
	# embers rising from the cracked ground
	var rise := _particles(rig, "EmbersRising", 90, 8.0, Vector3(0, 0.3, 0))
	var rm := ParticleProcessMaterial.new()
	rm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rm.emission_box_extents = Vector3(15, 0.2, 15)
	rm.direction = Vector3(0.3, 1, 0.1)
	rm.spread = 25.0
	rm.initial_velocity_min = 0.3
	rm.initial_velocity_max = 0.9
	rm.gravity = Vector3(0.2, 0.25, -0.1)
	rm.scale_min = 0.5
	rm.scale_max = 1.3
	rm.turbulence_enabled = true
	rm.turbulence_noise_strength = 0.6
	rm.turbulence_noise_scale = 2.0
	rm.color_ramp = _ramp([[0.0, Color(1, 0.75, 0.35, 0.0)], [0.2, Color(1, 0.55, 0.2, 1.0)], [1.0, Color(0.8, 0.2, 0.08, 0.0)]])
	rise.process_material = rm
	rise.draw_pass_1 = _flake_quad(0.07, true, Color(2.4, 0.85, 0.25))
	# drifting crimson maple leaves
	var leaves := _particles(rig, "RedLeaves", 18, 11.0, Vector3(0, 8, 0))
	var lm := ParticleProcessMaterial.new()
	lm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	lm.emission_box_extents = Vector3(19, 0.5, 19)
	lm.direction = Vector3(0.4, -1, 0.2)
	lm.spread = 20.0
	lm.initial_velocity_min = 0.2
	lm.initial_velocity_max = 0.6
	lm.gravity = Vector3(0.45, -0.3, 0.15)
	lm.damping_min = 0.2
	lm.damping_max = 0.4
	lm.angle_min = 0.0
	lm.angle_max = 360.0
	lm.angular_velocity_min = -160.0
	lm.angular_velocity_max = 160.0
	lm.particle_flag_rotate_y = true
	lm.turbulence_enabled = true
	lm.turbulence_noise_strength = 0.5
	lm.turbulence_noise_scale = 1.5
	leaves.process_material = lm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.15, 0.15)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.albedo_texture = leaf_texture()
	m.albedo_color = Color(0.62, 0.07, 0.06)
	qm.material = m
	leaves.draw_pass_1 = qm

# ---------------------------------------------------------------- mist / post

static func _add_mist(root: Node3D) -> void:
	var nt := NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.012
	fn.fractal_octaves = 3
	nt.noise = fn
	nt.seamless = true
	nt.width = 256
	nt.height = 256
	var layers := [[0.14, 52.0, 0.15, Vector2(0.012, 0.006)], [0.45, 46.0, 0.1, Vector2(-0.008, 0.01)], [0.9, 40.0, 0.07, Vector2(0.006, -0.012)]]
	for i in layers.size():
		var l: Array = layers[i]
		var pm := PlaneMesh.new()
		pm.size = Vector2(l[1], l[1])
		var m := ShaderMaterial.new()
		m.shader = MIST_SHADER
		m.set_shader_parameter("noise_tex", nt)
		m.set_shader_parameter("density", l[2])
		m.set_shader_parameter("drift", l[3])
		m.set_shader_parameter("mist_color", Color(0.2, 0.2, 0.25))
		var mi := MeshInstance3D.new()
		mi.name = "Mist%d" % i
		mi.mesh = pm
		mi.material_override = m
		mi.position = Vector3(0, l[0], 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)

static func _add_post_fx(root: Node3D) -> void:
	var layer := CanvasLayer.new()
	layer.name = "PostFX"
	layer.layer = 1  # below the HUD (10) and pause menu (20)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = VIGNETTE_SHADER
	m.set_shader_parameter("tint", Color(0.035, 0.012, 0.02))
	rect.material = m
	layer.add_child(rect)
	root.add_child(layer)
