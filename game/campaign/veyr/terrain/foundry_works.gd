extends RefCounted
## Casting station and retaining works around the two foundry fights.
const Sections := preload("res://game/campaign/veyr/terrain/section_paths.gd")
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const MASONRY := preload("res://game/campaign/veyr/terrain/stonework.gdshader")
const GROUND_SHEET := preload("res://game/campaign/surfaces/ground_sheet.png")
const WEATHERED := preload("res://game/campaign/veyr/terrain/weathered_works.gdshader")
const FLOOR := preload("res://game/campaign/veyr/terrain/foundry_floor.gdshader")
const BASALT := Color("423a43")
const SLATE := Color("615761")
const CUT_STONE := Color("776c6e")
const SOOT := Color("332d36")
const IRON := Color("50464a")
const OXIDE := Color("845547")
const BRONZE := Color("a88061")
const RIM := Color("bb9a71")
const TIMBER := Color("60463c")
const BELL_PROFILE: Array[Vector2] = [
	Vector2(1.65, 0.00), Vector2(1.82, 0.00), Vector2(1.87, 0.12), Vector2(1.78, 0.22),
	Vector2(1.55, 0.36), Vector2(1.31, 0.61), Vector2(1.13, 0.99), Vector2(1.04, 1.46),
	Vector2(0.98, 1.82), Vector2(0.87, 2.13), Vector2(0.65, 2.37), Vector2(0.42, 2.52),
	Vector2(0.39, 2.67), Vector2(0.24, 2.70), Vector2(0.23, 2.50), Vector2(0.55, 2.22),
	Vector2(0.78, 2.01), Vector2(0.86, 1.78), Vector2(0.92, 1.44), Vector2(1.01, 0.97),
	Vector2(1.19, 0.56), Vector2(1.45, 0.28), Vector2(1.65, 0.00)
]


static func dress(geometry: Node3D) -> void:
	var scenery := Node3D.new()
	scenery.name = "BellfoundryWorks"
	geometry.add_child(scenery)
	_deck(scenery)
	var stone: StandardMaterial3D = _pigment(Color("c5bab6"), 0.94)
	var iron: StandardMaterial3D = _pigment(Color("c1b3ae"), 0.79, 0.11)
	var bronze: StandardMaterial3D = _pigment(Color("d8c4ac"), 0.51, 0.25)
	_chasm(scenery, stone)
	_workshop(scenery, stone, iron, bronze)
	_channels(scenery, stone, iron)


static func cover(geometry: Node3D, label: String, at: Vector3, size: Vector3 = Vector3.ONE) -> Node3D:
	var body: StaticBody3D = geometry.get_node(label)
	(body.get_child(0) as MeshInstance3D).hide()
	var casing := Node3D.new()
	casing.name = label + "CastingMould"
	casing.position = at
	casing.scale = size
	geometry.add_child(casing)
	var batch := Batch.new()
	var soot := Color("463a36")
	var iron := Color("755540")
	var worn := Color("ad845a")
	# Refractory foot, cast coat and a small plugged upper opening.
	_mould_band(batch, Vector2(0.07, 0.37), Vector2(0.76, 0.80), soot)
	_mould_band(batch, Vector2(0.37, 0.49), Vector2(0.80, 0.78), worn)
	_mould_band(batch, Vector2(0.49, 1.54), Vector2(0.75, 0.61), iron)
	_mould_band(batch, Vector2(1.54, 1.98), Vector2(0.61, 0.36), iron.lightened(0.13))
	_mould_band(batch, Vector2(1.98, 2.08), Vector2(0.38, 0.32), worn)
	_mould_band(batch, Vector2(2.08, 2.20), Vector2(0.22, 0.19), soot)
	for index: int in 6:
		var angle: float = TAU * index / 6.0 + 0.28
		var radial := Vector3(cos(angle), 0, sin(angle))
		batch.limb(&"winch", radial * 0.76 + Vector3.UP * 0.43,
			radial * 0.61 + Vector3.UP * 1.56, 0.075, 0.048, iron.darkened(0.32), 6)
		for y: float in [0.50, 1.46]:
			var rivet: Vector3 = radial * (0.82 - y * 0.13) + Vector3.UP * y
			batch.box(&"winch", rivet, Vector3(0.13, 0.10, 0.13), worn, -angle)
	var material := ShaderMaterial.new()
	material.shader = WEATHERED
	material.set_shader_parameter("oxide", 0.55)
	batch.commit(casing, {&"winch": material})
	return casing


