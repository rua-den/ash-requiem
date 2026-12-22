extends RefCounted
## Seal I: a thick bronze disc with a saw-toothed rim, one side chipped away, and a raised inner boss.

const TEETH := 16
const RADIUS := 0.27
const HALF_HEIGHT := 0.04
## Teeth [first, last] broken down to a ragged stump.
const CHIP := Vector2i(2, 4)

static func build() -> MeshInstance3D:
	var rim := PackedVector2Array()
	for index in TEETH * 2:
		var tooth := index / 2
		var radius := RADIUS if index % 2 == 0 else RADIUS * 0.8
		if tooth >= CHIP.x and tooth <= CHIP.y:
			radius = RADIUS * [0.6, 0.46, 0.66, 0.5, 0.7, 0.55][index - CHIP.x * 2]
		var angle := TAU * index / (TEETH * 2)
		rim.append(Vector2(cos(angle), sin(angle)) * radius)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in rim.size():
		var a := rim[index]
		var b := rim[(index + 1) % rim.size()]
		var top_a := Vector3(a.x, HALF_HEIGHT, a.y)
		var top_b := Vector3(b.x, HALF_HEIGHT, b.y)
		var low_a := Vector3(a.x, -HALF_HEIGHT, a.y)
		var low_b := Vector3(b.x, -HALF_HEIGHT, b.y)
		# Godot front faces wind clockwise seen from outside.
		for corner: Vector3 in [Vector3(0, HALF_HEIGHT, 0), top_a, top_b, Vector3(0, -HALF_HEIGHT, 0), low_b, low_a,
				top_a, low_a, low_b, top_a, low_b, top_b]:
			surface.add_vertex(corner)
	surface.generate_normals()
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color("b4763c")
	bronze.metallic = 0.55
	bronze.roughness = 0.38
	bronze.emission_enabled = true
	bronze.emission = Color("6b3514")
	bronze.emission_energy_multiplier = 0.55
	var seal := MeshInstance3D.new()
	seal.name = "SealI"
	seal.mesh = surface.commit()
	seal.material_override = bronze
	var dark := bronze.duplicate() as StandardMaterial3D
	dark.albedo_color = Color("5d3a1e")
	dark.emission_energy_multiplier = 0.2
	var bright := bronze.duplicate() as StandardMaterial3D
	bright.albedo_color = Color("e0a35c")
	for ring: Array in [[0.15, 0.176, dark], [0.0, 0.05, bright]]:
		var mark := MeshInstance3D.new()
		var shape := CylinderMesh.new()
		shape.top_radius = ring[1]
		shape.bottom_radius = shape.top_radius
		shape.height = 0.012
		shape.radial_segments = 8
		mark.mesh = shape
		mark.material_override = ring[2]
		mark.position.y = HALF_HEIGHT + (0.012 if ring[0] == 0.0 else 0.002)
		seal.add_child(mark)
		if ring[0] > 0.0:
			var inner := MeshInstance3D.new()
			var core := shape.duplicate() as CylinderMesh
			core.top_radius = ring[0]
			core.bottom_radius = ring[0]
			inner.mesh = core
			inner.material_override = bronze
			inner.position.y = HALF_HEIGHT + 0.006
			seal.add_child(inner)
	return seal
