
extends Node3D
## Visual dressing for the outer avenue. The layout owns all collision and markers.

const Sections := preload("res://game/campaign/veyr/terrain/section_paths.gd")
const STONE := preload("res://game/campaign/veyr/terrain/ashfield_ruin.gdshader")
const AIR := preload("res://game/campaign/veyr/terrain/ashfield_air.gdshader")
const MASONRY := Color("716667")
const CUT_STONE := Color("8b7970")
const DARK_STONE := Color("4c4147")
const TIMBER := Color("38282a")
const BRASS := Color("aa7f51")
const IRON := Color("55474b")
const CLOTH := Color("6e2b36")
const ROAD_EDGE := 7.15

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func build() -> void:
	_rng.seed = 4371
	var background := _group("BurnedQuarters")
	# Continuous ground beneath the relief prevents a void at either camera edge.
	var ground := BoxMesh.new()
	ground.size = Vector3(138.0, 3.0, 90.0)
	_instance(background, "BuriedDistrict", ground, Vector3(0, -8.1, 6), _mat(Color("3b353c")))
	var terraces := _surface()
	for side: float in [-1.0, 1.0]:
		_terrace(terraces, side)
		# Tall shells sit beyond the far parapet. The camera-facing side has collapsed.
		for bay: int in 10:
			var z: float = 15.5 - bay * 5.35
			var base: float = clampf((-z - 14.0) * 0.45, 0.0, 3.0) - 0.68
			var at := Vector3(side * 9.6, base, z)
			if side < 0:
				_arcade(terraces, _bank(at), 3.5, _rng.randf_range(1.7, 3.0), bay % 4 != 2)
			elif bay not in [3, 4, 5]:
				_collapsed_wall(terraces, _bank(at), _rng.randi_range(1, 3))
			var distant := Vector3(side * _rng.randf_range(16.0, 20.0), -3.2, z + 2.0)
			_shell(terraces, _bank(distant), _rng.randf_range(3.6, 6.5), side < 0)
		for index: int in 76:
			var z: float = _rng.randf_range(-33.0, 19.0)
			var base: float = clampf((-z - 14.0) * 0.45, 0.0, 3.0) - 0.81
			var at := Vector3(side * _rng.randf_range(8.24, 15.0), base, z)
			var size := Vector3(_rng.randf_range(0.23, 1.6), _rng.randf_range(0.12, 0.57),
				_rng.randf_range(0.25, 1.12))
			_block(terraces, _bank(at) + Vector3.UP * size.y * 0.35, size,
				MASONRY.darkened(_rng.randf_range(0.0, 0.43)), _rng.randf_range(-PI, PI), 0.24)
		for index: int in 14:
			var z: float = 17.0 - index * 3.69
			var y: float = clampf((-z - 14.0) * 0.56, 0.0, 3.0) - 0.65
			var start := Vector3(side * _rng.randf_range(7.9, 10.6), y, z)
			var end: Vector3 = start + Vector3(side * _rng.randf_range(1.2, 3.4), _rng.randf_range(0.38, 1.35), _rng.randf_range(-1.8, 1.7))
			_beam(terraces, _bank(start), _bank(end), _rng.randf_range(0.11, 0.25), TIMBER)
	# Return walls and slumped rubble at the southern edge are outside the start parapet.
	for index: int in 13:
		var x: float = -16.0 + index * 1.65
		_block(terraces, Vector3(x, -0.9, 15.22), Vector3(1.78, 1.5, 2.45),
			DARK_STONE.lightened(_rng.randf_range(0.0, 0.24)), _rng.randf_range(-0.16, 0.16), 0.21)
	_instance(background, "StreetMasonry", _finish(terraces), Vector3.ZERO, _ruin_material())
	_build_line()
	_build_fall()


## Carry the outboard distance from the old shoulder to the real eroded rim.
func _bank(at: Vector3) -> Vector3:
	if at.z < -14.0 or at.z > 13.0:
		return at
	var section: Vector4 = Sections.sample(Sections.FIELD, at.z)
	return Vector3(at.x + section.x + signf(at.x) * (section.w * 0.5 - 7.0), at.y + section.y, at.z)


