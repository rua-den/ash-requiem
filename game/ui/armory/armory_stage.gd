class_name AshArmoryStage
extends SubViewportContainer
## 3D preview stage (AshPreviewSet: dais, pillars, lights, embers) with two views of a weapon: OBJECT (the weapon
## itself, stood up over the dais, swaying; characters turn on it) and HAND (the fighter performing its moves,
## AshWeaponDemo). Drag to orbit, wheel / triggers to zoom, reset restores. Content is scaled to one frame, so a
## long sword, a pair, a chain and a bow all fill the stage alike.

## HAND view: a new move or combo step began.
signal move_changed(move: Dictionary, step: int)

enum View { OBJECT, HAND }

const FOV := 30.0
const SPIN_DEG := 22.0
## Weapons sway instead of turning so a flat one (chain, bow) is never seen edge-on.
const SWAY_DEG := 34.0
const SWAY_SPEED := 0.55
const SPIN_RESUME_SECONDS := 1.6
const DRAG_SENSITIVITY := 0.01
const STICK_SPEED := 2.4
const ZOOM_STEP := 0.9
const MIN_ZOOM := 0.35
const MAX_ZOOM := 2.2
const DEFAULT_PITCH := 0.13
const MIN_PITCH := -0.04
const MAX_PITCH := 1.25
const STICK_DEADZONE := 0.2
const SINGLE_TILT_DEG := 30.0
const PAIR_TILT_DEG := 14.0
const BOB_SPEED := 1.3
## A piece this much deeper than wide is flat and gets turned to face the camera.
const FLAT_RATIO := 1.8
const BOB_M := 0.022
## The space above the dais a weapon is scaled into, and how high it floats.
const WEAPON_BOX := Vector2(2.3, 1.95)
const FLOAT_HEIGHT := 0.24
## [look-at height, half height, half width] of the framed space per content.
const FRAME_WEAPON := Vector3(0.98, 1.34, 1.3)
const FRAME_CHARACTER := Vector3(0.82, 1.2, 1.2)
## HAND view: share of the half width a move may use, and the pixels the view toggle and move plate cover.
const HAND_SIDE_FILL := 0.93
const HAND_TOP_PX := 50.0
const HAND_BOTTOM_PX := 52.0
## Camera spring stiffness between moves (critically damped, so it eases in and out and never overshoots). Pulling
## back is quicker than closing in: a longer swing must be in frame before it starts.
const EASE_OUT_STIFFNESS := 45.0
const EASE_IN_STIFFNESS := 18.0
const HAND_YAW := PI * 0.5 + 0.62
const PLAYER_SCENE := "res://game/player/player_combat.tscn"

var viewport: SubViewport
var camera: Camera3D
var turntable: Node3D
var view: int = View.OBJECT
var yaw := 0.0
var pitch := DEFAULT_PITCH
var zoom := 1.0
var base_distance := 3.0
var default_yaw := 0.0
var spin := 0.0
var demo: AshWeaponDemo
var _set: AshPreviewSet
var _world: Node3D
var _idle_time := SPIN_RESUME_SECONDS
var _sway_time := 0.0
var _anim: AnimationPlayer
var _bob_time := 0.0
var _upright := true
var _weapon: WeaponDef
var _frame := FRAME_WEAPON
var _target := Vector3.ZERO
## HAND view: the outline the current move sweeps, the framing it asks for and the camera's speed towards it.
var _move_points := PackedVector3Array()
var _goal_target := Vector3.ZERO
var _goal_distance := 3.0
var _target_speed := Vector3.ZERO
var _distance_speed := 0.0
var _equip_pending := false

func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.size = Vector2i(640, 640)
	add_child(viewport)
	_world = Node3D.new()
	viewport.add_child(_world)
	_set = AshPreviewSet.new()
	_world.add_child(_set)
	turntable = Node3D.new()
	turntable.name = "Turntable"
	_world.add_child(turntable)
	camera = Camera3D.new()
	camera.fov = FOV
	camera.current = true
	_world.add_child(camera)
	resized.connect(_fit_camera)

