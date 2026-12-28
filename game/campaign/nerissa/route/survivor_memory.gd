extends Node3D
## A small domestic remnant off the tower path. Never a checkpoint, enemy or pickup.
const AT := Vector3(-5.92, 0.0, -22.85)
const INSPECT_RANGE := 1.90
var read := false
var prompt := Label3D.new()
var _near := false
var _was_down := false

func build() -> void:
	name = "TheDrownedSill"
	position = AT
	var slate := StandardMaterial3D.new()
	slate.albedo_color = Color("41494c")
	var worn := StandardMaterial3D.new()
	worn.albedo_color = Color("b0a28b")
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color("9b754a")
	bronze.metallic = 0.52
	var wick := StandardMaterial3D.new()
	wick.albedo_color = Color("f2c985")
	wick.emission_enabled = true
	wick.emission = Color("cf8a46")
	# A child's height scored in a jamb beside a lamp left in the window.
	_box(Vector3(-0.55,0.54,-0.72),Vector3(0.27,1.08,0.27),slate)
	_box(Vector3(-0.55,0.65,0.72),Vector3(0.27,1.30,0.27),slate)
	_box(Vector3(-0.55,0.52,0),Vector3(0.48,0.16,1.68),worn)
	for j: int in 4:
		_box(Vector3(-0.405,0.63+0.16*j,0.72),Vector3(0.025,0.036,0.12+0.045*j),worn)
	_box(Vector3(-0.49,0.66,0.20),Vector3(0.22,0.09,0.22),bronze)
	_box(Vector3(-0.49,0.83,0.20),Vector3(0.11,0.27,0.11),wick)
	_box(Vector3(-0.49,0.99,0.20),Vector3(0.21,0.045,0.21),bronze)
	prompt.name = "OptionalInspect"
	prompt.position = Vector3(0,1.48,0)
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.font_size = 28
	prompt.pixel_size = 0.008
	prompt.outline_size = 7
	prompt.modulate = Color("fff0d5")
	prompt.visible = false
	add_child(prompt)

func _box(at: Vector3, size: Vector3, material: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = at
	add_child(mesh)

## Only an intentional new press while nearby, after the tower fight, can read the sill.
## The route passes physical input. Merely holding a strike/confirm while passing is inert.
func observe(at: Vector3, safe: bool, accept_down: bool, fresh: bool = true) -> bool:
	var near := safe and not read and Vector2(at.x-AT.x, at.z-AT.z).length() <= INSPECT_RANGE and absf(at.y-AT.y)<2.1
	var inspect := near and _near and accept_down and not _was_down and fresh
	_near = near
	_was_down = accept_down
	if inspect:
		read = true
	prompt.visible = near and not read
	if prompt.visible:
		prompt.text = "%s   ·   Read the windowsill" % AshCampaignInteract.label()
	return inspect
