extends Node3D
## Visual overlay for the Combat Lab. The arena still owns all collision.
## With the default origin, the lower walls align to the north and west edges.
## Capture scenes can move the ruin behind the action; the paving stays put.

@export var ruin_corner := Vector2(-11.8, -11.8)

const ROUNDED_BLOCK := preload("res://game/env/block_corner/rounded_block_mesh.gd")

const PAVING: Array[Color] = [
	Color("#3a353c"), Color("#423b41"), Color("#474048"), Color("#50464a"),
]
var _ruin_meshes: Dictionary[Vector3, ArrayMesh] = {}

const BASALT := Color("#39333c")
const STONE := Color("#534951")
const EDGE := Color("#786765")
const METAL := Color("#362b38")
const CLOTH := Color("#673746")
const EMBER := Color("#e47737")

func _ready() -> void:
	_build_paving()
	var ruin: Node3D = Node3D.new()
	ruin.position = Vector3(ruin_corner.x, 0.0, ruin_corner.y)
	add_child(ruin)
	_build_ruin(ruin)

func _material(color: Color, emission_color: Color = Color.BLACK) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.93
	if emission_color != Color.BLACK:
		material.emission_enabled = true
		material.emission = emission_color
		material.emission_energy_multiplier = 1.2
	return material

func _build_paving() -> void:
	var bed := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(24.0, 0.004, 24.0)
	bed.mesh = slab
	bed.position.y = 0.003
	bed.material_override = _material(Color("#27232b"))
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bed)
	var groups: Array[PackedVector3Array] = []
	for color: Color in PAVING:
		groups.append(PackedVector3Array())
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 8429
	for z: int in range(-12, 12):
		for x: int in range(-12, 12):
			var shade: int = random.randi_range(0, groups.size() - 1)
			groups[shade].append(Vector3(x + 0.5, 0.008, z + 0.5))
	var tile: BoxMesh = BoxMesh.new()
	tile.size = Vector3(0.977, 0.008, 0.977)
	for index: int in groups.size():
		var tiles: MultiMesh = MultiMesh.new()
		tiles.transform_format = MultiMesh.TRANSFORM_3D
		tiles.mesh = tile
		tiles.instance_count = groups[index].size()
		for instance: int in tiles.instance_count:
			tiles.set_instance_transform(instance, Transform3D(Basis.IDENTITY, groups[index][instance]))
		var batch: MultiMeshInstance3D = MultiMeshInstance3D.new()
		batch.multimesh = tiles
		batch.material_override = _material(PAVING[index])
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)

func _build_ruin(ruin: Node3D) -> void:
	var basalt: StandardMaterial3D = _material(BASALT)
	var stone: StandardMaterial3D = _material(STONE)
	var edge: StandardMaterial3D = _material(EDGE)
	var metal: StandardMaterial3D = _material(METAL)
	var cloth: StandardMaterial3D = _material(CLOTH)
	var ember: StandardMaterial3D = _material(EMBER, EMBER)
	for row: int in 5:
		var reach: int = 9 - row
		for column: int in reach:
			if row >= 2 and column >= 3 and column <= 5:
				continue
			var x: float = column * 0.94
			var y: float = row * 0.44 + 0.22
			_block(ruin, Vector3(x, y, -0.39), Vector3(0.92, 0.43, 0.78), stone if (row + column) % 3 == 0 else basalt)
			if column < 6 - row and column > 0:
				_block(ruin, Vector3(-0.39, y, x), Vector3(0.78, 0.43, 0.92), basalt if column % 2 == 0 else stone)
	for x: float in [1.34, 6.27]:
		_block(ruin, Vector3(x, 0.19, -0.32), Vector3(0.96, 0.38, 0.99), edge)
		for tier: int in 4:
			_block(ruin, Vector3(x, 0.7 + tier * 0.61, -0.32), Vector3(0.68, 0.6, 0.78), stone if tier % 2 == 0 else basalt)
		_block(ruin, Vector3(x, 2.67, -0.32), Vector3(0.91, 0.21, 0.96), edge)
		_block(ruin, Vector3(x, 2.87, -0.32), Vector3(0.66, 0.19, 0.64), metal)
		_block(ruin, Vector3(x, 3.04, -0.32), Vector3(0.43, 0.15, 0.42), ember, false)
		_block(ruin, Vector3(x + 0.07, 3.22, -0.37), Vector3(0.20, 0.22, 0.22), ember, false)
	var banner_x: float = 1.34
	_block(ruin, Vector3(banner_x, 2.4, 0.17), Vector3(1.01, 0.07, 0.09), edge)
	_block(ruin, Vector3(banner_x, 1.95, 0.17), Vector3(0.74, 0.83, 0.06), cloth)
	_block(ruin, Vector3(banner_x - 0.16, 1.45, 0.17), Vector3(0.41, 0.18, 0.06), cloth)
	_block(ruin, Vector3(banner_x, 2.03, 0.21), Vector3(0.09, 0.45, 0.025), edge)
	_block(ruin, Vector3(banner_x, 2.07, 0.21), Vector3(0.36, 0.08, 0.025), edge)
	_block(ruin, Vector3(-0.08, 0.13, 1.91), Vector3(0.45, 0.26, 0.47), stone)
	_block(ruin, Vector3(0.22, 0.07, 2.24), Vector3(0.30, 0.14, 0.23), edge)
	_block(ruin, Vector3(7.52, 0.11, 0.28), Vector3(0.52, 0.22, 0.35), basalt)

func _block(parent: Node3D, at: Vector3, dimensions: Vector3, material: Material, cast_shadow: bool = true) -> void:
	var geometry: MeshInstance3D = MeshInstance3D.new()
	if not _ruin_meshes.has(dimensions):
		_ruin_meshes[dimensions] = ROUNDED_BLOCK.build(dimensions, 0.035)
	geometry.mesh = _ruin_meshes[dimensions]
	geometry.material_override = material
	geometry.position = at
	geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(geometry)
