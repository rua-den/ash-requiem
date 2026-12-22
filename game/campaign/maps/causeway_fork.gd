extends Node3D
## Two inlaid routes lead to the same arch. Walking onto a waystone chooses an
## approach. Defeating the sentry directly takes the weir; waiting never chooses.
## Presentation only at the passage; no input binding, new collider or profile write.

const AQUEDUCT := &"aqueduct"
const WEIR := &"weir"
const GATE := Vector3(0, 0, -10.4)
const PASSAGE_NOTE_DISTANCE_SQ := 2.25 * 2.25
const WEST_MARK := Vector3(-3.1, 0, 3.1)
const WEIR_MARK := Vector3(3.1, 0, -3.1)
const WEST_COLOR := Color("#75a69d")
const WEIR_COLOR := Color("#bb9c6a")
const CLEARANCE_SQ := 3.0 * 3.0
# Exact shipped captions (veyr_intro.gd, I05 and I09). These are echoes of
# the prologue for the player, not new events at the waystones.
const AQUEDUCT_ECHO := "Kane: Why are they targeting their own?"
const WEIR_ECHO := "Tur: Do you want to live?"

var choice: StringName = &""
var _arena: Node3D
var _deployed: int = 0
var _labels: Dictionary[StringName, Label3D] = {}
var _tracks: Dictionary[StringName, StandardMaterial3D] = {}
var _clear_kills: int
var _passage_note: Label3D

func _init(arena: Node3D, clear_kills: int) -> void:
	_arena = arena
	_clear_kills = clear_kills

func _ready() -> void:
	_make_path(AQUEDUCT, WEST_COLOR,
		[Vector3(-0.6, 0, 0.6), WEST_MARK, Vector3(-7.1, 0, 1.1), Vector3(-7, 0, -5.4), GATE])
	_make_path(WEIR, WEIR_COLOR,
		[Vector3(0.6, 0, -0.6), WEIR_MARK, Vector3(5.5, 0, -6.6), Vector3(3.8, 0, -8.5), GATE])
	_passage_note = Label3D.new()
	_passage_note.name = "NorthPassageObjective"
	_passage_note.position = GATE + Vector3(0.0, 1.65, -0.42)
	_passage_note.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_passage_note.font_size = 48
	_passage_note.pixel_size = 0.007
	_passage_note.outline_size = 9
	_passage_note.modulate = Color("#efdfbf")
	_passage_note.outline_modulate = Color("#252a2c")
	_passage_note.hide()
	add_child(_passage_note)
	_arena.connect(&"enemy_killed", _update_passage_copy)
	_update_passage_copy()

func _update_passage_copy(_stable_id: int = 0) -> void:
	var remaining := _clear_kills - int(_arena.get("kills"))
	if remaining <= 0:
		_passage_note.text = ""
		_passage_note.hide()
		set_process(false)
		return
	_passage_note.text = "NORTH PASSAGE\nDefeat %d remaining %s to open." % [
		remaining, "guard" if remaining == 1 else "guards"]

func _process(_delta: float) -> void:
	var player := _arena.get("player") as Node
	var motor := player.get_node_or_null("Motor") as Node3D if player != null else null
	if motor == null or _arena.get("finished") or _arena.get("dead"):
		_passage_note.hide()
		return
	var offset := to_local(motor.global_position) - GATE
	if Vector2(offset.x, offset.z).length_squared() > PASSAGE_NOTE_DISTANCE_SQ:
		_passage_note.hide()
		return
	# A world-space note near the passage, not a new flash over existing HUD copy.
	var hud := _arena.get("hud") as Node
	var banner := hud.get("center_label") as Label if hud != null else null
	_passage_note.visible = banner == null or banner.text.is_empty()


