extends Node3D
## Morthis' look, read from his state and never writing it: the robed rig stretched tall, a bell for a face, long
## fingers that the strings hang from, a cage of threads while they protect him, the last knot. Presentation only.

const RIG := preload("res://game/campaign/morthis/foes/models/bell_keeper.scn")
const PoseBend := preload("res://game/campaign/morthis/foes/pose_bend.gd")
const HEIGHT := 2.35
const CLOTH := Color(0.22, 0.17, 0.19)
const BONE := Color(0.95, 0.91, 0.8)
const BRASS := Color(0.86, 0.68, 0.34)
const THREAD := Color(1.0, 0.94, 0.78)
const DRAW_THREAD := Color(0.93, 0.48, 0.19)
const KNOT := Color(0.95, 0.2, 0.16)
const HANDS := ["l", "r"]
const FINGERS := ["index", "middle", "ring", "pinky"]
const DRAW_STRANDS := 3
const DRAW_SEGMENTS := 3

var walking := false
var _player: AnimationPlayer
var _visual: Node3D
var _skeleton: Skeleton3D
var _bend: PoseBend
var _tips: Array[Node3D] = []
var _bell_mat: StandardMaterial3D
var _flinch := 0.0
var _refused := 0.0
var _time := 0.0
var _ward: Node3D
var _ward_mat: StandardMaterial3D
var _knot: Node3D
var _sign: Label3D
var _draw_threads: Node3D
var _draw_material: StandardMaterial3D
var _draw_segments: Array[MeshInstance3D] = []
var _draw_progress := 0.0

func _ready() -> void:
	var visual := Node3D.new()
	visual.name = "Visual"
	visual.scale = Vector3(1.8, HEIGHT, 1.8)
	visual.rotation.y = PI
	add_child(visual)
	_visual = visual
	var rig := RIG.instantiate() as Node3D
	visual.add_child(rig)
	_player = rig.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_skeleton = rig.find_child("Skeleton3D", true, false) as Skeleton3D
	var cloth := _flat(CLOTH, false)
	cloth.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	cloth.roughness = 0.9
	cloth.rim_enabled = true
	cloth.rim = 0.5
	cloth.emission_enabled = true
	cloth.emission = CLOTH
	cloth.emission_energy_multiplier = 0.14
	for mesh: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if mesh.name == "Eyes":
			mesh.material_override = _flat(Color(1.0, 0.95, 0.8), true)
		else:
			mesh.material_override = cloth
	_dress(cloth)
	_bend = PoseBend.new()
	_skeleton.add_child(_bend)
	_long_hands()
	_build_finger_draw()
	_build_ward()
	_build_knot()
	_sign = Label3D.new()
	_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign.no_depth_test = true
	_sign.fixed_size = false
	_sign.pixel_size = 0.009
	_sign.font_size = 72
	_sign.outline_size = 20
	_sign.position.y = 6.0
	_sign.visible = false
	add_child(_sign)

## Long pale hands, big enough to read from the camera: a palm and four fingers the strings hang from.
func _long_hands() -> void:
	var bone := _flat(BONE, false)
	bone.emission_enabled = true
	bone.emission = BONE
	bone.emission_energy_multiplier = 0.35
	for hand: String in HANDS:
		var palm := _attach("hand_%s" % hand)
		if palm == null:
			continue
		_mesh(palm, _box(Vector3(0.11, 0.13, 0.045)), bone, Vector3(0, 0.06, 0))
		for i in FINGERS.size():
			var x := (i - 1.5) * 0.045
			var finger := _mesh(palm, _cone(0.004, 0.022, 0.34, 5), bone, Vector3(x * 2.1, 0.27, 0))
			finger.rotation.z = -x * 4.0
			var tip := Node3D.new()
			palm.add_child(tip)
			tip.position = Vector3(x * 3.2, 0.43, 0)
			_tips.append(tip)

func _flat(color: Color, unshaded: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat

func _attach(bone: String) -> BoneAttachment3D:
	if _skeleton.find_bone(bone) < 0:
		return null
	var at := BoneAttachment3D.new()
	_skeleton.add_child(at)
	at.bone_name = bone
	return at

## A child of `bone` that stands upright in the rest pose, whatever way the bone itself points.
func _upright(bone: String) -> Node3D:
	var node := Node3D.new()
	_attach(bone).add_child(node)
	node.basis = _skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).basis.orthonormalized().inverse()
	return node

