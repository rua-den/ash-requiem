extends Node3D
## Two offset press banks squeeze the approaches. Visible walls and physical rails share dimensions.
const Bars := preload("res://game/campaign/garden/route/garden_bars.gd")
const Look := preload("res://game/campaign/bragor/art/foundry_look.gd")
const SideYard := preload("res://game/campaign/optional/side_yard.gd")
const Posts := preload("res://game/campaign/optional/posts.gd")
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
	_rail(-8.15, 5.15, -54.15)
	# The east rail opens once, into the proofing yard.
	_rail(8.15, 5.15, Posts.FOUNDRY_MOUTH.y)
	_rail(8.15, Posts.FOUNDRY_MOUTH.x, -54.15)
	_proofing_yard()
	# No entry wall: the casting road's last gate stands at z +5.2 (bragor/leg/casting_road.gd).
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

func _rail(x: float, near: float, far: float) -> void:
	_block("Rail", Vector3(x, 0.7, (near + far) * 0.5), Vector3(0.3, 1.4, near - far), Color("#362f32"))

## Racks of one-size plate along the far wall, kegs by the mouth and the tally board that says whom they armoured.
func _proofing_yard() -> void:
	var iron := Color("#5a5560")
	var plate := Color("#9aa7ad")
	var wood := Color("#8a6a4a")
	var blocks: Array = []
	for i: int in 5:
		blocks.append([Vector3(15.55, 0.62, -31.8 - i * 1.3), Vector3(0.18, 1.1, 0.85), plate])
		blocks.append([Vector3(15.72, 0.45, -31.8 - i * 1.3), Vector3(0.14, 0.9, 1.1), iron])
	for at: Vector3 in [Vector3(9.0, 0.32, -39.3), Vector3(9.8, 0.32, -39.55), Vector3(9.3, 0.82, -39.45)]:
		blocks.append([at, Vector3(0.55, 0.62, 0.55), wood])
	blocks.append([Vector3(14.6, 0.55, -39.7), Vector3(0.16, 1.1, 0.16), wood])
	blocks.append([Vector3(14.6, 1.15, -39.68), Vector3(1.15, 0.75, 0.08), Color("#cdbb96")])
	for i: int in 4:
		blocks.append([Vector3(14.25 + i * 0.23, 1.15, -39.63), Vector3(0.06, 0.45, 0.02), Color("#3a3036")])
	SideYard.build(self, Posts.FOUNDRY_YARD, Posts.FOUNDRY_MOUTH, "PROOFING YARD", Vector3(8.7, 2.3, -35.0),
		Color("#57494a"), Color("#6b5a55"), Color("#e09a55"), blocks)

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
