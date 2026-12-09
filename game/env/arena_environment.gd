class_name AshArenaEnvironment
extends RefCounted
## Dark-fantasy Japanese ruins at night: moonlit stone arena, torii, lanterns,
## banners, embers, mist. Everything is built from primitives and shaders in code.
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
	_add_environment(root)
	_add_lights(root)
	_add_outer_ground(root)
	_add_torii(root, Vector3(0, 0, -17.5), 0.0)
	_add_pillars(root)
	_add_lanterns(root)
	_add_banners(root)
	_add_rubble(root)
	_add_moon(root)
	_add_embers(root)
	_add_leaves(root)
	_add_mist(root)
	_add_post_fx(root)

# ---------------------------------------------------------------- floor / walls

static func make_stone(kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STONE_SHADER
	match kind:
		"floor":
			m.set_shader_parameter("tile_size", 2.0)
			m.set_shader_parameter("ring_strength", 0.8)
			m.set_shader_parameter("puddle_amount", 0.5)
		"wall":
			m.set_shader_parameter("tile_size", 0.9)
			m.set_shader_parameter("stone_a", Color(0.24, 0.24, 0.28))
			m.set_shader_parameter("stone_b", Color(0.16, 0.17, 0.2))
			m.set_shader_parameter("puddle_amount", 0.0)
			m.set_shader_parameter("moss_amount", 0.6)
		"ground":
			m.set_shader_parameter("tile_size", 3.0)
			m.set_shader_parameter("grid_strength", 0.0)
			m.set_shader_parameter("stone_a", Color(0.07, 0.085, 0.09))
			m.set_shader_parameter("stone_b", Color(0.04, 0.05, 0.06))
			m.set_shader_parameter("moss_amount", 0.9)
			m.set_shader_parameter("puddle_amount", 0.3)
		"prop":
			m.set_shader_parameter("tile_size", 0.7)
			m.set_shader_parameter("stone_a", Color(0.27, 0.27, 0.3))
			m.set_shader_parameter("stone_b", Color(0.19, 0.2, 0.23))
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
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.02, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.55, 0.64)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.ssao_power = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.2, 0.26, 0.38)
	env.fog_density = 0.004
	env.volumetric_fog_enabled = false
	env.volumetric_fog_density = 0.012
	env.volumetric_fog_albedo = Color(0.55, 0.65, 0.85)
	env.volumetric_fog_emission = Color(0.02, 0.03, 0.05)
	env.volumetric_fog_length = 48.0
	env.volumetric_fog_anisotropy = 0.35
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 0.92
	var we := WorldEnvironment.new()
	we.name = "ArenaEnvironment"
	we.environment = env
	root.add_child(we)

static func _add_lights(root: Node3D) -> void:
	var moon := DirectionalLight3D.new()
	moon.name = "Moonlight"
	moon.rotation_degrees = MOON_DIR_DEG
	moon.light_color = Color(0.72, 0.8, 1.0)
	moon.light_energy = 1.25
	moon.shadow_enabled = true
	moon.shadow_blur = 1.6
	moon.shadow_opacity = 0.85
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 40.0
	moon.light_volumetric_fog_energy = 1.0
	root.add_child(moon)
	# faint warm kicker from below-ember side so shadows are not dead flat
	var fill := DirectionalLight3D.new()
	fill.name = "EmberFill"
	fill.rotation_degrees = Vector3(-30, 150, 0)
	fill.light_color = Color(1.0, 0.5, 0.3)
	fill.light_energy = 0.18
	fill.light_specular = 0.0
	root.add_child(fill)

static func _add_outer_ground(root: Node3D) -> void:
	var m := MeshInstance3D.new()
	m.name = "OuterGround"
	var pm := PlaneMesh.new()
	pm.size = Vector2(150, 150)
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
	# hanging rope with paper streamers
	var rope := _lit(Color(0.55, 0.45, 0.28), 0.9)
	_mesh(g, _cyl(0.07, 0.07, 6.6, 6), rope, Vector3(0, 4.55, 0.3), Vector3(0, 0, 90))
	var paper := _lit(Color(0.75, 0.72, 0.65), 0.9)
	for i in 5:
		_mesh(g, _box(Vector3(0.22, 0.55, 0.02)), paper, Vector3(-2.4 + i * 1.2, 4.2, 0.32), Vector3(0, 0, _rng.randf_range(-8, 8)))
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

static func _add_moon(root: Node3D) -> void:
	var basis := Basis.from_euler(MOON_DIR_DEG * (PI / 180.0))
	var dir := -basis.z
	var moon := MeshInstance3D.new()
	moon.name = "MoonDisc"
	var sm := SphereMesh.new()
	sm.radius = 4.5
	sm.height = 9.0
	moon.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.6, 1.7, 2.0)
	moon.material_override = mat
	moon.position = -dir * 120.0
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(moon)
	var halo := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(26, 26)
	halo.mesh = qm
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.6, 0.7, 1.0, 0.5), Color(0.3, 0.4, 0.8, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	hm.albedo_texture = gt
	halo.material_override = hm
	halo.position = moon.position + dir * 2.0
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo)

# ---------------------------------------------------------------- particles

static func _particles(root: Node3D, node_name: String, amount: int, lifetime: float, extents: Vector3, at: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = node_name
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = lifetime
	p.position = at
	p.local_coords = false
	p.visibility_aabb = AABB(-extents - Vector3(2, 6, 2), extents * 2.0 + Vector3(4, 12, 4))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(p)
	return p

static func _add_embers(root: Node3D) -> void:
	var p := _particles(root, "Embers", 110, 8.0, Vector3(15, 0.2, 15), Vector3(0, 0.3, 0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(15, 0.2, 15)
	pm.direction = Vector3(0.3, 1, 0.1)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0.2, 0.25, -0.1)
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 2.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 0.75, 0.35, 0.0), Color(1, 0.55, 0.2, 1.0), Color(0.8, 0.2, 0.08, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	p.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.055, 0.055)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(2.4, 0.85, 0.25)
	qm.material = m
	p.draw_pass_1 = qm

static func _add_leaves(root: Node3D) -> void:
	var p := _particles(root, "RedLeaves", 36, 10.0, Vector3(16, 3, 16), Vector3(0, 5.5, 0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(16, 0.5, 16)
	pm.direction = Vector3(0.4, -1, 0.2)
	pm.spread = 20.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.5
	pm.gravity = Vector3(0.5, -0.55, 0.2)
	pm.damping_min = 0.2
	pm.damping_max = 0.4
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.angular_velocity_min = -180.0
	pm.angular_velocity_max = 180.0
	pm.particle_flag_rotate_y = true
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	pm.turbulence_noise_scale = 1.5
	p.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.17, 0.11)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.85, 0.12, 0.07)
	qm.material = m
	p.draw_pass_1 = qm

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
		m.set_shader_parameter("mist_color", Color(0.16, 0.2, 0.3))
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
	rect.material = m
	layer.add_child(rect)
	root.add_child(layer)
