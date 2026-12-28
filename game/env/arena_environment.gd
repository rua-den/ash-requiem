class_name AshArenaEnvironment
extends RefCounted
## ASH REQUIEM: the burned gothic capital under a smoke-veiled ember moon. Cold ash-grey
## stone, broken arches and buttresses, gallows, iron braziers, tattered war banners, dead trees,
## falling ash and embers.
## Everything is built from primitives and shaders in code.
## All props sit outside the 24x24 play floor and have no collision.

## Brazier light reach in metres (was 10). Small props (brazier iron, outer rubble) cast no moon shadow: fewer shadow-pass draw calls.
const BRAZIER_LIGHT_RANGE := 7.0
const STONE_SHADER := preload("res://game/vfx/shaders/stone_floor.gdshader")
const BANNER_SHADER := preload("res://game/vfx/shaders/banner_sway.gdshader")
const MIST_SHADER := preload("res://game/vfx/shaders/mist.gdshader")
const VIGNETTE_SHADER := preload("res://game/vfx/shaders/vignette_grain.gdshader")
const FLAME_SHADER := preload("res://game/vfx/shaders/flame_glow.gdshader")

const HALF := 12.0
## Arena roots built here; a change of the Effects setting is applied to each of them in place.
const LIVE_GROUP := &"ash_env_live"
const PARTICLE_AMOUNT_META := &"ash_base_amount"
const STONE_KIND_META := &"ash_stone_kind"
const MOON_DIR_DEG := Vector3(-55, -35, 0)

static var _rng := RandomNumberGenerator.new()

static func build(root: Node3D) -> void:
	_rng.seed = 20261210
	root.add_to_group(LIVE_GROUP)
	if root.is_inside_tree():
		AshEnvQuality.apply_aa(root.get_viewport())
	_add_environment(root)
	_add_sky(root)
	_add_lights(root)
	_add_outer_ground(root)
	_add_gate_ruin(root, Vector3(0, 0, -16.2), 0.0)
	_add_pillars(root)
	_add_buttresses(root)
	_add_spires(root)
	_add_braziers(root)
	_add_gallows(root)
	_add_banners(root)
	_add_rubble(root)
	_add_broken_swords(root)
	_add_debris(root)
	_add_trees(root)
	_add_weather(root)
	_add_mist(root)
	_add_grounding(root)
	_add_post_fx(root)

## Applies the current quality preset to the viewport and every live arena without rebuilding it. Scenes that
## were not built here (campaign maps) keep their own environment and lights.
static func refresh_live(tree: SceneTree) -> void:
	AshEnvQuality.apply_aa(tree.root)
	for arena in tree.get_nodes_in_group(LIVE_GROUP):
		var we := arena.get_node_or_null("ArenaEnvironment") as WorldEnvironment
		if we != null:
			_apply_environment_quality(we.environment)
		var moon := arena.get_node_or_null("Moonlight") as DirectionalLight3D
		if moon != null:
			_apply_moon_quality(moon)
		for node in arena.find_children("*", "GPUParticles3D", true, false):
			if node.has_meta(PARTICLE_AMOUNT_META):
				var amount := AshEnvQuality.scaled(int(node.get_meta(PARTICLE_AMOUNT_META)))
				# assigning restarts the emitter, so leave an unchanged one alone
				if (node as GPUParticles3D).amount != amount:
					(node as GPUParticles3D).amount = amount
		for node in arena.find_children("*", "MeshInstance3D", true, false):
			var mat := (node as MeshInstance3D).material_override as ShaderMaterial
			if mat != null and mat.has_meta(STONE_KIND_META):
				_apply_stone_quality(mat)

static func _apply_environment_quality(env: Environment) -> void:
	var q := AshEnvQuality.preset()
	env.glow_enabled = bool(q["glow"])
	env.ssao_enabled = bool(q["ssao"])
	env.volumetric_fog_enabled = bool(q["volumetric_fog"])

static func _apply_moon_quality(moon: DirectionalLight3D) -> void:
	moon.shadow_contact_shadows_allow = bool(AshEnvQuality.preset()["contact_shadows"])

static func _apply_stone_quality(m: ShaderMaterial) -> void:
	var q := AshEnvQuality.preset()
	var cracks := float(q["ember_cracks"])
	match String(m.get_meta(STONE_KIND_META)):
		"floor":
			m.set_shader_parameter("crack_glow", 0.55 * cracks)
			m.set_shader_parameter("seam_glow", 0.5 * cracks)
			m.set_shader_parameter("relief", float(q["relief"]))
		"ground":
			m.set_shader_parameter("crack_glow", 0.7 * cracks)