func _mesh(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	parent.add_child(node)
	return node

func _cone(top: float, bottom: float, height: float, sides := 10) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh

func _dress(cloth: Material) -> void:
	_bell_mat = _flat(BRASS, false)
	_bell_mat.metallic = 0.65
	_bell_mat.roughness = 0.35
	_bell_mat.emission_enabled = true
	_bell_mat.emission = BRASS
	_bell_mat.emission_energy_multiplier = 0.12
	var head := _upright("Head")
	_mesh(head, _cone(0.13, 0.24, 0.36, 16), _bell_mat, Vector3(0, 0.1, 0.01))
	_mesh(head, _cone(0.25, 0.32, 0.08, 16), _bell_mat, Vector3(0, -0.11, 0.01))
	var dark := _flat(Color(0.1, 0.06, 0.03), true)
	_mesh(head, _cone(0.285, 0.285, 0.008, 16), dark, Vector3(0, -0.153, 0.01))
	_mesh(head, _box(Vector3(0.035, 0.2, 0.02)), dark, Vector3(0, 0.07, 0.205)).rotation.x = -0.29
	_mesh(head, _box(Vector3(0.15, 0.03, 0.02)), dark, Vector3(0, 0.12, 0.19)).rotation.x = -0.29
	var loop := TorusMesh.new()
	loop.inner_radius = 0.035
	loop.outer_radius = 0.07
	_mesh(head, loop, _bell_mat, Vector3(0, 0.33, 0.01)).rotation.x = PI / 2.0
	_mesh(head, _cone(0.05, 0.05, 0.09), _bell_mat, Vector3(0, -0.18, 0.01))
	var mantle := _upright("spine_03")
	_mesh(mantle, _cone(0.09, 0.3, 0.26, 9), cloth, Vector3(0, 0.08, -0.02))
	var trim := _flat(Color(0.82, 0.76, 0.62), false)
	for side in [-1.0, 1.0]:
		_mesh(mantle, _box(Vector3(0.045, 0.62, 0.02)), trim, Vector3(side * 0.085, -0.2, 0.19)).rotation.x = -0.08
	var skirt := _upright("pelvis")
	_mesh(skirt, _cone(0.14, 0.36, 0.92, 11), cloth, Vector3(0, -0.42, -0.02))
	_mesh(skirt, _cone(0.352, 0.37, 0.05, 11), trim, Vector3(0, -0.86, -0.02))
	_mesh(mantle, _cone(0.285, 0.31, 0.035, 9), trim, Vector3(0, -0.04, -0.02))
	for i in 9:
		var rag := _mesh(skirt, _cone(0.09, 0.001, 0.22, 3), cloth, Vector3(sin(i * TAU / 9.0) * 0.34, -0.9, cos(i * TAU / 9.0) * 0.34 - 0.02))
		rag.rotation.y = i * TAU / 9.0

func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh

func _build_finger_draw() -> void:
	_draw_threads = Node3D.new()
	_draw_threads.name = "FingerLinesDraw"
	_draw_threads.hide()
	add_child(_draw_threads)
	_draw_material = _flat(DRAW_THREAD, true)
	var filament := _cone(1.0, 1.0, 1.0, 5)
	for i in DRAW_STRANDS * DRAW_SEGMENTS:
		var segment := _mesh(_draw_threads, filament, _draw_material, Vector3.ZERO)
		segment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_draw_segments.append(segment)
	_skeleton.skeleton_updated.connect(_place_draw_threads)

## Each strand joins the fingers that pull it. Loose loops straighten as the hands spread.
func _place_draw_threads() -> void:
	if not _draw_threads.visible or _tips.size() < HANDS.size() * FINGERS.size():
		return
	var tension := smoothstep(0.24, 0.86, _draw_progress)
	_draw_material.albedo_color = DRAW_THREAD.lerp(THREAD, tension)
	for strand in DRAW_STRANDS:
		var caught := smoothstep(strand * 0.09, 0.12 + strand * 0.09, _draw_progress)
		var start := to_local(_tips[strand].global_position)
		var finish := to_local(_tips[FINGERS.size() + strand].global_position)
		var slack := lerpf(0.42 + strand * 0.17, strand * 0.07, tension)
		var width := lerpf(0.024, 0.04, tension) * caught
		var from := start
		for i in DRAW_SEGMENTS:
			var part := float(i + 1) / DRAW_SEGMENTS
			var to := start.lerp(finish, part) + Vector3.DOWN * (sin(part * PI) * slack)
			var segment := _draw_segments[strand * DRAW_SEGMENTS + i]
			var span := to - from
			segment.visible = width > 0.004 and span.length_squared() > 0.0001
			if segment.visible:
				segment.transform = Transform3D(
					Basis(Quaternion(Vector3.UP, span.normalized())).scaled_local(Vector3(width, span.length(), width)),
					(from + to) * 0.5)
			from = to

## Taut threads all round him while they hold: blows meet them.
func _build_ward() -> void:
	_ward = Node3D.new()
	add_child(_ward)
	_ward_mat = _flat(Color(THREAD, 0.55), true)
	var dark := _flat(Color(0.1, 0.06, 0.08, 0.6), true)
	for i in 14:
		var a := i * TAU / 14.0
		var at := Vector3(sin(a) * 1.55, 1.7, cos(a) * 1.55)
		var line := _mesh(_ward, _cone(0.008, 0.022, 3.4, 4), dark if i % 2 == 0 else _ward_mat, at)
		line.rotation = Vector3(-cos(a) * 0.2, 0.0, sin(a) * 0.2)
		var bead := _mesh(_ward, _box(Vector3(0.09, 0.09, 0.09)), dark if i % 2 == 0 else _ward_mat, Vector3(sin(a) * 1.9, 0.1, cos(a) * 1.9))
		bead.rotation.y = a

func _build_knot() -> void:
	_knot = Node3D.new()
	_knot.top_level = true
	_knot.visible = false
	add_child(_knot)
	var core := SphereMesh.new()
	core.radius = 0.26
	core.height = 0.52
	core.radial_segments = 7
	core.rings = 4
	_mesh(_knot, core, _flat(KNOT, true), Vector3.ZERO)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.4
	ring.outer_radius = 0.48
	_mesh(_knot, ring, _flat(Color(1.0, 0.78, 0.3), true), Vector3.ZERO).rotation = Vector3(PI / 3.0, 0, 0)
	_mesh(_knot, ring, _flat(THREAD, true), Vector3.ZERO).rotation = Vector3(-PI / 3.0, 0, PI / 3.0)
	for i in 8:
		var a := i * TAU / 8.0
		var ray := _mesh(_knot, _cone(0.004, 0.02, 2.4, 3), _flat(Color(THREAD, 0.8), true), Vector3(cos(a), sin(a) * 0.5 + 0.4, 0) * 1.25)
		ray.basis = Basis(Quaternion(Vector3.UP, ray.position.normalized()))

## Where the strings of slot `i` hang from: alternating hands, one finger each.
func finger_point(i: int) -> Vector3:
	if _tips.size() < 8:
		return global_position + Vector3(0, 3.0, 0)
	return _tips[(i % 2) * 4 + (i / 2) % 4].global_position

func flinch() -> void:
	_flinch = 10.0

## A blow met the strings: they flash, and it is said.
func refuse(parent: Node, at: Vector3) -> void:
	_refused = 55.0
	AshHitSpark.spawn(parent, at + Vector3(0, 1.4, 0), Vector3.UP, THREAD, 22, 6.0, 0.1)

func present(boss: Node, ticks: float) -> void:
	if _player == null:
		return
	_time += 1.0 / 60.0
	_flinch = maxf(_flinch - 1.0, 0.0)
	_refused = maxf(_refused - 1.0, 0.0)
	var state: int = boss.state
	var down := state == AshMorthis.State.KNEEL or state == AshMorthis.State.CLOSING or state == AshMorthis.State.SUBDUED or state == AshMorthis.State.GATE
	var drawing: bool = state == AshMorthis.State.TELL and boss.attack == AshMorthis.FINGER
	_draw_threads.visible = drawing
	if drawing:
		_draw_progress = clampf(ticks / maxf(boss._tell_length(), 1.0), 0.0, 1.0)
	var clip := "Walk" if walking and state == AshMorthis.State.IDLE else "Idle"
	if down:
		clip = "Kneel"
	elif _flinch > 0.0:
		clip = "Hit_Chest"
	if _player.current_animation != clip and _player.has_animation(clip):
		if clip == "Idle" or clip == "Walk":
			_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		_player.play(clip, 0.25)
	_pose(boss, state, down, drawing)
	# On his knees he loses a third of his height and pitches forward: unmistakable from above.
	_visual.scale.y = lerpf(_visual.scale.y, HEIGHT * (0.66 if down else 1.0), 0.14)
	_visual.rotation.x = lerpf(_visual.rotation.x, -0.22 if down else 0.0, 0.14)
	var protected: bool = boss.is_protected() and state != AshMorthis.State.LAST_KNOT
	_ward.visible = protected
	if protected:
		_ward.rotation.y = _time * 0.35
		var flash := _refused / 55.0
		_ward.scale = Vector3.ONE * (1.0 + 0.12 * flash)
		_ward_mat.albedo_color = Color(THREAD.lerp(Color.WHITE, flash), 0.55 + 0.45 * flash)
	_say(boss, state, protected)
	_knot.visible = state == AshMorthis.State.LAST_KNOT
	if _knot.visible:
		_knot.global_position = boss.knot_point()
		_knot.rotation.y = _time * 0.8
		_knot.scale = Vector3.ONE * (1.0 + 0.14 * sin(_time * 6.0))

## He gathers the strands in front of his robe, then strains both hands apart. The toll lifts overhead;
## the tug hauls with one arm.
func _pose(boss: Node, state: int, down: bool, drawing: bool) -> void:
	var lift := Vector2(-0.75, -0.55) # left, right upper arm
	var elbows := Vector2.ZERO
	var wrists := Vector2(-0.35, -0.35)
	var out := 0.25 if down else 0.95
	var stoop := 0.22
	var sway := sin(_time * 1.7) * 0.12
	if state == AshMorthis.State.TELL:
		match boss.attack:
			AshMorthis.FINGER:
				var draw := smoothstep(0.2, 0.86, _draw_progress)
				lift = Vector2(-1.08, -1.42).lerp(Vector2(-0.95, -1.25), draw)
				elbows = Vector2(-0.88, -0.68).lerp(Vector2(-0.06, -0.22), draw)
				wrists = Vector2(-0.58, -0.36).lerp(Vector2(0.42, 0.18), draw)
				out = lerpf(0.16, 1.22, draw)
				stoop = lerpf(0.39, 0.52, draw)
			AshMorthis.TOLL:
				lift = Vector2(-2.7, -2.7)
				stoop = -0.14
			AshMorthis.TUG:
				lift = Vector2(-0.2, -2.3)
				stoop = -0.2
		sway = 0.0
	elif state == AshMorthis.State.RECOVERY:
		lift = Vector2(-0.4, -0.4)
		stoop = 0.5
	if down:
		lift = Vector2(-0.15, -0.15)
		stoop = 0.3
		sway = 0.0
	var target := {"spine_02": stoop, "Head": stoop * 0.6 + (0.5 if down else 0.0),
		"upperarm_l": lift.x + sway, "upperarm_r": lift.y - sway,
		"lowerarm_l": elbows.x, "lowerarm_r": elbows.y, "hand_l": wrists.x, "hand_r": wrists.y}
	var response := 0.3 if drawing else 0.16
	_bend.spreads = {"upperarm_l": lerpf(float(_bend.spreads.get("upperarm_l", 0.0)), out, response),
		"upperarm_r": lerpf(float(_bend.spreads.get("upperarm_r", 0.0)), -out, response)}
	for bone: String in target:
		_bend.bends[bone] = lerpf(float(_bend.bends.get(bone, 0.0)), float(target[bone]), response)

func _say(boss: Node, state: int, protected: bool) -> void:
	var text := ""
	var color := THREAD
	if protected and _refused > 0.0:
		text = "STRINGS HOLD"
	elif state == AshMorthis.State.KNEEL:
		var left: float = maxf(boss.tuning.kneel_ticks - boss._ticks, 0.0)
		text = "OPEN " + "|".repeat(ceili(left / 48.0))
		color = Color(1.0, 0.8, 0.3)
	elif state == AshMorthis.State.LAST_KNOT:
		text = "THE LAST KNOT"
		color = Color(1.0, 0.45, 0.35)
	elif state == AshMorthis.State.CLOSING:
		text = "STRIKE THE BELL"
		color = Color(1.0, 0.8, 0.3)
	_sign.visible = text != ""
	_sign.text = text
	_sign.modulate = color