static func _mould_band(batch: Batch, height: Vector2, radii: Vector2, tint: Color) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var cap := Vector3.UP * height.y
	for index: int in 16:
		var angle: float = TAU * index / 16.0
		var next: float = TAU * (index + 1) / 16.0
		var a := Vector3(cos(angle), 0, sin(angle))
		var b := Vector3(cos(next), 0, sin(next))
		var low_a: Vector3 = a * radii.x + Vector3.UP * height.x
		var low_b: Vector3 = b * radii.x + Vector3.UP * height.x
		var high_a: Vector3 = a * radii.y + cap
		var high_b: Vector3 = b * radii.y + cap
		var radial: Vector3 = (a + b).normalized()
		var normal: Vector3 = (radial + Vector3.UP * (radii.x - radii.y) / (height.y - height.x)).normalized()
		vertices.append_array(PackedVector3Array([high_a, low_a, low_b, high_a, low_b, high_b, cap, high_a, high_b]))
		normals.append_array(PackedVector3Array([normal, normal, normal, normal, normal, normal,
			Vector3.UP, Vector3.UP, Vector3.UP]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	batch.add(&"winch", arrays, Transform3D.IDENTITY, tint)


static func _deck(parent: Node3D) -> void:
	var plane := SurfaceTool.new()
	plane.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(1, Sections.FORGE.size()):
		var a: Vector4 = Sections.FORGE[i - 1]
		var b: Vector4 = Sections.FORGE[i]
		var al := Vector3(a.x - a.w * 0.5, a.y, a.z)
		var ar := Vector3(a.x + a.w * 0.5, a.y, a.z)
		var bl := Vector3(b.x - b.w * 0.5, b.y, b.z)
		var br := Vector3(b.x + b.w * 0.5, b.y, b.z)
		for v: Vector3 in [al, bl, br, al, br, ar]:
			var station: Vector4 = a if v.z == a.z else b
			plane.set_uv(Vector2(v.x - station.x, station.w * 0.5))
			plane.add_vertex(v + Vector3.UP * 0.007)
	plane.generate_normals()
	var material := ShaderMaterial.new()
	material.shader = FLOOR
	material.set_shader_parameter("ground_sheet", GROUND_SHEET)
	material.set_shader_parameter("hammer_center_x", Sections.sample(Sections.FORGE, -16).x)
	var surface := MeshInstance3D.new()
	surface.name = "FoundryDeckFinish"
	surface.mesh = plane.commit()
	surface.material_override = material
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(surface)


static func _chasm(parent: Node3D, stone: StandardMaterial3D) -> void:
	var ledges := Node3D.new()
	ledges.name = "ChasmRetainingWorks"
	parent.add_child(ledges)
	var batch := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5226
	for side: float in [-1.0, 1.0]:
		# Recess the lower courses so the drop reads beyond both parapets.
		batch.box(&"base", Vector3(side * 7.85, 6.6, -7), Vector3(0.96, 0.54, 37.8), CUT_STONE)
		batch.box(&"base", Vector3(side * 7.70, 5.4, -7), Vector3(1.05, 1.86, 37.8), BASALT)
		for pier_z: float in [9.4, 3.1, -3.2, -9.5, -15.8, -22.1]:
			batch.box(&"base", Vector3(side * 8.0, 3.9, pier_z), Vector3(1.55, 5.95, 1.2), SLATE)
			batch.box(&"base", Vector3(side * 8.1, 1.03, pier_z), Vector3(2.0, 0.55, 1.66), BASALT)

		# Broken strata expose a deep central cleft between the deck and a second shelf.
		for index: int in range(9):
			var z: float = 13.0 - index * 5.5
			var ledge: float = rng.randf_range(10.8, 14.1)
			var elevation: float = rng.randf_range(1.0, 3.3)
			var rock: Color = SLATE.lerp(BASALT, rng.randf_range(0.11, 0.69))
			batch.clump(&"base", Vector3(side * ledge, elevation - 2.0, z), Vector3(3.24, 2.14, 3.7), rock, rng)
			batch.clump(&"base", Vector3(side * (ledge + 3.1), elevation - 5.0, z + 0.7), Vector3(6.26, 2.27, 4.8), BASALT, rng)
			batch.clump(&"base", Vector3(side * (ledge + 8.1), elevation - 6.8, z - 0.4), Vector3(7.3, 2.65, 5.7), SOOT, rng)
	for ledge_y: float in [4.7, 2.85, 0.3]:
		batch.box(&"base", Vector3(0, ledge_y, 12.0 + (5.0 - ledge_y) * 0.46),
			Vector3(18.4, 1.06, 1.9), BASALT.lerp(SLATE, ledge_y * 0.12))
	batch.commit(ledges, {&"base": stone})


static func _workshop(parent: Node3D, stone: StandardMaterial3D, iron: StandardMaterial3D,
		bronze: StandardMaterial3D) -> void:
	var shop := Node3D.new()
	shop.name = "AbandonedCastingStation"
	parent.add_child(shop)
	var batch := Batch.new()
	# Platform, refractory bed and discarded casting equipment face the approach.
	batch.box(&"base", Vector3(-10.5, 5.46, 2.9), Vector3(5.0, 3.55, 8.9), BASALT)
	batch.box(&"base", Vector3(-10.5, 7.23, 2.9), Vector3(5.08, 0.46, 9.0), CUT_STONE)
	batch.box(&"stone", Vector3(-10.67, 7.62, 3.38), Vector3(3.95, 0.39, 3.88), SOOT)
	for z: float in [2.20, 4.50]:
		batch.box(&"stone", Vector3(-10.67, 7.88, z), Vector3(3.64, 0.25, 0.38), TIMBER)
	for index: int in 10:
		var angle: float = TAU * index / 12.0
		var rim_point := Vector3(-10.67 + 1.92 * cos(angle), 7.93, 3.38 + 1.92 * sin(angle))
		batch.box(&"stone", rim_point, Vector3(0.27, 0.25, 0.74), OXIDE.darkened(0.1 * (index % 3)), -angle)

	# The ladle was left on its side. The runnel and the cooling bronze stop short.
	var pot := Vector3(-11.42, 7.80, 0.28)
	var mouth: Vector3 = pot + Vector3(0.44, 0.17, 0.20)
	batch.limb(&"winch", pot, mouth, 0.36, 0.56, IRON, 14)
	batch.limb(&"winch", mouth - Vector3(0.04, 0.015, 0.02), mouth, 0.58, 0.58, OXIDE, 14)
	batch.limb(&"winch", mouth - Vector3(0.17, 0.06, 0.08), mouth, 0.39, 0.44, SOOT, 14)
	batch.limb(&"winch", pot, pot + Vector3(-1.06, -0.25, -0.64), 0.081, 0.061, IRON)
	batch.box(&"floor", Vector3(-10.64, 7.467, 0.58), Vector3(0.93, 0.021, 0.26), BRONZE.darkened(0.24), -0.43)
	for index: int in 5:
		var knot := Vector3(-11.55 + index * 0.42, 7.51, 6.49 + 0.20 * (index % 2))
		batch.box(&"winch", knot, Vector3(0.36, 0.13, 0.26), IRON, index * 0.88)
	batch.limb(&"winch", Vector3(-12.23, 7.55, 5.83), Vector3(-11.1, 7.55, 7.19), 0.055, 0.083, IRON)
	batch.limb(&"winch", Vector3(-11.33, 7.55, 5.69), Vector3(-10.72, 7.54, 6.91), 0.069, 0.059, IRON)
	var wall := ShaderMaterial.new()
	wall.shader = MASONRY
	wall.set_shader_parameter("ground_sheet", GROUND_SHEET)
	wall.set_shader_parameter("stone_color", Color("66585b"))
	wall.set_shader_parameter("deposit_color", SOOT)
	batch.commit(shop, {&"base": wall, &"stone": stone, &"floor": bronze, &"winch": iron})
	_bell(shop, Vector3(-10.67, 8.01, 3.38), bronze)


static func _bell(parent: Node3D, at: Vector3, material: StandardMaterial3D) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SECTORS := 40
	# Raw seam and alternating patina remain on the cast lip. Smooth the silhouette around the mould.
	for index: int in BELL_PROFILE.size() - 1:
		var low: Vector2 = BELL_PROFILE[index]
		var high: Vector2 = BELL_PROFILE[index + 1]
		var bevel: Vector2 = Vector2(high.y - low.y, low.x - high.x).normalized()
		for spoke: int in SECTORS:
			var angle: float = TAU * spoke / SECTORS
			var next: float = TAU * (spoke + 1) / SECTORS
			var radial := Vector3(cos(angle), 0, sin(angle))
			var following := Vector3(cos(next), 0, sin(next))
			var tint: Color = OXIDE.lerp(BRONZE, 0.62 + 0.21 * sin(angle * 3.0) + 0.13 * cos(angle * 7.0))
			if index in [1, 2, 12]:
				tint = RIM.lerp(tint, 0.37)
			elif index >= 14:
				tint = OXIDE.darkened(0.19)
			for vertex: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1),
					Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]:
				var direction: Vector3 = radial if vertex.x == 0 else following
				var profile: Vector2 = low if vertex.y == 0 else high
				surface.set_color(tint)
				surface.set_normal(direction * bevel.x + Vector3.UP * bevel.y)
				surface.add_vertex(direction * profile.x + Vector3.UP * profile.y)
	var mold := MeshInstance3D.new()
	mold.name = "BronzeBellMould"
	mold.position = at
	mold.mesh = surface.commit()
	mold.material_override = material
	parent.add_child(mold)