# ---------------------------------------------------------------- floor / walls

static func make_stone(kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STONE_SHADER
	match kind:
		"floor":
			# darker, warmer stone than the fighters: characters and telegraphs read against it
			m.set_shader_parameter("tile_size", 3.0)
			m.set_shader_parameter("stone_a", Color(0.355, 0.313, 0.284))
			m.set_shader_parameter("stone_b", Color(0.307, 0.267, 0.244))
			m.set_shader_parameter("grout", Color(0.12, 0.105, 0.095))
			m.set_shader_parameter("polished_wear", 0.91)
			m.set_shader_parameter("dust_color", Color(0.42, 0.34, 0.28))
			m.set_shader_parameter("puddle_tint", Color(0.05, 0.045, 0.06))
			m.set_shader_parameter("moss", Color(0.07, 0.06, 0.06))
			m.set_shader_parameter("ring_strength", 0.2)
			m.set_shader_parameter("glyph_strength", 0.28)
			m.set_shader_parameter("glyph_color", Color(1.0, 0.62, 0.26))
			m.set_shader_parameter("glyph_emit", 0.32)
			m.set_shader_parameter("puddle_amount", 0.14)
			m.set_shader_parameter("flatten", 0.1)
			m.set_shader_parameter("grid_strength", 0.56)
			m.set_shader_parameter("dust_amount", 0.24)
		"wall":
			m.set_shader_parameter("tile_size", 1.06)
			m.set_shader_parameter("polished_wear", 0.53)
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
			m.set_shader_parameter("crack_scale", 0.4)
			m.set_shader_parameter("dust_amount", 0.7)
		"prop":
			m.set_shader_parameter("tile_size", 0.92)
			m.set_shader_parameter("polished_wear", 0.46)
			m.set_shader_parameter("stone_a", Color(0.31, 0.3, 0.32))
			m.set_shader_parameter("stone_b", Color(0.21, 0.205, 0.225))
			m.set_shader_parameter("puddle_amount", 0.0)
			m.set_shader_parameter("moss_amount", 0.5)
	m.set_meta(STONE_KIND_META, kind)
	_apply_stone_quality(m)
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
	var far := body.position.x + body.position.z < 0.0
	var mat := make_stone("wall")
	var x := -length * 0.5
	while x < length * 0.5 - 0.1:
		var w := minf(_rng.randf_range(1.1, 2.8), length * 0.5 - x)
		# far walls (screen-top side) rise into broken battlements; near ones stay low so they never hide the floor
		var top_h := size.y * (2.6 if far else 1.0)
		var h := _rng.randf_range(0.3 * top_h, top_h)
		if _rng.randf() < 0.35:
			h = top_h
		var depth := 0.8 if far else 0.55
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
		if h >= top_h - 0.01 and w > 1.3:
			_add_merlons(chunk, bm.size, along_x, mat)
		x += w + 0.02

## Crenellations on a full-height wall chunk: alternating merlons along the top edge.
static func _add_merlons(chunk: MeshInstance3D, csize: Vector3, along_x: bool, mat: Material) -> void:
	var length := csize.x if along_x else csize.z
	var n := int(length / 0.7)
	for i in n:
		if i % 2 == 1:
			continue
		var t := -length * 0.5 + (float(i) + 0.5) * (length / float(n))
		var ms := Vector3(0.34, 0.3, 0.3) if along_x else Vector3(0.3, 0.3, 0.34)
		_mesh(chunk, _box(ms), mat, Vector3(t, csize.y * 0.5 + 0.15, 0) if along_x else Vector3(0, csize.y * 0.5 + 0.15, t), Vector3.ZERO, false)

static func _first_mesh(body: Node) -> MeshInstance3D:
	for c in body.get_children():
		if c is MeshInstance3D:
			return c
	return null

# ---------------------------------------------------------------- environment

static func _add_environment(root: Node3D) -> void:
	var env := Environment.new()
	# the sky is a canvas layer drawn behind the 3D world (see _add_sky)
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.4, 0.38)  # dim warm-neutral night fill
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.glow_intensity = 0.55
	env.glow_strength = 0.9
	env.glow_bloom = 0.015
	env.glow_hdr_threshold = 1.25  # only flames, embers and glyphs bloom; telegraphs and UI stay crisp
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.ssao_power = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.17, 0.12, 0.12)
	env.fog_density = 0.004
	env.fog_sky_affect = 0.0
	# light ash-smoke haze: lamps and the ember kicker catch it, the arena stays readable
	env.volumetric_fog_density = 0.012
	env.volumetric_fog_albedo = Color(0.55, 0.52, 0.55)
	env.volumetric_fog_emission = Color(0.05, 0.03, 0.03)
	env.volumetric_fog_emission_energy = 0.4
	env.volumetric_fog_length = 40.0
	env.volumetric_fog_anisotropy = 0.45
	env.volumetric_fog_ambient_inject = 0.0
	_apply_environment_quality(env)
	# grade: desaturated ash, firm contrast, cold-blue shadows and ash-gold highlights
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.16
	env.adjustment_saturation = 1.0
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
			Color(0.0, 0.0, 0.008), Color(0.18, 0.18, 0.2), Color(0.5, 0.497, 0.49),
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
	moon.light_color = Color(0.82, 0.86, 1.0)
	moon.light_energy = 1.0
	moon.shadow_enabled = true
	moon.shadow_blur = 1.6
	moon.shadow_opacity = 0.85
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 40.0
	moon.light_volumetric_fog_energy = 1.0
	_apply_moon_quality(moon)
	root.add_child(moon)
	# faint crimson-ember kicker from the far side so shadows are not dead flat
	var fill := DirectionalLight3D.new()
	fill.name = "EmberFill"
	fill.rotation_degrees = Vector3(-30, 150, 0)
	fill.light_color = Color(1.0, 0.5, 0.3)
	fill.light_energy = 0.55
	fill.light_specular = 0.0
	fill.light_volumetric_fog_energy = 0.6
	root.add_child(fill)
	# cold rim from behind the fighters (screen-top side): separates silhouettes from the floor
	var rim := DirectionalLight3D.new()
	rim.name = "RimLight"
	rim.rotation_degrees = Vector3(-18, 225, 0)
	rim.light_color = Color(0.6, 0.72, 1.0)
	rim.light_energy = 0.6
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