func _ready() -> void:
	_fit_camera()

## Drops the shown object (the fighter of the HAND view stays for the next weapon; see release()).
func clear() -> void:
	_anim = null
	turntable.position = Vector3.ZERO
	for child in turntable.get_children():
		turntable.remove_child(child)
		child.free()

## Frees everything built, including the HAND view's fighter. For when the screen is hidden.
func release() -> void:
	clear()
	_weapon = null
	_equip_pending = false
	if demo != null:
		_world.remove_child(demo)
		demo.free()
		demo = null
	turntable.visible = true

## Replaces the stage content. `upright` stands each piece's longest axis vertical (weapons).
func show_pieces(pieces: Array[Node3D], upright: bool) -> void:
	clear()
	turntable.visible = true  # bounds only count visible meshes (the HAND view hides the turntable)
	_upright = upright
	var group := Node3D.new()
	turntable.add_child(group)
	var wrappers: Array[Node3D] = []
	var extents: Array[Vector3] = []
	for i in pieces.size():
		var wrapper := Node3D.new()
		group.add_child(wrapper)
		wrapper.add_child(pieces[i])
		if upright and pieces[i].has_method("prepare_for_display"):
			pieces[i].call("prepare_for_display")
		var tilt := SINGLE_TILT_DEG if pieces.size() < 2 else (PAIR_TILT_DEG if i == 0 else -PAIR_TILT_DEG)
		extents.append(_centre(wrapper, upright, tilt))
		wrappers.append(wrapper)
	var gap := 0.08 if extents.is_empty() else extents[0].y * 0.1
	var total := Vector2(gap * float(maxi(extents.size() - 1, 0)), 0.0)
	for e in extents:
		total.x += e.x
		total.y = maxf(total.y, e.y)
	var cursor := -total.x * 0.5
	for i in wrappers.size():
		wrappers[i].position.x = cursor + extents[i].x * 0.5
		cursor += extents[i].x + gap
	if upright and total.x > 0.0 and total.y > 0.0:
		var fit := minf(WEAPON_BOX.x / total.x, WEAPON_BOX.y / total.y)
		group.scale = Vector3.ONE * fit
		group.position.y = FLOAT_HEIGHT + total.y * fit * 0.5
	else:
		group.position.y = total.y * 0.5
	_refresh_view()

## Shows a weapon: its rig pieces for the OBJECT view and the fighter holding it for HAND.
func show_weapon(def: WeaponDef) -> void:
	set_demo_weapon(def)
	show_pieces(weapon_pieces(def), true)

## Fresh display nodes of a weapon (main and off hand).
static func weapon_pieces(def: WeaponDef) -> Array[Node3D]:
	var pieces: Array[Node3D] = []
	if def == null:
		return pieces
	if def.rig_scene != null:
		var rig := def.rig_scene.instantiate() as Node3D
		if rig != null:
			pieces.append(rig)
	else:
		var sword := _builtin_sword()
		if sword != null:
			pieces.append(sword)
	if def.offhand_rig_scene != null:
		var off := def.offhand_rig_scene.instantiate() as Node3D
		if off != null:
			pieces.append(off)
	return pieces

## A def without a rig scene uses the sword mesh that ships on the player's arm rig.
static func _builtin_sword() -> Node3D:
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate()
	var sword := player.get_node_or_null("Motor/ArmRig/Forearm/Sword") as Node3D
	if sword == null:
		player.free()
		return null
	sword.get_parent().remove_child(sword)
	player.free()
	sword.position = Vector3.ZERO
	sword.rotation = Vector3.ZERO
	return sword

## The weapon the HAND view equips.
func set_demo_weapon(def: WeaponDef) -> void:
	_weapon = def
	if def != null:
		_set.set_accent(AshWeaponArt.accent(def))