func _make_path(id: StringName, tint: Color, points: PackedVector3Array) -> void:
	var track := MeshInstance3D.new()
	track.name = str(id) + "_inlay"
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = tint.darkened(0.21)
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Flat chevrons (not combat telegraphs); split bars distinguish the weir
	# from the aqueduct without colour. Both tracks end at the North Weir arch.
	for i: int in range(points.size() - 1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var forward := a.direction_to(b)
		var side := Vector3.UP.cross(forward)
		var count := maxi(1, roundi(a.distance_to(b) / 1.35))
		for j: int in count:
			var mid := a.lerp(b, (float(j) + 0.5) / float(count))
			var nose := mid + forward * 0.27
			_strip(s, nose, mid - forward * 0.19 + side * 0.29, 0.047)
			_strip(s, nose, mid - forward * 0.19 - side * 0.29, 0.047)
			if id == WEIR:
				var tail := mid - forward * 0.32
				_strip(s, tail - side * 0.23, tail + side * 0.23, 0.036)
	track.mesh = s.commit()
	track.material_override = mat
	track.position.y = 0.034
	track.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(track)
	_tracks[id] = mat

	var signpost := Area3D.new()
	signpost.name = str(id) + "_marker"
	signpost.position = points[1]
	signpost.collision_layer = 0
	signpost.collision_mask = 2 # player Motor only; no blocking collider
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 1.18
	cylinder.height = 4.0
	shape.position.y = 1.8
	shape.shape = cylinder
	signpost.add_child(shape)
	var label := Label3D.new()
	label.name = "Waystone"
	label.text = _title(id)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 48
	label.pixel_size = 0.0062
	label.outline_size = 9
	label.modulate = tint.lightened(0.32)
	label.outline_modulate = Color("#252a2c")
	label.position = Vector3(0, 0.68, -0.65)
	signpost.add_child(label)
	_labels[id] = label
	signpost.body_entered.connect(_entered.bind(id))
	signpost.body_exited.connect(_exited.bind(id))
	add_child(signpost)

static func _strip(s: SurfaceTool, a: Vector3, b: Vector3, width: float) -> void:
	var n := a.direction_to(b).cross(Vector3.UP) * width
	for vertex: Vector3 in [a-n, a+n, b+n, a-n, b+n, b-n]:
		s.add_vertex(vertex)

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
	_choose(id)
	if choice == id:
		# Optional and local; no modal or HUD covering telegraphs.
		var echo := AQUEDUCT_ECHO if id == AQUEDUCT else WEIR_ECHO
		var tell := "Bell sweep: clear the ring." if id == AQUEDUCT else "Bell rush: step aside."
		_labels[id].text = "%s / VEYR ECHO\n%s\n%s" % [_title(id), echo, tell]

func _exited(body: Node3D, id: StringName) -> void:
	if _is_hero(body) and choice == id and is_instance_valid(_labels.get(id)):
		_labels[id].text = _title(id)

func _choose(id: StringName) -> void:
	if choice != &"":
		return
	choice = id
	var other: StringName = WEIR if choice == AQUEDUCT else AQUEDUCT
	_labels[other].hide()
	_tracks[other].albedo_color = _tracks[other].albedo_color.darkened(0.50)

func sentry_down() -> void:
	if _deployed == 1 and choice == &"":
		_choose(WEIR)

func next_guard_position() -> Vector3:
	var preferred: Vector3
	var reserve: Vector3
	match _deployed:
		0:
			preferred = Vector3(-4.9, 0, -5.4)
			reserve = Vector3(2.0, 0, -8.9)
		1: # Aqueduct patrol files along one bank; weir guards flank from two piers.
			preferred = Vector3(-8.7, 0, 1.5) if choice == AQUEDUCT else Vector3(-4.9, 0, -8.4)
			reserve = Vector3(-4.0, 0, 7.0) if choice == AQUEDUCT else Vector3(-9.1, 0, -1.8)
		_:
			preferred = Vector3(-8.2, 0, -4.5) if choice == AQUEDUCT else Vector3(5.5, 0, -8.3)
			reserve = Vector3(-0.5, 0, -9.1) if choice == AQUEDUCT else Vector3(9.4, 0, -1.0)
	_deployed += 1
	var motor := (_arena.get("player") as Node).get_node("Motor") as Node3D
	var foot := motor.global_position
	foot.y = 0.0
	return reserve if foot.distance_squared_to(preferred) < CLEARANCE_SQ else preferred