func _terrace(surface: SurfaceTool, side: float) -> void:
	var near := PackedVector3Array()
	var far := PackedVector3Array()
	var foot := PackedVector3Array()
	for index: int in 15:
		var z: float = 21.0 - index * 4.15
		var grade: float = clampf((-z - 14.0) * 0.6, 0.0, 3.0)
		near.append(_bank(Vector3(side * ROAD_EDGE, grade - 0.64, z)))
		far.append(_bank(Vector3(side * _rng.randf_range(14.0, 17.8), grade - _rng.randf_range(0.75, 1.8), z)))
		foot.append(Vector3(side * _rng.randf_range(22.0, 27.0), -7.2, z))
	for index: int in 14:
		var shade: Color = DARK_STONE.lightened(_rng.randf_range(0.0, 0.15))
		_quad(surface, near[index], near[index + 1], far[index + 1], far[index], shade, Vector3.UP)
		_quad(surface, far[index], far[index + 1], foot[index + 1], foot[index], shade.darkened(0.25), Vector3.UP)


func _arcade(surface: SurfaceTool, at: Vector3, width: float, rise: float, complete: bool) -> void:
	# The wall plane lies along the road. Tapered blocks trace a clear arch silhouette.
	for side: float in [-1.0, 1.0]:
		var jamb := at + Vector3(0, 0, side * width * 0.5)
		_block(surface, jamb + Vector3.UP * 0.17, Vector3(1.8, 0.34, 1.42), CUT_STONE)
		for course: int in 4:
			var stone := jamb + Vector3.UP * (0.52 + course * rise * 0.23)
			_block(surface, stone, Vector3(1.28, rise * 0.21, 0.83),
				MASONRY.lightened(_rng.randf_range(0.0, 0.17)), _rng.randf_range(-0.055, 0.05), 0.095)
		_block(surface, jamb + Vector3.UP * (rise + 0.1), Vector3(1.55, 0.23, 0.96), CUT_STONE)
	for segment: int in (11 if complete else 5):
		var lower: float = PI * segment / 11.0 + 0.016
		var upper: float = PI * (segment + 1) / 11.0 - 0.016
		var inner: float = (width - 0.78) * 0.5
		var outer: float = inner + 0.76
		var center: Vector3 = at + Vector3.UP * (rise + 0.1)
		_arch_stone(surface, center, inner, outer, lower, upper,
			CUT_STONE.darkened(_rng.randf_range(0.0, 0.25)))
	if complete:
		_block(surface, at + Vector3.UP * (rise + width * 0.5 + 0.27),
			Vector3(1.66, 0.28, width + 1.3), CUT_STONE, 0.015, 0.16)
		var stump := at + Vector3(0, rise + width * 0.5 + 0.72, -1.15)
		_block(surface, stump, Vector3(1.32, 0.7, 1.8), MASONRY, -0.03, 0.35)


func _arch_stone(surface: SurfaceTool, center: Vector3, inner: float, outer: float, lower: float,
		upper: float, color: Color) -> void:
	var rim := PackedVector3Array()
	for point: Vector2 in [Vector2(inner, lower), Vector2(outer, lower), Vector2(outer, upper), Vector2(inner, upper)]:
		rim.append(center + Vector3(0.72, sin(point.y) * point.x, cos(point.y) * point.x))
	var back: Vector3 = Vector3.LEFT * 1.44
	_quad(surface, rim[0], rim[1], rim[2], rim[3], color, Vector3.RIGHT)
	_quad(surface, rim[0] + back, rim[1] + back, rim[2] + back, rim[3] + back, color, Vector3.LEFT)
	for edge: int in 4:
		var next: int = (edge + 1) % 4
		var normal: Vector3 = (rim[next] - rim[edge]).cross(back).normalized()
		_quad(surface, rim[edge], rim[next], rim[next] + back, rim[edge] + back, color.darkened(0.12), normal)