## A broken gothic gate: two buttressed piers, a pointed arch whose right rib has collapsed,
## tattered war banners inside the opening.
static func _add_gate_ruin(root: Node3D, at: Vector3, yaw_deg: float) -> void:
	var g := Node3D.new()
	g.name = "GateRuin"
	g.position = at
	g.rotation_degrees.y = yaw_deg
	root.add_child(g)
	var stone := make_stone("prop")
	var iron := _lit(Color(0.05, 0.05, 0.06), 0.5)
	var spring := 5.2
	var span := 7.2
	for sx in [-1.0, 1.0]:
		var x: float = sx * 3.9
		_mesh(g, _box(Vector3(1.5, 0.5, 1.5)), stone, Vector3(x, 0.1, 0))
		_mesh(g, _box(Vector3(1.1, spring, 1.1)), stone, Vector3(x, spring * 0.5 + 0.3, 0))
		_mesh(g, _box(Vector3(0.7, 3.6, 1.0)), stone, Vector3(x + sx * 0.9, 1.9, 0.0))   # buttress
		_mesh(g, _box(Vector3(0.5, 1.4, 0.8)), stone, Vector3(x + sx * 1.3, 0.9, 0.0))
		_mesh(g, _cyl(0.0, 0.34, 0.9, 4), stone, Vector3(x + sx * 0.9, 4.15, 0), Vector3(0, 45, 0))   # pinnacle
	# pointed arch: two arcs meeting at the apex; the right rib breaks off early
	var y0 := spring + 0.3
	for side in [-1.0, 1.0]:
		var last := 1.04 if side < 0.0 else 0.55
		var steps := 6
		for i in steps:
			var t0 := PI - last * float(i) / steps
			var t1 := PI - last * float(i + 1) / steps
			var m0 := Vector2(-side * (span * 0.5 + span * cos(t0)), y0 + span * sin(t0))
			var m1 := Vector2(-side * (span * 0.5 + span * cos(t1)), y0 + span * sin(t1))
			var mid := (m0 + m1) * 0.5
			var ang := atan2(m1.y - m0.y, m1.x - m0.x)
			_mesh(g, _box(Vector3(m0.distance_to(m1) * 1.06, 0.5, 0.8)), stone, Vector3(mid.x, mid.y, 0), Vector3(0, 0, rad_to_deg(ang)))
	# fallen keystone and ribs on the ground
	_mesh(g, _box(Vector3(1.6, 0.5, 0.8)), stone, Vector3(2.6, 0.25, 1.6), Vector3(4, 25, 8))
	_mesh(g, _cyl(0.0, 0.34, 0.9, 4), stone, Vector3(-1.4, 0.2, 2.2), Vector3(0, 0, 80))
	# iron crossbar between the piers for the banners
	_mesh(g, _box(Vector3(span - 0.6, 0.1, 0.1)), iron, Vector3(0, 4.9, 0.1))
	_add_banner(g, Vector3(-1.6, 4.85, 0.12), 0.0, 1.0)
	_add_banner(g, Vector3(1.6, 4.85, 0.12), 0.0, 1.0)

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
		g.scale = Vector3.ONE * (1.5 if p.x + p.z < 0.0 else 1.15)
		root.add_child(g)
		_mesh(g, _box(Vector3(1.5, 0.35, 1.5)), stone, Vector3(0, 0.1, 0))
		_mesh(g, _cyl(0.46, 0.52, h, 10), stone, Vector3(0, h * 0.5 + 0.28, 0))
		if s[3]:
			# snapped top and a toppled drum beside it
			_mesh(g, _cyl(0.4, 0.44, 0.5, 10), stone, Vector3(0, h + 0.5, 0), Vector3(14, 0, 10))
			_mesh(g, _cyl(0.46, 0.46, 1.3, 10), stone, Vector3(1.4, 0.46, 0.8), Vector3(0, 40, 90))
		else:
			_mesh(g, _box(Vector3(0.7, 0.3, 0.6)), stone, Vector3(0.1, h + 0.4, 0), Vector3(8, 20, 22))

