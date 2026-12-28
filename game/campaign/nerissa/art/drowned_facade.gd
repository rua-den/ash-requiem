extends RefCounted
## A drowned building and mineral shelves, entirely outside the playable path.
const Batch := preload("res://game/campaign/garden/art/garden_batch.gd")
const DEEP := Color("52606b")
const WASH := Color("758487")
const STONE := Color("929e9e")
const PLASTER := Color("b7b7a6")
const CUT := Color("c5b6a0")
const FRONT := -9.62
const WATERLINE := -0.5
const BANDS: Array[Vector4] = [
	Vector4(7.85, 8.48, -0.08, -0.30), Vector4(8.43, 9.10, -0.30, -0.46),
	Vector4(9.06, 9.64, -0.45, -0.74),
]


static func dress(parent: Node3D, masonry: ShaderMaterial, shale: ShaderMaterial) -> void:
	var facade := Node3D.new()
	facade.name = "HalfSunkenFacade"
	facade.position.z = 2.3
	parent.add_child(facade)
	var batch := Batch.new()
	# Two drowned windows share one cracked lintel. Water fills the opening under each arch.
	_window(batch, -17.56, 1.46, 1.02, 9)
	_window(batch, -21.05, 1.38, 1.08, 6)
	batch.box(&"stone", Vector3(-10.24, -0.79, -19.33), Vector3(1.64, 0.76, 7.52), DEEP)
	batch.box(&"stone", Vector3(-10.19, WATERLINE + 0.12, -19.33), Vector3(1.38, 0.21, 7.23), WASH)
	batch.box(&"stone", Vector3(-10.24, 2.87, -18.3), Vector3(1.03, 0.39, 4.53), STONE)
	batch.box(&"stone", Vector3(-10.23, 3.13, -18.64), Vector3(1.24, 0.16, 4.21), PLASTER)
	for depth: int in 6:
		var z: float = -16.2 + float(depth) * 0.62
		batch.box(&"stone", Vector3(-10.19, -0.20, z), Vector3(1.69, 0.23, 0.48), DEEP.lerp(WASH, float(depth % 3) * 0.36))
	# An exposed jamb still carries the same rising cuts as the smaller keepsake on the path.
	for cut: int in 4:
		var height: float = 0.31 + cut * 0.23
		batch.box(&"stone", Vector3(FRONT + 0.026, height, -16.17), Vector3(0.06, 0.048, 0.22 + 0.075 * cut), CUT)
	batch.commit(facade, {&"stone": masonry})

	var shore := Node3D.new()
	shore.name = "RecededTideShelves"
	parent.add_child(shore)
	# Each run gets a small independent break. The benches are below the real border and floor.
	for side: float in [-1.0, 1.0]:
		for index: int in range(14):
			var z: float = 2.0 - 3.9 * index
			for layer: int in BANDS.size():
				var steps: Vector4 = BANDS[layer]
				var shift: float = 0.17 * sin(z * 0.89 + side) + 0.04 * (index % 2)
				var middle: float = (steps.x + steps.y) * 0.5 + shift
				var depth: float = steps.z - steps.w
				batch.box(&"base", Vector3(side * middle, steps.z - depth * 0.5, z),
					Vector3(steps.y - steps.x, depth, 3.75 - 0.14 * layer), WASH, 0.025 * sin(z))
	batch.commit(shore, {&"base": shale})


static func _window(batch: Batch, z: float, radius: float, spring: float, stones: int) -> void:
	for side: float in [-1.0, 1.0]:
		var jamb: float = z + side * radius
		batch.box(&"stone", Vector3(FRONT - 0.44, (spring + WATERLINE) * 0.5, jamb),
			Vector3(0.88, spring - WATERLINE, 0.55), STONE)
		batch.box(&"stone", Vector3(FRONT - 0.44, spring - 0.055, jamb),
			Vector3(1.03, 0.21, 0.63), PLASTER)
		batch.box(&"stone", Vector3(FRONT - 0.40, WATERLINE + 0.17, jamb),
			Vector3(1.10, 0.31, 0.69), WASH)
	# Outer and inner corners of each voussoir. Slight radial gaps catch the remaining light.
	const SEGMENTS := 9
	for index: int in stones:
		var angle: float = PI * index / SEGMENTS + 0.009
		var end: float = PI * (index + 1) / SEGMENTS - 0.009
		var corners := PackedVector3Array()
		for radius_offset: float in [0.28, -0.24]:
			var r: float = radius + radius_offset
			var south := Vector3(FRONT - 1.03, spring + r * sin(angle), z + r * cos(angle))
			var north := Vector3(FRONT - 1.03, spring + r * sin(end), z + r * cos(end))
			corners.append_array(PackedVector3Array([south, south + Vector3.RIGHT * 1.10,
				north + Vector3.RIGHT * 1.10, north]))
		batch.prism(&"stone", corners, PLASTER if index == 4 else STONE.lerp(PLASTER, (index % 3) * 0.23))