func _collapsed_wall(surface: SurfaceTool, at: Vector3, height: int) -> void:
	for course: int in height:
		for stone: int in 4 - course:
			var offset := Vector3(0, 0.28 + course * 0.45, stone * 0.85 - 1.2 + course * 0.26)
			_block(surface, at + offset, Vector3(1.13, 0.41, 0.82), MASONRY,
				_rng.randf_range(-0.075, 0.075), 0.17)
	for index: int in 4:
		var tip := at + Vector3(_rng.randf_range(-0.3, 2.7), 0.08, _rng.randf_range(-2.0, 2.0))
		_block(surface, tip, Vector3(0.47, 0.27, 0.76), CUT_STONE, _rng.randf_range(-PI, PI), 0.27)


func _shell(surface: SurfaceTool, at: Vector3, height: float, far_side: bool) -> void:
	var color: Color = DARK_STONE if far_side else DARK_STONE.darkened(0.1)
	var width: float = _rng.randf_range(2.5, 4.3)
	var jamb: float = _rng.randf_range(0.45, 0.83)
	for side: float in [-1.0, 1.0]:
		var z: float = at.z + side * width * 0.5
		var h: float = height * _rng.randf_range(0.58, 1.34)
		_block(surface, Vector3(at.x, at.y + h * 0.5, z), Vector3(1.8, h, jamb), color, 0.0, 0.25)
	_block(surface, at + Vector3.UP * height * 0.71, Vector3(1.48, 0.35, width), color.lightened(0.1), 0.0, 0.18)
	_block(surface, at + Vector3.UP * height * 0.15, Vector3(1.65, height * 0.3, width), color, 0.0, 0.18)
	var start: Vector3 = at + Vector3(-0.7, height * 0.72, width * 0.4)
	var end: Vector3 = at + Vector3(1.3, height * 0.25, -width * 0.45)
	_beam(surface, start, end, 0.26, TIMBER)

func _build_line() -> void:
	var line := _group("AbandonedShieldLine")
	var fittings := _surface()
	for index: int in 4:
		var z: float = 6.65 - index * 2.64
		var x: float = -5.65 + _rng.randf_range(-0.47, 0.31)
		var shield: MeshInstance3D = _instance(line, "DentedShield", _shield(), _bank(Vector3(x + 0.6, 0.59 if index == 1 else 0.33, z)),
			_ruin_material())
		shield.rotation_degrees = Vector3(-26, 30, 12) if index == 1 else Vector3(
			_rng.randf_range(-78.0, -43.0), _rng.randf_range(13.0, 46.0), _rng.randf_range(-13.0, 25.0))
		if index % 2 == 0:
			_helmet(line, _bank(Vector3(x + 1.17, 0.19, z + 0.58)), 0.57 * index)
	# The casualty stretcher has empty, torn canvas and a snapped ashwood handle.
	_stretcher(fittings, _bank(Vector3(-4.23, 0.13, -3.4)))
	_standard(fittings, _bank(Vector3(-6.15, 0, 0.32)))
	# A second, toppled barricade uphill points towards the gate.
	for index: int in 3:
		var at := Vector3(-5.8 + index * 0.16, 3.46, -20.5 - index * 2.0)
		var shield: MeshInstance3D = _instance(line, "GateShield", _shield(), at, _ruin_material())
		shield.rotation_degrees = Vector3(-54 - index * 10, 29 + index * 8, -30 + index * 26)
	_instance(line, "TornStandardAndStretcher", _finish(fittings), Vector3.ZERO, _ruin_material())