static func _add_braziers(root: Node3D) -> void:
	var iron := _lit(Color(0.045, 0.045, 0.05), 0.55)
	iron.metallic = 0.5
	var spots := [
		Vector3(-4.5, 0, -13.2), Vector3(8, 0, -13.2), Vector3(13.2, 0, -7), Vector3(13.2, 0, 7),
		Vector3(-13.2, 0, 9.5), Vector3(-13.2, 0, -8), Vector3(-6, 0, 13.2), Vector3(7, 0, 13.2),
	]
	var seed_i := 0
	for p in spots:
		var g := Node3D.new()
		g.name = "IronBrazier%d" % seed_i
		g.position = p
		g.scale = Vector3.ONE * (1.5 if p.x + p.z < 0.0 else 1.3)   # bolder silhouette; the near ones stay smaller
		root.add_child(g)
		var fire := ShaderMaterial.new()
		fire.shader = FLAME_SHADER
		fire.set_shader_parameter("seed", float(seed_i) * 1.7)
		seed_i += 1
		# three splayed legs, bowl, rim
		for k in 3:
			var leg := Node3D.new()
			leg.rotation_degrees.y = float(k) * 120.0 + 20.0
			g.add_child(leg)
			_mesh(leg, _cyl(0.03, 0.04, 1.2, 5), iron, Vector3(0.17, 0.58, 0), Vector3(0, 0, -9), false)
		_mesh(g, _cyl(0.44, 0.2, 0.3, 10), iron, Vector3(0, 1.2, 0), Vector3.ZERO, false)
		_mesh(g, _cyl(0.47, 0.47, 0.05, 10), iron, Vector3(0, 1.36, 0), Vector3.ZERO, false)
		# fire: two crossed cones of flickering emissive glow
		_mesh(g, _cyl(0.0, 0.26, 0.62, 6), fire, Vector3(0, 1.66, 0), Vector3.ZERO, false)
		_mesh(g, _cyl(0.0, 0.17, 0.46, 5), fire, Vector3(0.09, 1.58, 0.05), Vector3(0, 30, 0), false)
		var l := AshFlickerLight.new()
		l.light_color = Color(1.0, 0.58, 0.28)
		l.light_energy = 3.2
		l.omni_range = BRAZIER_LIGHT_RANGE
		l.omni_attenuation = 1.3
		l.shadow_enabled = false
		l.position = Vector3(0, 1.7, 0)
		g.add_child(l)
		# soft flame halo, camera-facing, so the fire reads as a real blaze
		var halo := MeshInstance3D.new()
		var hq := QuadMesh.new()
		hq.size = Vector2(1.1, 1.5)
		var hm := _glow_material(Color(1.0, 0.5, 0.18, 0.34))
		hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		hq.material = hm
		halo.mesh = hq
		halo.position = Vector3(0, 1.85, 0)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(halo)
		var pool := MeshInstance3D.new()
		var pq := QuadMesh.new()
		pq.size = Vector2(4.6, 4.6)
		pool.mesh = pq
		pool.material_override = _glow_material(Color(1.0, 0.5, 0.2, 0.2))
		pool.rotation_degrees.x = -90
		pool.position = Vector3(0, 0.03, 0)
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(pool)

