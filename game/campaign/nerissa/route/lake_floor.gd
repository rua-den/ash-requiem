extends Node3D
const Look := preload("res://game/campaign/nerissa/art/lake_look.gd")
const CENTER := Vector3(0,0,-41)
const CP := [Vector3(0,0,0),Vector3(-1,0,-12),Vector3(0,0,-29)]
const Bars := preload("res://game/campaign/garden/route/garden_bars.gd")
var bridge_gate: StaticBody3D

func build() -> void:
	_block("Shale",Vector3(0,-0.24,-24),Vector3(16,0.48,58),Color("#39474b"))
	_block("WestShore",Vector3(-8.15,1,-24),Vector3(0.3,2,58),Color("#373c44"))
	_block("EastShore",Vector3(8.15,1,-24),Vector3(0.3,2,58),Color("#373c44"))
	_block("Back",Vector3(0,1,5.1),Vector3(16,2,0.2),Color("#373c44"))
	_block("Head",Vector3(0,1,-53.1),Vector3(16,2,0.2),Color("#373c44"))
	_block("TowerPier",Vector3(5.8,0.6,-16),Vector3(4,1.2,5),Color("#677078"))
	_block("DryFooting",Vector3(-4,-0.046,-7),Vector3(2.8,0.1,6),Color("#71726b"))
	bridge_gate = Bars.make(self,"TowerGrate",Vector3(0,0,-27.5),16,1.1)
	Look.dress(self)

func _block(label: String, at: Vector3, size: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = label
	add_child(body)
	body.position = at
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