func _shield() -> ArrayMesh:
	var surface := _surface()
	for index: int in 48:
		var a: float = TAU * index / 48.0
		var b: float = TAU * (index + 1) / 48.0
		# At two o'clock the fracture splits the rim and reaches well into the cloth.
		var split: bool = index == 5
		for ring: Vector4 in [Vector4(0, 0.15, 0.0, 0.07), Vector4(0.15, 0.36, 0.07, 0.09),
				Vector4(0.36, 0.61, 0.09, 0.055), Vector4(0.61, 0.66, 0.055, 0.024)]:
			if split and ring.x >= 0.36:
				continue
			var tint: Color = CLOTH
			if ring.x == 0.0:
				tint = BRASS.darkened(0.08)
			if ring.x >= 0.61:
				tint = BRASS
			tint = tint.darkened(0.19 * (0.5 + 0.5 * sin(a * 9.0)))
			_quad(surface, _shield_point(a, ring.x, ring.z), _shield_point(a, ring.y, ring.w),
				_shield_point(b, ring.y, ring.w), _shield_point(b, ring.x, ring.z), tint, Vector3.BACK)
		if not split:
			_quad(surface, _shield_point(a, 0.66, 0.024), _shield_point(a, 0.63, -0.073),
				_shield_point(b, 0.63, -0.073), _shield_point(b, 0.66, 0.024),
				BRASS.darkened(0.37), Vector3(cos(a), sin(a), 0))
	for index: int in 10:
		if index == 1:
			continue
		var angle: float = TAU * index / 10.0
		var point: Vector3 = _shield_point(angle, 0.624, 0.047)
		_block(surface, point, Vector3(0.068, 0.06, 0.044), BRASS.lightened(0.3), angle)
	return _finish(surface)


func _shield_point(angle: float, radius: float, relief: float) -> Vector3:
	var dent: float = exp(-pow((angle - 2.4) * 4.2, 2.0)) * smoothstep(0.26, 0.67, radius)
	var ridge: float = 0.012 * sin(13.0 * angle) * smoothstep(0.14, 0.65, radius)
	var boss: float = 0.13 * (1.0 - smoothstep(0.0, 0.15, radius))
	var face: Vector3 = Vector3(cos(angle), sin(angle), 0) * (radius - 0.21 * dent)
	return face + Vector3.BACK * (relief + ridge - 0.17 * dent + boss)


func _helmet(parent: Node3D, at: Vector3, tilt: float) -> void:
	var dome := SphereMesh.new()
	dome.radial_segments = 12
	dome.rings = 5
	dome.radius = 0.29
	dome.height = 0.39
	var helm := _instance(parent, "AbandonedHelmet", dome, at, _mat(IRON))
	helm.rotation = Vector3(-0.3, tilt, 0.28)
	var rim := CylinderMesh.new()
	rim.top_radius = 0.29
	rim.bottom_radius = 0.31
	rim.height = 0.067
	rim.radial_segments = 12
	_instance(helm, "HelmetRim", rim, Vector3.DOWN * 0.09, _mat(BRASS.darkened(0.49)))
	var visor := BoxMesh.new()
	visor.size = Vector3(0.36, 0.087, 0.135)
	_instance(helm, "VisorShadow", visor, Vector3(0, -0.037, 0.235), _mat(TIMBER))


func _stretcher(surface: SurfaceTool, at: Vector3) -> void:
	_beam(surface, at + Vector3(-0.63, 0.12, 1.5), at + Vector3(-0.63, 0, -1.44), 0.12, TIMBER)
	_beam(surface, at + Vector3(0.59, 0, -1.17), at + Vector3(0.59, 0.29, 0.67), 0.12, TIMBER)
	_beam(surface, at + Vector3(0.71, -0.02, 0.9), at + Vector3(1.18, -0.1, 1.53), 0.12, TIMBER)
	for z: float in [-0.9, 0.63]:
		_beam(surface, at + Vector3(-0.64, 0.13, z), at + Vector3(0.58, 0.16, z), 0.115, TIMBER)
	var canvas := Color("928069")
	_quad(surface, at + Vector3(-0.58, 0.16, -0.96), at + Vector3(0.57, 0.12, -0.96),
		at + Vector3(0.13, 0, -0.18), at + Vector3(-0.55, 0.18, -0.03), canvas, Vector3.UP)
	_quad(surface, at + Vector3(-0.57, 0.13, 0.67), at + Vector3(0.56, 0.27, 0.67),
		at + Vector3(0.55, 0.21, 0.30), at + Vector3(-0.37, 0.03, 0.45), canvas.darkened(0.18), Vector3.UP)


