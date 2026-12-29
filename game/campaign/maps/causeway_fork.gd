extends Node3D
## The two waystones are optional lore. Only entering a combat group selects
## an approach, and either path can still be explored after the court.
const Passage := preload("res://game/campaign/veyr/passage.gd")
const LABEL_AT := Vector3(0.0, 2.8, -0.65)
## The three-line echo stands higher: it stays over Kane's head from anywhere inside the marker.
const ECHO_AT := Vector3(0.0, 3.8, -0.65)
const AQUEDUCT := &"aqueduct"
const WEIR := &"weir"
const AQUEDUCT_ECHO := "Kane: Why are they targeting their own?"
const WEIR_ECHO := "Tur: Do you want to live?"

var choice: StringName = &""
var _arena: Node3D
var _labels: Dictionary[StringName, Label3D] = {}

func build(arena: Node3D, layout: Node3D) -> void:
	_arena = arena
	_marker(AQUEDUCT, layout.point("waystone_a"), Color("#75a69d"))
	_marker(WEIR, layout.point("waystone_b"), Color("#bb9c6a"))

func _marker(id: StringName, at: Vector3, tint: Color) -> void:
	var signpost := Area3D.new()
	signpost.name = str(id) + "_marker"
	signpost.position = at
	signpost.collision_layer = 0
	signpost.collision_mask = 2 # player Motor only; no blocking collider
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 1.18
	cylinder.height = 4.0
	shape.position.y = 1.8
	shape.shape = cylinder
	signpost.add_child(shape)
	var label := Passage.label_at(signpost, _title(id), LABEL_AT)
	label.name = "Waystone"
	label.modulate = tint.lightened(0.32)
	_labels[id] = label
	signpost.body_entered.connect(_entered.bind(id))
	signpost.body_exited.connect(_exited.bind(id))
	add_child(signpost)


static func _title(id: StringName) -> String:
	return "AQUEDUCT" if id == AQUEDUCT else "NORTH WEIR"

func _is_hero(body: Node3D) -> bool:
	if not is_instance_valid(_arena) or not _arena.is_inside_tree():
		return false
	var player := _arena.get("player") as Node
	return is_instance_valid(player) and player.get_node_or_null("Motor") == body

func _entered(body: Node3D, id: StringName) -> void:
	if not _is_hero(body) or _arena.get("dead") or _arena.get("finished"):
		return
	var echo := AQUEDUCT_ECHO if id == AQUEDUCT else WEIR_ECHO
	var tell := "Bell sweep: back out of reach." if id == AQUEDUCT else "Bell rush: step aside."
	_labels[id].position = ECHO_AT
	_labels[id].text = "%s / VEYR ECHO\n%s\n%s" % [_title(id), echo, tell]

func _exited(body: Node3D, id: StringName) -> void:
	if _is_hero(body) and is_instance_valid(_labels.get(id)):
		_labels[id].text = _title(id)
		_labels[id].position = LABEL_AT