func set_accent(accent: Color) -> void:
	_set.set_accent(accent)

func set_view(value: int) -> void:
	view = value
	_refresh_view()

func showing_hand() -> bool:
	return view == View.HAND and _upright and _weapon != null

## Applies the current view to the content and reframes.
func _refresh_view() -> void:
	var hand := showing_hand()
	turntable.visible = not hand
	_set.set_showcase(not hand and _upright)
	if hand:
		if demo == null:
			demo = AshWeaponDemo.new()
			demo.move_changed.connect(_on_move_changed)
			_world.add_child(demo)
			var fighter := CharacterRegistry.get_def(CharacterRegistry.resolve_id(CharacterRegistry.selected()))
			demo.build(fighter, SkinRegistry.resolve(fighter) if fighter != null else null)
		if demo.weapon == null:
			demo.equip(_weapon)
		elif demo.weapon != _weapon:
			_equip_pending = true  # next frame: spreads the switch over two frames, behind the cross-fade
		else:
			demo.move_changed.emit(demo.current_move(), demo.step)
	if demo != null:
		demo.visible = hand
		demo.process_mode = Node.PROCESS_MODE_INHERIT if hand else Node.PROCESS_MODE_DISABLED
	if hand:
		default_yaw = HAND_YAW
		var move := demo.current_move() if demo.weapon == _weapon else {}
		var moves := AshWeaponDemo.moves_for(_weapon)
		_move_points = AshPreviewFrames.points_for(_weapon.id, String((move if not move.is_empty() else moves[0]).get("title", "")))
	else:
		_frame = FRAME_WEAPON if _upright else FRAME_CHARACTER
		_target = Vector3(0.0, _frame.x, 0.0)
		default_yaw = 0.0 if _upright else PI
	_set.face(default_yaw)
	_fit_camera()
	reset_view()

## The camera eases to the box of a move as soon as it is announced, during the pause before it starts.
func _on_move_changed(move: Dictionary, step: int) -> void:
	move_changed.emit(move, step)
	if showing_hand() and demo.weapon == _weapon and not move.is_empty():
		_move_points = AshPreviewFrames.points_for(_weapon.id, String(move["title"]))
		_solve_hand_frame()

## Closest camera (and its look-at point) that holds every point of the move's outline at the default view, clear of
## the overlays at the top and bottom. Exact for a pinhole camera: each axis gives one lower bound on the distance.
func _solve_hand_frame() -> void:
	if _move_points.is_empty():
		return
	var aspect := size.x / size.y if size.x > 0.0 and size.y > 0.0 else 1.0
	var height := maxf(size.y, 1.0)
	var tangent := tan(deg_to_rad(FOV * 0.5))
	var side := tangent * aspect * HAND_SIDE_FILL
	var high := tangent * clampf(1.0 - 2.0 * HAND_TOP_PX / height, 0.5, 0.95)
	var low := tangent * clampf(1.0 - 2.0 * HAND_BOTTOM_PX / height, 0.5, 0.95)
	var basis := Basis(Vector3.UP, default_yaw) * Basis(Vector3.RIGHT, -DEFAULT_PITCH)
	var centre := _move_points[0]
	var right_max := -INF
	var left_min := INF
	var top_max := -INF
	var bottom_min := INF
	for point in _move_points:
		var local := point - centre
		var x := local.dot(basis.x)
		var y := local.dot(basis.y)
		var z := local.dot(basis.z)
		right_max = maxf(right_max, x + side * z)
		left_min = minf(left_min, x - side * z)
		top_max = maxf(top_max, y + high * z)
		bottom_min = minf(bottom_min, y - low * z)
	var distance := maxf((right_max - left_min) / (2.0 * side), (top_max - bottom_min) / (high + low))
	var offset_x := (right_max + left_min) * 0.5
	var offset_y := (top_max - high * distance + bottom_min + low * distance) * 0.5
	_goal_target = centre + basis.x * offset_x + basis.y * offset_y
	_goal_distance = distance