func _standard(surface: SurfaceTool, at: Vector3) -> void:
	var crown: Vector3 = at + Vector3(0.2, 4.07, -0.11)
	_beam(surface, at, crown, 0.115, TIMBER)
	_block(surface, crown + Vector3.UP * 0.1, Vector3(0.16, 0.24, 0.16), BRASS, 0.0, 0.29)
	_beam(surface, crown + Vector3(-0.66, -0.25, 0.42), crown + Vector3(0.72, -0.28, -0.42), 0.09, TIMBER)
	var hem: Array[float] = [0.12, 0.31, 0.58, 0.19, 0.32, 0.72, 0.37, 0.84, 0.51]
	for fold: int in range(hem.size() - 1):
		var a: float = float(fold) / float(hem.size() - 1)
		var b: float = float(fold + 1) / float(hem.size() - 1)
		var top_a := Vector3(lerpf(-0.58, 0.63, a), -0.27, lerpf(0.34, -0.34, a))
		var top_b := Vector3(lerpf(-0.58, 0.63, b), -0.27, lerpf(0.34, -0.34, b))
		var end_a := top_a + Vector3(0.27, -2.74 + hem[fold], -0.03 + sin(a * 14.0) * 0.16)
		var end_b := top_b + Vector3(0.27, -2.74 + hem[fold + 1], -0.03 + sin(b * 14.0) * 0.16)
		var color: Color = CLOTH.lightened(0.095 * absf(sin(a * 13.0)))
		_quad(surface, crown + top_a, crown + top_b, crown + end_b, crown + end_a, color, Vector3.BACK)
		var stripe: float = 0.38 + 0.22 * absf(a - 0.5)
		var next_stripe: float = 0.38 + 0.22 * absf(b - 0.5)
		var offset := Vector3(0.024, 0, 0.036)
		_quad(surface, crown + top_a.lerp(end_a, stripe) + offset,
			crown + top_b.lerp(end_b, next_stripe) + offset,
			crown + top_b.lerp(end_b, next_stripe + 0.048) + offset,
			crown + top_a.lerp(end_a, stripe + 0.048) + offset, BRASS, Vector3.BACK)


func _build_fall() -> void:
	var air := _group("AshAndEmbers")
	var motes := MultiMesh.new()
	motes.transform_format = MultiMesh.TRANSFORM_3D
	motes.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.17, 0.17)
	motes.mesh = quad
	motes.instance_count = 430
	for index: int in motes.instance_count:
		var at := Vector3(_rng.randf_range(-22, 22), 7.2, _rng.randf_range(-37, 19))
		motes.set_instance_transform(index, Transform3D(Basis.IDENTITY, at))
		motes.set_instance_custom_data(index, Color(_rng.randf(), _rng.randf(), _rng.randf(),
			1.0 if absf(at.x) > 5.0 and index % 5 == 0 else 0.0))
	var fall := MultiMeshInstance3D.new()
	fall.multimesh = motes
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fall.custom_aabb = AABB(Vector3(-25, -2, -39), Vector3(51, 16, 63))
	var material := ShaderMaterial.new()
	material.shader = AIR
	fall.material_override = material
	air.add_child(fall)
	var low_fires := _surface()
	var hotspots: Array[Vector3] = [_bank(Vector3(-8.48, -0.20, 0.4)),
		_bank(Vector3(8.12, -0.45, -7.5)), Vector3(-8.2, 2.42, -19.7), Vector3(8.8, 2.8, -27.1)]
	for spot: Vector3 in hotspots:
		for index: int in 14:
			var cinder: Vector3 = spot + Vector3(_rng.randf_range(-0.51, 0.51),
				_rng.randf_range(-0.05, 0.15), _rng.randf_range(-0.74, 0.74))
			var tint := Color("f45d22").darkened(_rng.randf_range(0.0, 0.66))
			_block(low_fires, cinder, Vector3(0.12, 0.054, 0.21), tint, _rng.randf_range(-PI, PI), 0.21)
		var light := OmniLight3D.new()
		light.position = spot + Vector3.UP * 0.68
		light.light_color = Color("f58043")
		light.light_energy = 2.6
		light.omni_range = 4.6
		air.add_child(light)
	var coal := StandardMaterial3D.new()
	coal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	coal.vertex_color_use_as_albedo = true
	var coals: MeshInstance3D = _instance(air, "GlowingCinders", _finish(low_fires), Vector3.ZERO, coal)
	coals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hot_air(air, hotspots, true)
	_hot_air(air, hotspots, false)