## Flying buttresses on the far (screen-top / left) sides: a tapering pier outside the wall
## and a broken arched strut reaching toward it. Yaw makes +z point at the arena.
static func _add_buttresses(root: Node3D) -> void:
	var stone := make_stone("prop")
	var spots := [
		[Vector3(-14.6, 0, -9.2), 0.0, 6.0], [Vector3(-14.6, 0, -1.0), 0.0, 5.0], [Vector3(-14.6, 0, 8.0), 0.0, 5.6],
		[Vector3(-8.0, 0, -14.6), 270.0, 6.4], [Vector3(2.0, 0, -14.8), 270.0, 5.2], [Vector3(10.0, 0, -14.6), 270.0, 5.8],
	]
	for s in spots:
		var g := Node3D.new()
		g.name = "Buttress%d" % g.get_instance_id()
		g.position = s[0]
		g.rotation_degrees.y = s[1]
		root.add_child(g)
		var h: float = s[2]
		_mesh(g, _box(Vector3(0.9, 0.5, 0.9)), stone, Vector3(0, 0.15, 0))
		_mesh(g, _box(Vector3(0.7, h, 0.7)), stone, Vector3(0, h * 0.5 + 0.4, 0))
		_mesh(g, _box(Vector3(0.5, h * 0.4, 0.5)), stone, Vector3(0, h + 0.4 + h * 0.2, 0))
		_mesh(g, _cyl(0.0, 0.32, 0.8, 4), stone, Vector3(0, h * 1.4 + 0.8, 0), Vector3(0, 45, 0))
		var steps := 5
		var r := 2.2
		for i in steps:
			var t0 := float(i) / steps * 1.15
			var t1 := float(i + 1) / steps * 1.15
			var m0 := Vector2(r * (1.0 - cos(t0)), h * 0.9 + r * sin(t0) * 0.75)
			var m1 := Vector2(r * (1.0 - cos(t1)), h * 0.9 + r * sin(t1) * 0.75)
			var mid := (m0 + m1) * 0.5
			var ang := atan2(m1.y - m0.y, m1.x - m0.x)
			_mesh(g, _box(Vector3(m0.distance_to(m1) * 1.08, 0.38, 0.4)), stone, Vector3(mid.x, mid.y, 0), Vector3(0, 0, rad_to_deg(ang)))

## Broken stone spires far outside the floor: stepped shaft, steep cone or snapped top.
static func _add_spires(root: Node3D) -> void:
	var stone := make_stone("prop")
	var spots := [
		[Vector3(-17.6, 0, -12.0), 9.0, true], [Vector3(-12.0, 0, -17.6), 11.0, false], [Vector3(5.0, 0, -18.0), 8.0, true],
		[Vector3(17.5, 0, -14.0), 10.0, false], [Vector3(-18.0, 0, 3.0), 7.0, true],
	]
	for s in spots:
		var g := Node3D.new()
		g.name = "Spire%d" % g.get_instance_id()
		g.position = s[0]
		root.add_child(g)
		var h: float = s[1]
		_mesh(g, _box(Vector3(2.2, 1.0, 2.2)), stone, Vector3(0, 0.5, 0))
		_mesh(g, _box(Vector3(1.6, h, 1.6)), stone, Vector3(0, h * 0.5 + 1.0, 0))
		_mesh(g, _box(Vector3(1.9, 0.3, 1.9)), stone, Vector3(0, h + 1.0, 0))
		if s[2]:
			_mesh(g, _cyl(0.0, 1.0, 4.0, 4), stone, Vector3(0, h + 3.1, 0), Vector3(0, 45, 0))
		else:
			_mesh(g, _box(Vector3(1.1, 0.8, 1.0)), stone, Vector3(0.1, h + 1.6, 0), Vector3(10, 20, 14))
			_mesh(g, _cyl(0.0, 1.0, 3.2, 4), stone, Vector3(2.4, 0.9, 1.6), Vector3(0, 30, 80))