static func _channels(parent: Node3D, stone: StandardMaterial3D, iron: StandardMaterial3D) -> void:
	var channels := Node3D.new()
	channels.name = "ColdCastingChannels"
	parent.add_child(channels)
	var batch := Batch.new()
	# Cast fixtures stop at the outer apron. Nothing occupies the hammer rectangle.
	for span: Vector4 in [Vector4(-7.18, 6.14, -7.18, -7.30), Vector4(-7.18, -7.30, -5.02, -8.53),
			Vector4(-7.72, 4.72, -7.18, 4.72), Vector4(7.18, -8.35, 7.18, -21.5),
			Vector4(7.18, -21.5, 6.12, -23.25)]:
		var start := Vector3(span.x, 8.0, span.y)
		var finish := Vector3(span.z, 8.0, span.w)
		var along: Vector3 = finish - start
		var across: Vector3 = along.normalized().cross(Vector3.UP)
		var centre: Vector3 = (start + finish) * 0.5
		var yaw: float = atan2(along.x, along.z)
		batch.box(&"floor", centre + Vector3.UP * 0.008, Vector3(0.48, 0.015, along.length()), SOOT, yaw)
		for edge: float in [-0.28, 0.28]:
			batch.box(&"base", centre + across * edge + Vector3.UP * 0.014,
				Vector3(0.12, 0.025, along.length() + 0.21), CUT_STONE, yaw)
		for index: int in floori(along.length() / 1.17):
			var strap: Vector3 = start + along.normalized() * (0.43 + index * 1.17)
			batch.box(&"winch", strap + Vector3.UP * 0.021, Vector3(0.59, 0.024, 0.13), IRON, yaw)
	for x: float in [-6.20, 6.22]:
		for i: int in 4:
			var tie := Vector3(x, 8.019, 7.5 - i * 1.30)
			batch.box(&"base", tie, Vector3(0.38, 0.026, 0.23), SLATE, 0.07 * i)
	batch.commit(channels, {&"base": stone, &"floor": stone, &"winch": iron})


static func _pigment(tint: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_color = tint
	material.roughness = roughness
	material.metallic = metallic
	return material
