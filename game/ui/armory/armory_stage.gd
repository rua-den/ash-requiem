class_name AshArmoryStage
extends SubViewportContainer
## 3D inspection stage: transparent backdrop (the screen paints the glow behind it), key + rim light, slow turntable,
## drag to orbit, wheel / triggers to zoom. Pieces handed to show_pieces() are centred, auto-framed and, for weapons,
## stood up, leaned over and floated above a glowing ring (characters stand inside one).

const FOV := 30.0
const AUTO_SPIN_DEG := 22.0
const SPIN_RESUME_SECONDS := 1.6
const DRAG_SENSITIVITY := 0.01
const STICK_SPEED := 2.4
const ZOOM_STEP := 0.9
const MIN_ZOOM := 0.35
const MAX_ZOOM := 2.2
const DEFAULT_PITCH := 0.2
const STICK_DEADZONE := 0.2
## Weapons lean this far from vertical so a long blade reads as a displayed relic, not a stick on a disc.
const WEAPON_TILT_DEG := 38.0
const BOB_SPEED := 1.3
## Float amplitude as a fraction of the weapon's height.
const BOB_FRACTION := 0.012
const RING_INNER := 0.47
const RING_OUTER := 0.5
## Ring radius for a weapon, as a fraction of its height.
const RING_RADIUS_FRACTION := 0.34
const FRAME_MARGIN := 1.1
const WEAPON_FRAME_MARGIN := 1.4
## Gap between the weapon's lowest point and the ring, as a fraction of its height.
const RING_GAP_FRACTION := 0.07

var viewport: SubViewport
var camera: Camera3D
var turntable: Node3D
var yaw := 0.0
var pitch := DEFAULT_PITCH
var zoom := 1.0
var base_distance := 3.0
## Characters face -Z in game, so their default view looks from -Z; weapons keep +Z.
var default_yaw := 0.0
var spin := 0.0
var _idle_time := SPIN_RESUME_SECONDS
var _plinth: MeshInstance3D
var _anim: AnimationPlayer
var _bob_amp := 0.0
var _bob_time := 0.0

func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.transparent_bg = true
	viewport.size = Vector2i(640, 640)
	add_child(viewport)
	var world := Node3D.new()
	viewport.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.34, 0.48)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var key := DirectionalLight3D.new()
	key.name = "KeyLight"
	key.rotation_degrees = Vector3(-35.0, -40.0, 0.0)
	key.light_energy = 1.25
	key.light_color = Color(1.0, 0.92, 0.82)
	world.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.name = "RimLight"
	rim.rotation_degrees = Vector3(-18.0, 160.0, 0.0)
	rim.light_energy = 1.7
	rim.light_color = Color(1.0, 0.55, 0.34)
	world.add_child(rim)
	turntable = Node3D.new()
	turntable.name = "Turntable"
	world.add_child(turntable)
	_plinth = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = RING_INNER
	ring.outer_radius = RING_OUTER
	ring.rings = 64
	ring.ring_segments = 8
	_plinth.mesh = ring
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.04, 0.05)
	mat.emission_enabled = true
	mat.emission = Color(0.7, 0.28, 0.14)
	mat.emission_energy_multiplier = 0.55
	_plinth.material_override = mat
	_plinth.visible = false
	world.add_child(_plinth)
	camera = Camera3D.new()
	camera.fov = FOV
	camera.current = true
	world.add_child(camera)

func _ready() -> void:
	_apply_camera()

func clear() -> void:
	_anim = null
	_bob_amp = 0.0
	turntable.position = Vector3.ZERO
	for child in turntable.get_children():
		turntable.remove_child(child)
		child.free()
	_plinth.visible = false

## Replaces the stage content. `upright` stands each piece's longest axis vertical (weapons).
func show_pieces(pieces: Array[Node3D], upright: bool) -> void:
	clear()
	default_yaw = 0.0 if upright else PI
	var wrappers: Array[Node3D] = []
	var extents: Array[Vector3] = []
	for piece in pieces:
		var wrapper := Node3D.new()
		turntable.add_child(wrapper)
		wrapper.add_child(piece)
		if upright and piece.has_method("prepare_for_display"):
			piece.call("prepare_for_display")
		extents.append(_centre(wrapper, upright))
		wrappers.append(wrapper)
	var gap := 0.18
	var total_w := gap * float(maxi(extents.size() - 1, 0))
	for e in extents:
		total_w += e.x
	var cursor := -total_w * 0.5
	var all := Vector3(total_w, 0.0, 0.0)
	for i in wrappers.size():
		wrappers[i].position.x = cursor + extents[i].x * 0.5
		cursor += extents[i].x + gap
		all.y = maxf(all.y, extents[i].y)
		all.z = maxf(all.z, extents[i].z)
	var radius := maxf(all.length() * 0.5, 0.1)
	base_distance = radius / sin(deg_to_rad(FOV * 0.5)) * (WEAPON_FRAME_MARGIN if upright else FRAME_MARGIN)
	var ring_radius := all.y * RING_RADIUS_FRACTION if upright else maxf(all.x, all.z) * 0.4 + 0.1
	var ring_scale := ring_radius / RING_OUTER
	_plinth.scale = Vector3(ring_scale, ring_scale, ring_scale)
	if upright:
		_plinth.position = Vector3(0.0, -all.y * (0.5 + RING_GAP_FRACTION), 0.0)
		_bob_amp = all.y * BOB_FRACTION
	else:
		_plinth.position = Vector3(0.0, -all.y * 0.5 - 0.02, 0.0)
	_plinth.visible = true
	camera.near = maxf(base_distance * 0.02, 0.01)
	camera.far = base_distance * 20.0
	reset_view()

## Centres `wrapper` content on its origin; optionally rotates the longest axis to vertical, then leans it. Returns the size.
func _centre(wrapper: Node3D, upright: bool) -> Vector3:
	var box := _bounds(wrapper)
	if upright and box.has_surface():
		var s := box.size
		if s.x > s.y and s.x >= s.z:
			wrapper.rotation.z = PI * 0.5
		elif s.z > s.y and s.z > s.x:
			wrapper.rotation.x = PI * 0.5
		wrapper.basis = Basis(Vector3.BACK, deg_to_rad(WEAPON_TILT_DEG)) * wrapper.basis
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
	pitch = clampf(pitch + d_pitch, -1.2, 1.35)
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
	turntable.rotation.y = 0.0
	_idle_time = SPIN_RESUME_SECONDS
	_apply_camera()

func _apply_camera() -> void:
	if camera == null or not camera.is_inside_tree():
		return
	var orbit := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch)
	camera.look_at_from_position(orbit * Vector3(0.0, 0.0, base_distance * zoom), Vector3.ZERO, Vector3.UP)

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
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > STICK_DEADZONE:
		rotate_view(-stick.x * STICK_SPEED * delta, stick.y * STICK_SPEED * delta)
	var trigger := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
	if absf(trigger) > STICK_DEADZONE:
		zoom_view(trigger * 6.0 * delta)
	if _bob_amp > 0.0:
		_bob_time += delta
		turntable.position.y = sin(_bob_time * BOB_SPEED * TAU * 0.5) * _bob_amp
	_idle_time += delta
	if _idle_time >= SPIN_RESUME_SECONDS:
		spin += deg_to_rad(AUTO_SPIN_DEG) * delta
		turntable.rotation.y = spin
