extends Node3D
const Look := preload("res://game/campaign/nerissa/art/lake_look.gd")
const CENTER := Vector3(0,0,-41)
const CP := [Vector3(0,0,0),Vector3(-1,0,-12),Vector3(0,0,-29)]
const Bars := preload("res://game/campaign/garden/route/garden_bars.gd")
const SideYard := preload("res://game/campaign/optional/side_yard.gd")
const Posts := preload("res://game/campaign/optional/posts.gd")
var bridge_gate: StaticBody3D

func build() -> void:
	_block("Shale",Vector3(0,-0.24,-24),Vector3(16,0.48,58),Color("#39474b"))
	_block("WestShore",Vector3(-8.15,1,-24),Vector3(0.3,2,58),Color("#373c44"))
	# The east shore opens once, onto a shelf.
	_shore("EastShore",5.0,Posts.LAKE_MOUTH.y)
	_shore("EastShoreFar",Posts.LAKE_MOUTH.x,-53.0)
	_shore_shelf()
	# No back wall: the tide wharf's last gate stands at z +5.2 (nerissa/leg/tide_wharf.gd).
	_block("Head",Vector3(0,1,-53.1),Vector3(16,2,0.2),Color("#373c44"))
	_block("TowerPier",Vector3(5.8,0.6,-16),Vector3(4,1.2,5),Color("#677078"))
	_block("DryFooting",Vector3(-4,-0.046,-7),Vector3(2.8,0.1,6),Color("#71726b"))
	bridge_gate = Bars.make(self,"TowerGrate",Vector3(0,0,-27.5),16,1.1)
	Look.dress(self)

func _shore(label: String, near: float, far: float) -> void:
	_block(label,Vector3(8.15,1,(near+far)*0.5),Vector3(0.3,2,near-far),Color("#373c44"))

## A boat hauled clear of the water with its oars still lashed, and the stakes it was drying nets on.
func _shore_shelf() -> void:
	var hull := Color("#6a5a4c")
	var oar := Color("#b7a079")
	var blocks: Array = [
		[Vector3(14.9,0.16,-8.6),Vector3(1.25,0.3,3.0),hull.darkened(0.3)],
		[Vector3(14.28,0.45,-8.6),Vector3(0.14,0.44,3.0),hull],
		[Vector3(15.52,0.45,-8.6),Vector3(0.14,0.44,3.0),hull],
		[Vector3(14.9,0.45,-10.15),Vector3(0.9,0.44,0.2),hull],
		[Vector3(14.9,0.45,-7.05),Vector3(0.9,0.44,0.2),hull],
		[Vector3(14.28,0.72,-8.6),Vector3(0.09,0.08,2.7),oar],
		[Vector3(15.52,0.72,-8.6),Vector3(0.09,0.08,2.7),oar],
		[Vector3(14.28,0.73,-7.45),Vector3(0.24,0.06,0.55),oar],
		[Vector3(15.52,0.73,-7.45),Vector3(0.24,0.06,0.55),oar],
	]
	for i: int in 4:
		blocks.append([Vector3(15.55,0.55,-4.2-i*0.7),Vector3(0.12,1.1,0.12),hull])
	SideYard.build(self,Posts.LAKE_SHELF,Posts.LAKE_MOUTH,"SHORE SHELF",Vector3(8.7,2.3,-8.5),
		Color("#4a575b"),Color("#59636b"),Color("#8fd0d6"),blocks)

func _block(label: String, at: Vector3, size: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = at # before the tree: a body moved after it joins sits at the origin for the first physics tick
	add_child(body)
	var coll := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	coll.shape = box
	body.add_child(coll)
	var mesh := BoxMesh.new()
	mesh.size = size
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	shown.material_override = mat
	body.add_child(shown)
