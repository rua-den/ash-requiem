extends Node3D
## A winch on the tide wharf: a timber cradle, a chain drum with a spoked wheel, and an anchor chain running over the
## quay edge. Turning it winds the wheel round, draws the slack out of the chain and lights the lamp.
## Presentation only; required_leg.gd owns whether it was turned.

const TIMBER := Color("#5b4a3e")
const IRON := Color("#3f4650")
const BRONZE := Color("#b08d62")
const LIT := Color("#9fe3e0")
## Half a spoke short of a repeat, so the turned wheel reads differently from the still one.
const TURN := TAU * 0.3125

var _wheel: Node3D
var _slack: Node3D
var _taut: Node3D
var _lamp: StandardMaterial3D

static func make(parent: Node3D, at: Vector3, title: String) -> Node3D:
	var winch := (load("res://game/campaign/nerissa/leg/anchor_winch.gd") as GDScript).new() as Node3D
	winch.name = "AnchorWinch"
	winch.position = at
	parent.add_child(winch)
	winch.call("_build", title, signf(at.x))
	return winch

## `side` is the bank the winch stands on: the chain leaves over that edge.
func _build(title: String, side: float) -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 1.0, 1.3)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = 0.5
	body.add_child(shape)
	_part(self, Vector3(0, 0.08, 0), Vector3(1.3, 0.16, 1.6), TIMBER.darkened(0.25))
	for z: float in [-0.58, 0.58]:
		_part(self, Vector3(0, 0.55, z), Vector3(0.72, 0.86, 0.18), TIMBER)
		_part(self, Vector3(0, 1.0, z), Vector3(0.3, 0.14, 0.24), IRON)
	_drum(self, Vector3(0, 0.82, 0), 0.27, 0.95, IRON.lightened(0.08))
	for z: float in [-0.3, -0.1, 0.1, 0.3]:
		_drum(self, Vector3(0, 0.82, z), 0.3, 0.07, IRON.darkened(0.2))
	# The wheel faces the quay's middle, where Kane takes hold of it.
	_wheel = Node3D.new()
	_wheel.position = Vector3(-side * 0.5, 0.82, 0.82)
	add_child(_wheel)
	for i: int in 4:
		var spoke := _part(_wheel, Vector3.ZERO, Vector3(0.09, 1.16, 0.09), BRONZE)
		spoke.rotation.z = i * PI / 4.0
		for end: float in [-0.6, 0.6]:
			var grip := _part(_wheel, Vector3(0, end, 0).rotated(Vector3.BACK, i * PI / 4.0),
				Vector3(0.15, 0.15, 0.2), BRONZE.lightened(0.2))
			grip.rotation.z = i * PI / 4.0
	_slack = Node3D.new()
	add_child(_slack)
	_chain(_slack, [Vector3(side * 0.25, 0.75, 0), Vector3(side * 0.85, 0.1, 0.25), Vector3(side * 1.3, 0.06, -0.15),
		Vector3(side * 1.75, 0.2, 0), Vector3(side * 2.2, -0.5, 0)])
	_taut = Node3D.new()
	add_child(_taut)
	_chain(_taut, [Vector3(side * 0.25, 0.86, 0), Vector3(side * 1.9, 1.48, 0), Vector3(side * 2.6, -0.5, 0)])
	var lamp := _part(self, Vector3(-side * 0.3, 1.16, -0.58), Vector3(0.18, 0.2, 0.18), IRON.darkened(0.3))
	_lamp = lamp.material_override as StandardMaterial3D
	var label := Label3D.new()
	label.text = title
	label.position = Vector3(0, 2.5, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.pixel_size = 0.008
	label.outline_size = 9
	label.modulate = Color("#dfe8e6")
	add_child(label)
	set_used(false)

func set_used(on: bool) -> void:
	_wheel.rotation.z = TURN if on else 0.0
	_slack.visible = not on
	_taut.visible = on
	_lamp.emission_enabled = on
	_lamp.emission = LIT
	_lamp.emission_energy_multiplier = 0.8
	_lamp.albedo_color = LIT if on else Color("#1d2226")

## Alternate links stand flat and on edge.
func _chain(parent: Node3D, points: Array) -> void:
	var link := 0
	for i: int in points.size() - 1:
		var from: Vector3 = points[i]
		var to: Vector3 = points[i + 1]
		var along := to - from
		var count := ceili(along.length() / 0.2)
		for n: int in count:
			var piece := _part(parent, from + along * ((n + 0.5) / count),
				Vector3(0.2, 0.06, 0.16) if link % 2 == 0 else Vector3(0.2, 0.16, 0.06), IRON.lightened(0.25))
			piece.rotation = Vector3(0, atan2(-along.z, along.x), atan2(along.y, Vector2(along.x, along.z).length()))
			link += 1

func _drum(parent: Node3D, at: Vector3, radius: float, length: float, tint: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 12
	var shown := _shown(parent, mesh, at, tint)
	shown.rotation.x = PI * 0.5

func _part(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _shown(parent, mesh, at, tint)

func _shown(parent: Node3D, mesh: Mesh, at: Vector3, tint: Color) -> MeshInstance3D:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = 0.25
	material.roughness = 0.72
	shown.material_override = material
	shown.position = at
	parent.add_child(shown)
	return shown
