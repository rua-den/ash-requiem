extends RefCounted
## The place an optional encounter stands in: a yard off a chapter's east edge, its marked mouth, a lamp and name seen
## from the road, and the few blocks that say what it was. Walls collide at full height but are drawn low, because the
## combat camera looks in from the east and south.

const WALL := 2.0
const CURB := 0.45

## `floor_rect` (x, z) starting at the road's edge, `mouth` the (far, near) z of the gap. An empty rect adds only the
## sign, lamp and blocks, for a place already on the road. `blocks` = [centre, size, colour], presentation only.
static func build(parent: Node3D, floor_rect: Rect2, mouth: Vector2, title: String, sign_at: Vector3,
		stone: Color, trim: Color, lamp: Color, blocks: Array) -> Node3D:
	var yard := Node3D.new()
	yard.name = "OptionalYard"
	parent.add_child(yard)
	if floor_rect.has_area():
		var mid := floor_rect.get_center()
		_solid(yard, Vector3(mid.x, -0.28, mid.y), Vector3(floor_rect.size.x, 0.56, floor_rect.size.y), stone, 0.56)
		_solid(yard, Vector3(floor_rect.end.x + 0.18, WALL * 0.5, mid.y),
			Vector3(0.36, WALL, floor_rect.size.y + 0.72), trim, CURB)
		for z: float in [floor_rect.position.y - 0.18, floor_rect.end.y + 0.18]:
			_solid(yard, Vector3(mid.x + 0.18, WALL * 0.5, z), Vector3(floor_rect.size.x - 0.36, WALL, 0.36), trim, CURB)
		for z: float in [mouth.x - 0.12, mouth.y + 0.12]:
			_block(yard, Vector3(floor_rect.position.x + 0.15, 0.85, z), Vector3(0.32, 1.7, 0.32), trim.lightened(0.2))
			_block(yard, Vector3(floor_rect.position.x + 0.15, 1.82, z), Vector3(0.22, 0.24, 0.22), lamp, true)
	for row: Array in blocks:
		_block(yard, row[0], row[1], row[2])
	var light := OmniLight3D.new()
	light.position = sign_at
	light.light_color = lamp
	light.light_energy = 1.3
	light.omni_range = 7.0
	light.shadow_enabled = false
	yard.add_child(light)
	var label := Label3D.new()
	label.name = "YardName"
	label.text = title
	label.position = sign_at + Vector3.UP * 0.35
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.pixel_size = 0.009
	label.outline_size = 9
	label.modulate = lamp.lightened(0.45)
	yard.add_child(label)
	return yard

static func _solid(parent: Node3D, at: Vector3, size: Vector3, tint: Color, drawn: float) -> void:
	var body := StaticBody3D.new()
	body.position = at
	parent.add_child(body)
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	# The floor is drawn whole; a wall only up to `drawn` above the ground.
	var height := minf(size.y, drawn)
	_block(body, Vector3(0, drawn - at.y - height * 0.5 if at.y > 0.0 else 0.0, 0), Vector3(size.x, height, size.z), tint)

static func _block(parent: Node3D, at: Vector3, size: Vector3, tint: Color, glow := false) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.9
	if glow:
		material.emission_enabled = true
		material.emission = tint
		material.emission_energy_multiplier = 1.6
	shown.material_override = material
	shown.position = at
	parent.add_child(shown)
