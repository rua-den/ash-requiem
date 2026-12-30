extends Node3D
## The collision and the visible portcullis always share a single open state.
## Narrow bars preserve the camera sightline across the bridge.
const APPROACH_M_SQUARED := 4.0 * 4.0

var _barriers: Dictionary[String, StaticBody3D] = {}
var _notes: Dictionary[String, Label3D] = {}
var _layout: Node3D
var _iron := StandardMaterial3D.new()
var _bronze := StandardMaterial3D.new()
var _rusted_stay := StandardMaterial3D.new()

func build(layout: Node3D, stage: int) -> void:
	_layout = layout
	_iron.albedo_color = Color("#433b40")
	_iron.metallic = 0.53
	_bronze.albedo_color = Color("#da9456")
	_bronze.emission_enabled = true
	_bronze.emission = Color("#844225")
	_rusted_stay.albedo_color = Color("#896144")
	_rusted_stay.roughness = 0.83
	_rusted_stay.metallic = 0.25
	if stage == 1:
		for id in ["court_a", "court_b"]:
			_gate(id, 6.4, "COURT  /  Clear either route")
		for id in ["shortcut_gate", "shortcut_gate_court"]:
			_gate(id, 4.6, "SHORTCUT  /  Unlatch from the court")
		_gate("bridge_gate", 4.6, "WEIR  /  Lower the bridge")
	else:
		_gate("red_door", 12.0, "RED DOOR  /  Break the watch")
		_gate("vault_gate", 5.6, "VAULT  /  Optional", true)

func _gate(id: String, width: float, caption: String, across_x := false) -> void:
	var gate := StaticBody3D.new()
	gate.name = id
	gate.position = _layout.point(id)
	if across_x:
		gate.rotation.y = PI / 2.0
	add_child(gate)
	_barriers[id] = gate
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 9.0, 0.3)
	collision.shape = shape
	collision.position.y = 2.5
	gate.add_child(collision)
	for i in range(ceili(width / 0.48) + 1):
		var x := lerpf(-width / 2.0, width / 2.0, float(i) / ceilf(width / 0.48))
		_beam(gate, Vector3(x, 0.75, 0), Vector3(0.085, 3.5, 0.1), _iron)
	var band: Material = _rusted_stay if id == "bridge_gate" else _bronze
	for height: float in [0.35, 2.2]:
		_beam(gate, Vector3(0, height, 0), Vector3(width, 0.11, 0.16), band)
	_notes[id] = label_at(gate, caption, Vector3.UP * 2.8)

static func label_at(parent: Node3D, caption: String, at: Vector3) -> Label3D:
	var note := Label3D.new()
	note.text = caption
	note.modulate = Color("#fff0c8")
	note.outline_modulate = Color("#130e11")
	note.outline_size = 28
	note.pixel_size = 0.0062
	note.font_size = 80
	note.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	note.position = at
	note.hide()
	parent.add_child(note)
	return note

## Gate and waystone labels are attached to the fixtures that set their approach distance.
static func nearest_fixture_label(labels: Dictionary, foot: Vector3) -> Label3D:
	var nearest: Label3D
	var best := APPROACH_M_SQUARED
	for note: Label3D in labels.values():
		var fixture := note.get_parent() as Node3D
		var distance := foot.distance_squared_to(fixture.global_position)
		if fixture.is_visible_in_tree() and distance <= best:
			nearest = note
			best = distance
	return nearest

static func show_only(labels: Dictionary, chosen: Label3D = null) -> void:
	for note: Label3D in labels.values():
		note.visible = note == chosen

func _beam(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.material_override = mat
	part.position = at
	parent.add_child(part)

func update_gate(id: String, opened: bool) -> void:
	var gate := _barriers.get(id) as StaticBody3D
	if gate != null and gate.visible == opened:
		gate.visible = not opened
		gate.collision_layer = 0 if opened else 1
		_notes[id].hide()

func show_nearby(foot: Vector3, enabled: bool) -> void:
	show_only(_notes, nearest_fixture_label(_notes, foot) if enabled else null)

func hide_notes() -> void:
	show_only(_notes)