func _snap_camera() -> void:
	_target = _goal_target
	base_distance = _goal_distance
	_target_speed = Vector3.ZERO
	_distance_speed = 0.0
	_apply_fog()

func _ease_camera(delta: float) -> void:
	var stiffness := EASE_OUT_STIFFNESS if _goal_distance > base_distance else EASE_IN_STIFFNESS
	var damping := 2.0 * sqrt(stiffness)
	# Small sub-steps keep the spring stable across a long frame.
	var left := minf(delta, 0.1)
	while left > 0.0:
		var h := minf(left, 1.0 / 60.0)
		left -= h
		_target_speed += ((_goal_target - _target) * stiffness - _target_speed * damping) * h
		_target += _target_speed * h
		_distance_speed += ((_goal_distance - base_distance) * stiffness - _distance_speed * damping) * h
		base_distance += _distance_speed * h
	_apply_fog()
	_apply_camera()

## Distance that shows the whole framed box at the current aspect.
func _fit_camera() -> void:
	if showing_hand() and demo != null:
		_solve_hand_frame()
		_snap_camera()
	else:
		var aspect := size.x / size.y if size.x > 0.0 and size.y > 0.0 else 1.0
		var tangent := tan(deg_to_rad(FOV * 0.5))
		base_distance = maxf(_frame.y / tangent, _frame.z / (tangent * aspect))
		_apply_fog()
	camera.near = 0.05
	camera.far = 60.0
	_apply_camera()

## Fog starts just behind the subject, so a wide frame (farther camera) does not grey the fighter out.
func _apply_fog() -> void:
	_set.environment.fog_depth_begin = base_distance + 1.5
	_set.environment.fog_depth_end = base_distance + 12.0

## World corners of every mesh currently drawn under `root`: what the HAND view has to keep in frame. The swing
## trail is left out: it is a fading ribbon behind the measured blade and tip, and its tail can fly far off them.
static func motion_points(root: Node) -> PackedVector3Array:
	var points := PackedVector3Array()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or mesh.layers == 0 or mesh is SwordTrail or not mesh.is_visible_in_tree():
			continue
		var local := mesh.get_aabb()
		if not local.has_surface():
			continue
		for i in 8:
			points.append(mesh.global_transform * local.get_endpoint(i))
	return points

## Centres `wrapper` content on its origin; optionally stands the longest axis up, turns the broad side to the
## front and leans it. Returns the size.
func _centre(wrapper: Node3D, upright: bool, tilt_deg: float) -> Vector3:
	var box := _bounds(wrapper)
	if upright and box.has_surface():
		var s := box.size
		if s.x > s.y and s.x >= s.z:
			wrapper.rotation.z = PI * 0.5
		elif s.z > s.y and s.z > s.x:
			wrapper.rotation.x = PI * 0.5
		box = _bounds(wrapper)
		if box.size.z > box.size.x * FLAT_RATIO:
			wrapper.basis = Basis(Vector3.UP, PI * 0.5) * wrapper.basis
		wrapper.basis = Basis(Vector3.BACK, deg_to_rad(tilt_deg)) * wrapper.basis
		box = _bounds(wrapper)
	var centre := box.get_center() if box.has_surface() else Vector3.ZERO
	var extent := box.size if box.has_surface() else Vector3.ONE * 0.5
	for child in wrapper.get_children():
		(child as Node3D).position -= wrapper.basis.inverse() * centre
	return extent

## Bounds of every visible mesh under `root`, in the space of root's parent.
func _bounds(root: Node3D) -> AABB:
	var parent := root.get_parent_node_3d()
	var inverse := parent.global_transform.affine_inverse() if parent != null else Transform3D.IDENTITY
	var box := AABB()
	var first := true
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node := stack.pop_back() as Node
		for child in node.get_children():
			stack.append(child)
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var local: AABB = inverse * mesh.global_transform * mesh.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box

