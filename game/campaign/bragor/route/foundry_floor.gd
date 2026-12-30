extends Node3D
## Two offset press banks squeeze the approaches. Visible walls and physical rails share dimensions.
const Bars := preload("res://game/campaign/garden/route/garden_bars.gd")
const Look := preload("res://game/campaign/bragor/art/foundry_look.gd")
const CHECKPOINTS := [Vector3(0,0,0), Vector3(-2,0,-16), Vector3(0,0,-31)]
const STRIKE_ANVILS := [Vector3(0,0,-10),Vector3(0,0,-24),Vector3(3.6,0,-44.5)]
const ANVIL := Vector3(0,0,-32)
const ANVIL_PROP := Vector3(-1.6,0,-32.4)
const BANK_CENTERS := [Vector3(5.3,0.65,-13.8),Vector3(-5.3,0.65,-28.5)]
const BANK_SIZE := Vector3(5.4,1.3,3.4)
# Above the .82m campaign ground chest probe; below the hammer's 1.75m
# vertical hit band with Kane's .901m standing origin on top.
const CRADLE_CENTER := Vector3(0,0.42,-19.7)
const CRADLE_SIZE := Vector3(1.8,0.84,4.2)
const TRIGGERS := [-5.0, -19.0, -39.0]
const SPAWNS := [[Vector3(-2,0,-9), Vector3(2,0,-11)], [Vector3(-2,0,-24), Vector3(2,0,-26)]]
const BOSS_HOME := Vector3(0,0,-46)
var doors: Array[StaticBody3D] = []

func build() -> void:
	_block("ColdIron", Vector3(0,-0.35,-24.5), Vector3(16,0.7,59), Color("#4d4440"))
	for side: float in [-1.0, 1.0]:
		_block("Rail", Vector3(8.15*side,0.7,-24.5), Vector3(0.3,1.4,59.3), Color("#362f32"))
	_block("EntryRail", Vector3(0,0.7,5.2), Vector3(16.5,1.4,0.4), Color("#362f32"))
	_block("RearRail", Vector3(0,0.7,-54.1), Vector3(16.5,1.4,0.4), Color("#362f32"))
	_block("StampBank", BANK_CENTERS[0], BANK_SIZE, Color("#605159"))
	_block("QuenchBank", BANK_CENTERS[1], BANK_SIZE, Color("#48525b"))
	_block("PilotBilletCradle", CRADLE_CENTER, CRADLE_SIZE, Color("#59636b"))
	# Flush iron strike-plates: Kane can bait the hammer across one without a raised
	# collider masking the projected fan, or use the whip instead.
	for at: Vector3 in STRIKE_ANVILS:
		_block("TemperAnvil", at + Vector3.DOWN * 0.035, Vector3(2.4,0.1,1.5), Color("#a38768"))
		for side: float in [-0.8,0.8]:
			_block("AnvilEdge", at + Vector3(side,-0.022,0), Vector3(0.09,0.1,1.5), Color("#ead1a0"))
	for z: float in [-15.5,-29.8,-38.0]:
		doors.append(Bars.make(self, "Grate%d" % doors.size(), Vector3(0,0,z), 16, 1.15))
	Look.dress(self)

func refresh(rooms: int, mark: bool) -> void:
	for i: int in doors.size():
		doors[i].call("set_closed", i >= rooms if i < 2 else not mark)

func _block(label: String, at: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = at
	add_child(body)
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	var geometry := BoxMesh.new()
	geometry.size = size
	var mesh := MeshInstance3D.new()
	mesh.mesh = geometry
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
	body.add_child(mesh)