## Gallows: post, beam, brace, hanging chain with an empty iron cage.
static func _add_gallows(root: Node3D) -> void:
	var wood := _lit(Color(0.06, 0.045, 0.04), 0.9)
	var iron := _lit(Color(0.05, 0.05, 0.055), 0.5)
	iron.metallic = 0.5
	var ember := _lit(Color(0.2, 0.05, 0.02), 0.9, Color(1.0, 0.35, 0.1), 1.8)
	for s in [[Vector3(-14.2, 0, -12.6), 20.0], [Vector3(14.6, 0, -9.6), 160.0], [Vector3(-12.4, 0, 13.4), -35.0]]:
		var g := Node3D.new()
		g.name = "Gallows%d" % g.get_instance_id()
		g.position = s[0]
		g.rotation_degrees.y = s[1]
		root.add_child(g)
		_mesh(g, _box(Vector3(0.3, 4.6, 0.3)), wood, Vector3(0, 2.3, 0))
		_mesh(g, _box(Vector3(2.8, 0.26, 0.26)), wood, Vector3(1.3, 4.5, 0))
		_mesh(g, _box(Vector3(1.0, 0.16, 0.16)), wood, Vector3(0.45, 3.95, 0), Vector3(0, 0, 45))
		_mesh(g, _box(Vector3(1.6, 0.3, 1.6)), wood, Vector3(0, 0.1, 0))
		_mesh(g, _cyl(0.014, 0.014, 1.5, 4), iron, Vector3(2.2, 3.75, 0))
		_mesh(g, _cyl(0.2, 0.2, 0.7, 8), iron, Vector3(2.2, 2.7, 0), Vector3.ZERO, false)
		_mesh(g, _box(Vector3(0.5, 0.025, 0.025)), ember, Vector3(2.2, 2.5, 0), Vector3.ZERO, false)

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
	var wood := _lit(Color(0.045, 0.04, 0.045), 0.55)
	wood.metallic = 0.4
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
		var sp: Vector3 = s[0]
		g.scale = Vector3.ONE * (1.7 if sp.x + sp.z < 0.0 else 1.2)   # tall war standards on the far side, modest on the near
		root.add_child(g)
		_mesh(g, _cyl(0.06, 0.08, 4.6, 6), wood, Vector3(0, 2.3, 0))
		_mesh(g, _box(Vector3(1.4, 0.07, 0.07)), wood, Vector3(0, 4.35, 0))
		_mesh(g, _cyl(0.0, 0.1, 0.5, 4), wood, Vector3(0, 4.85, 0), Vector3(0, 45, 0))   # spear finial
		_add_banner(g, Vector3(0, 4.3, 0.04), 0.0, 1.0)