## Plays the standing idle clip under `anim_root`, looping. False when there is none.
## Picks "Idle" before any other clip whose name merely contains "idle" (Crouch_Idle, Sword_Idle, Spell_Simple_Idle
## would otherwise show a hunched or half-drawn pose on the display stand).
func play_idle(anim_root: Node) -> bool:
	if anim_root == null:
		return false
	var best_player: AnimationPlayer = null
	var best_clip := &""
	var best_rank := 99
	for p in anim_root.find_children("*", "AnimationPlayer", true, false):
		var player := p as AnimationPlayer
		for clip in player.get_animation_list():
			var rank := _idle_rank(String(clip))
			if rank < best_rank:
				best_rank = rank
				best_player = player
				best_clip = clip
	if best_player == null:
		return false
	var animation := best_player.get_animation(best_clip)
	if animation != null:
		animation.loop_mode = Animation.LOOP_LINEAR
	best_player.play(best_clip)
	_anim = best_player
	return true

## 0 = plain idle, 1 = idle variant, 2 = other clip with "idle" in the name, 99 = not an idle clip.
static func _idle_rank(clip: String) -> int:
	var name := clip.get_file().to_lower()
	if name == "idle" or name == "idle_loop":
		return 0
	if name.begins_with("idle"):
		return 1
	if name.contains("idle") and not (name.contains("crouch") or name.contains("sword") or name.contains("spell")):
		return 2
	if name.contains("idle"):
		return 3
	return 99

func is_idle_playing() -> bool:
	return _anim != null and _anim.is_playing()

func rotate_view(d_yaw: float, d_pitch: float) -> void:
	yaw += d_yaw
	pitch = clampf(pitch + d_pitch, MIN_PITCH, MAX_PITCH)
	_idle_time = 0.0
	_apply_camera()

## Positive `amount` zooms in. Multiplicative so each step feels the same at any distance.
func zoom_view(amount: float) -> void:
	zoom = clampf(zoom * pow(ZOOM_STEP, amount), MIN_ZOOM, MAX_ZOOM)
	_apply_camera()

func reset_view() -> void:
	yaw = default_yaw
	pitch = DEFAULT_PITCH
	zoom = 1.0
	spin = 0.0
	_sway_time = 0.0
	turntable.rotation.y = 0.0
	_idle_time = SPIN_RESUME_SECONDS
	_apply_camera()

func _apply_camera() -> void:
	if camera == null or not camera.is_inside_tree():
		return
	var orbit := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch)
	camera.look_at_from_position(_target + orbit * Vector3(0.0, 0.0, base_distance * zoom), _target, Vector3.UP)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if motion.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT) != 0:
			rotate_view(-motion.relative.x * DRAG_SENSITIVITY, motion.relative.y * DRAG_SENSITIVITY)
			accept_event()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var button := event as InputEventMouseButton
		var amount := button.factor if button.factor > 0.0 else 1.0
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_view(amount)
			accept_event()
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_view(-amount)
			accept_event()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _equip_pending and demo != null:
		_equip_pending = false
		demo.equip(_weapon)
		_solve_hand_frame()
		_snap_camera()
		_apply_camera()
	elif showing_hand():
		_ease_camera(delta)
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > STICK_DEADZONE:
		rotate_view(-stick.x * STICK_SPEED * delta, stick.y * STICK_SPEED * delta)
	var trigger := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
	if absf(trigger) > STICK_DEADZONE:
		zoom_view(trigger * 6.0 * delta)
	if _upright:
		_bob_time += delta
		turntable.position.y = sin(_bob_time * BOB_SPEED * PI) * BOB_M
	_idle_time += delta
	if _idle_time >= SPIN_RESUME_SECONDS:
		if _upright:
			_sway_time += delta
			spin = sin(_sway_time * SWAY_SPEED) * deg_to_rad(SWAY_DEG)
		else:
			spin += deg_to_rad(SPIN_DEG) * delta
		turntable.rotation.y = spin