func _hot_air(parent: Node3D, sources: Array[Vector3], flame: bool) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(4.9, 2.7)
	var material := ShaderMaterial.new()
	material.shader = AIR
	material.set_shader_parameter("haze", not flame)
	material.set_shader_parameter("flame", flame)
	var clouds := MultiMesh.new()
	clouds.mesh = quad
	clouds.transform_format = MultiMesh.TRANSFORM_3D
	clouds.use_custom_data = true
	clouds.instance_count = sources.size() * (7 if flame else 5)
	for index: int in clouds.instance_count:
		var at: Vector3 = sources[index % sources.size()]
		clouds.set_instance_transform(index, Transform3D(Basis.IDENTITY, at))
		clouds.set_instance_custom_data(index, Color(_rng.randf(), _rng.randf(), _rng.randf(), 0.0))
	var bank := MultiMeshInstance3D.new()
	bank.name = "BurningWood" if flame else "HotAshHaze"
	bank.multimesh = clouds
	bank.material_override = material
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bank.custom_aabb = AABB(Vector3(-15, -2, -32), Vector3(30, 12, 45))
	parent.add_child(bank)


func _group(label: String) -> Node3D:
	var group := Node3D.new()
	group.name = label
	add_child(group)
	return group


func _instance(parent: Node3D, label: String, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = mesh
	piece.material_override = material
	piece.position = at
	parent.add_child(piece, true)
	return piece


func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.87
	return material


func _ruin_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = STONE
	return material


func _surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


func _finish(surface: SurfaceTool) -> ArrayMesh:
	surface.generate_normals()
	return surface.commit()


func _beam(surface: SurfaceTool, start: Vector3, end: Vector3, width: float, color: Color) -> void:
	var along: Vector3 = end - start
	var basis: Basis = Basis.looking_at(along.normalized(), Vector3.RIGHT)
	_block(surface, (start + end) * 0.5, Vector3(width, width, along.length()), color, 0.0, 0.1, basis)


func _block(surface: SurfaceTool, at: Vector3, size: Vector3, color: Color, yaw: float = 0.0,
		irregularity: float = 0.07, basis: Basis = Basis.IDENTITY) -> void:
	var corners := PackedVector3Array()
	var rotation: Basis = basis.rotated(Vector3.UP, yaw)
	for index: int in 8:
		var sign_x: float = -1.0 if index % 4 == 0 or index % 4 == 3 else 1.0
		var sign_y: float = -1.0 if index < 4 else 1.0
		var sign_z: float = -1.0 if index % 4 < 2 else 1.0
		var offset := Vector3(sign_x, sign_y, sign_z) * 0.5
		offset += Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1),
			_rng.randf_range(-1, 1)) * irregularity
		corners.append(at + rotation * (offset * size))
	for face: Vector4i in [Vector4i(0, 1, 2, 3), Vector4i(4, 7, 6, 5), Vector4i(0, 4, 5, 1),
			Vector4i(1, 5, 6, 2), Vector4i(2, 6, 7, 3), Vector4i(3, 7, 4, 0)]:
		var normal: Vector3 = (corners[face.x] + corners[face.y] + corners[face.z] + corners[face.w]) * 0.25 - at
		_quad(surface, corners[face.x], corners[face.y], corners[face.z], corners[face.w], color, normal)


func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		color: Color, outward: Vector3) -> void:
	_triangle(surface, a, b, c, color, outward)
	_triangle(surface, a, c, d, color, outward)


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		color: Color, outward: Vector3) -> void:
	if (b - a).cross(c - a).length_squared() < 0.0000001:
		return
	surface.set_smooth_group(-1)
	var vertices: Array[Vector3] = [a, b, c]
	if (b - a).cross(c - a).dot(outward) > 0.0:
		vertices = [a, c, b]
	for point: Vector3 in vertices:
		surface.set_color(color)
		surface.add_vertex(point)