static func _add_rubble(root: Node3D) -> void:
	var stone := make_stone("prop")
	for i in 46:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(12.6, 21.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var s := _rng.randf_range(0.25, 0.8)
		_mesh(root, _box(Vector3(s * 1.3, s * 0.7, s)), stone, p + Vector3(0, s * 0.25, 0),
			Vector3(_rng.randf_range(-12, 12), _rng.randf_range(0, 180), _rng.randf_range(-12, 12)), false)
	# a few outer fallen wall blocks near the corners
	for c in [Vector3(-12.9, 0, -12.9), Vector3(12.9, 0, -12.9), Vector3(12.9, 0, 12.9), Vector3(-12.9, 0, 12.9)]:
		_mesh(root, _box(Vector3(1.4, 0.8, 1.4)), stone, c + Vector3(0, 0.2, 0), Vector3(6, 25, -8), false)

# ---------------------------------------------------------------- helpers

static var _soft_tex: GradientTexture2D
static var _scrap_tex: ImageTexture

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

## Procedural ragged-edged ash scrap (alpha cut), white so it can be tinted.
static func scrap_texture() -> ImageTexture:
	if _scrap_tex == null:
		var n := 32
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var dx := ((x + 0.5) / n - 0.5) * 1.3
				var dy := (y + 0.5) / n - 0.5
				var r := sqrt(dx * dx + dy * dy)
				var th := atan2(dy, dx)
				var edge := 0.3 + 0.08 * sin(th * 5.0 + 1.0) + 0.06 * sin(th * 9.0)
				var shade := 0.7 + 0.3 * absf(sin(dx * 30.0))
				img.set_pixel(x, y, Color(shade, shade, shade, 1.0 if r < edge else 0.0))
		_scrap_tex = ImageTexture.create_from_image(img)
	return _scrap_tex

static func _glow_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	m.albedo_texture = soft_dot()
	return m

# ---------------------------------------------------------------- dressing

static func _add_broken_swords(root: Node3D) -> void:
	var blade := _lit(Color(0.6, 0.62, 0.68), 0.35)
	blade.metallic = 0.75
	var wrap := _lit(Color(0.07, 0.06, 0.07), 0.8)
	var guard := _lit(Color(0.16, 0.13, 0.1), 0.5)
	guard.metallic = 0.6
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
		g.name = "BrokenSword%d" % g.get_instance_id()
		g.position = s[0]
		g.rotation_degrees = Vector3(0, s[1], s[2])
		root.add_child(g)
		var bl: float = s[3]
		_mesh(g, _box(Vector3(0.08, bl, 0.016)), blade, Vector3(0, bl * 0.5 - 0.12, 0))
		_mesh(g, _box(Vector3(0.05, 0.14, 0.016)), blade, Vector3(0.012, bl - 0.08, 0), Vector3(0, 0, -28))
		var top := bl - 0.12
		_mesh(g, _box(Vector3(0.44, 0.045, 0.05)), guard, Vector3(0, top + 0.03, 0))   # cross-guard
		_mesh(g, _box(Vector3(0.04, 0.3, 0.04)), wrap, Vector3(0, top + 0.2, 0))
		_mesh(g, _cyl(0.05, 0.05, 0.03, 8), guard, Vector3(0, top + 0.37, 0))   # pommel
		# glowing cracks where it pierces the stone
		_mesh(g, _box(Vector3(0.2, 0.012, 0.03)), ember, Vector3(0, -0.1, 0), Vector3(0, 30, 0), false)
		_mesh(g, _box(Vector3(0.03, 0.012, 0.16)), ember, Vector3(0, -0.1, 0), Vector3(0, 30, 0), false)

static func _beam(parent: Node3D, length: float, pos: Vector3, rot: Vector3, mat: Material, glow: Material) -> void:
	_mesh(parent, _box(Vector3(length, 0.26, 0.26)), mat, pos, rot)
	# ember seam along the charred wood
	_mesh(parent, _box(Vector3(length * 0.6, 0.02, 0.05)), glow, pos + Vector3(0, 0.13, 0), rot, false)

static func _add_debris(root: Node3D) -> void:
	var char_wood := _lit(Color(0.06, 0.05, 0.05), 0.95)
	var tile := _lit(Color(0.1, 0.1, 0.115), 0.7)   # slate shards
	var ember := _lit(Color(0.2, 0.05, 0.02), 0.9, Color(1.0, 0.35, 0.1), 1.8)
	var clusters := [
		[Vector3(-14.0, 0, -2.0), 20.0], [Vector3(-8.5, 0, -14.2), -15.0], [Vector3(6.5, 0, -14.0), 40.0],
		[Vector3(14.8, 0, 3.0), 85.0], [Vector3(14.2, 0, -10.5), 10.0], [Vector3(-14.5, 0, 10.0), 55.0],
		[Vector3(0.5, 0, 14.5), 5.0], [Vector3(-11.8, 0, -11.8), 45.0],
	]
	for c in clusters:
		var g := Node3D.new()
		g.name = "BurntTimber%d" % g.get_instance_id()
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
	# dead leafless trees; only on the far (screen-top / left) sides so the camera never looks through them
	var bark := _lit(Color(0.07, 0.065, 0.065), 0.95)
	var spots := [
		[Vector3(-15.2, 0, -6.5), 6.0], [Vector3(-13.6, 0, -14.8), 7.2], [Vector3(10.2, 0, -14.6), 5.4],
		[Vector3(-16.4, 0, 5.5), 5.6], [Vector3(16.0, 0, -11.8), 6.4], [Vector3(-6.0, 0, -16.8), 5.0],
	]
	for s in spots:
		var g := Node3D.new()
		g.name = "DeadTree%d" % g.get_instance_id()
		g.position = s[0]
		g.rotation_degrees.y = _rng.randf_range(0, 360)
		root.add_child(g)
		var h: float = s[1] * 0.55
		_mesh(g, _cyl(0.2, 0.42, h, 7), bark, Vector3(0, h * 0.5, 0), Vector3(0, 0, _rng.randf_range(-6, 6)))
		for i in 5:
			var ang := float(i) / 5.0 * 360.0 + _rng.randf_range(-20, 20)
			var tilt := _rng.randf_range(38, 62)
			var bl := _rng.randf_range(1.4, 2.3)
			var arm := Node3D.new()
			arm.position = Vector3(0, h * _rng.randf_range(0.8, 1.0), 0)
			arm.rotation_degrees = Vector3(0, ang, tilt)
			g.add_child(arm)
			_mesh(arm, _cyl(0.04, 0.14, bl, 5), bark, Vector3(0, bl * 0.5, 0))
			for k in 2:
				var twig := Node3D.new()
				twig.position = Vector3(0, bl * _rng.randf_range(0.55, 0.9), 0)
				twig.rotation_degrees = Vector3(_rng.randf_range(-40, 40), _rng.randf_range(0, 360), _rng.randf_range(30, 60) * (1.0 if k == 0 else -1.0))
				arm.add_child(twig)
				var tl := _rng.randf_range(0.6, 1.1)
				_mesh(twig, _cyl(0.015, 0.05, tl, 4), bark, Vector3(0, tl * 0.5, 0), Vector3.ZERO, false)
	# ash drifts on the ground (MultiMesh, one draw call): soft grey patches
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	q.orientation = PlaneMesh.FACE_Y
	mm.mesh = q
	mm.instance_count = 60
	for i in 60:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(10.6, 19.0)
		var pos := Vector3(cos(a) * r, 0.02 + _rng.randf() * 0.01, sin(a) * r)
		var sc := _rng.randf_range(0.6, 1.5)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(sc * 1.4, 1.0, sc)), pos))
		mm.set_instance_color(i, Color(0.3, 0.26, 0.24, _rng.randf_range(0.1, 0.24)))
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = soft_dot()
	fm.vertex_color_use_as_albedo = true
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var inst := MultiMeshInstance3D.new()
	inst.name = "AshDrifts"
	inst.multimesh = mm
	inst.material_override = fm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(inst)

# ---------------------------------------------------------------- weather

static func _particles(parent: Node3D, node_name: String, amount: int, lifetime: float, at: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = node_name
	p.amount = AshEnvQuality.scaled(amount)
	p.set_meta(PARTICLE_AMOUNT_META, amount)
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
	var flakes := _particles(rig, "AshFlakes", 640, 9.0, top)
	var fm := ParticleProcessMaterial.new()
	_falling(fm, ext, 0.8, 1.3, Vector3(0.12, 0.0, 0.04))
	fm.scale_min = 0.4
	fm.scale_max = 1.3
	fm.color_ramp = _ramp([[0.0, Color(1, 1, 1, 0.0)], [0.08, Color(1, 1, 1, 1.0)], [0.85, Color(1, 1, 1, 1.0)], [1.0, Color(1, 1, 1, 0.0)]])
	flakes.process_material = fm
	flakes.draw_pass_1 = _flake_quad(0.055, false, Color(0.86, 0.82, 0.8))
	# a few big soft foreground flakes for depth
	var big := _particles(rig, "AshFlakesNear", 14, 9.0, top)
	var bm := ParticleProcessMaterial.new()
	_falling(bm, ext, 1.0, 1.6, Vector3(0.2, 0.0, 0.06))
	bm.color_ramp = _ramp([[0.0, Color(1, 1, 1, 0.0)], [0.1, Color(1, 1, 1, 0.16)], [0.85, Color(1, 1, 1, 0.16)], [1.0, Color(1, 1, 1, 0.0)]])
	big.process_material = bm
	big.draw_pass_1 = _flake_quad(0.1, false, Color(0.78, 0.74, 0.72))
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
	# dark charred scraps tumbling in the wind
	var leaves := _particles(rig, "CharScraps", 18, 11.0, Vector3(0, 8, 0))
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
	m.albedo_texture = scrap_texture()
	m.albedo_color = Color(0.09, 0.08, 0.085)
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
	var layers := [[0.14, 52.0, 0.11, Vector2(0.012, 0.006)], [0.45, 46.0, 0.07, Vector2(-0.008, 0.01)], [0.9, 40.0, 0.05, Vector2(0.006, -0.012)]]
	for i in layers.size():
		var l: Array = layers[i]
		var pm := PlaneMesh.new()
		pm.size = Vector2(l[1], l[1])
		var m := ShaderMaterial.new()
		m.shader = MIST_SHADER
		m.set_shader_parameter("noise_tex", nt)
		m.set_shader_parameter("density", l[2])
		m.set_shader_parameter("drift", l[3])
		m.set_shader_parameter("mist_color", Color(0.22, 0.17, 0.16))
		var mi := MeshInstance3D.new()
		mi.name = "Mist%d" % i
		mi.mesh = pm
		mi.material_override = m
		mi.position = Vector3(0, l[0], 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)

static func _add_grounding(root: Node3D) -> void:
	var g := AshActorGrounding.new()
	g.name = "ActorGrounding"
	root.add_child(g)

static func _add_post_fx(root: Node3D) -> void:
	var layer := CanvasLayer.new()
	layer.name = "PostFX"
	layer.layer = 1  # below the HUD (10) and pause menu (20)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = VIGNETTE_SHADER
	m.set_shader_parameter("tint", Color(0.03, 0.012, 0.015))
	m.set_shader_parameter("vignette", 0.5)
	rect.material = m
	layer.add_child(rect)
	root.add_child(layer)
