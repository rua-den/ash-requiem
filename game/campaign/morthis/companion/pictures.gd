extends SceneTree
## Pictures of Kagari through the real combat camera:
##   xvfb-run -a godot --path . --resolution 1280x720 --script res://game/campaign/morthis/companion/pictures.gd -- <folder>

const Room := preload("res://game/campaign/morthis/companion/test_room.gd")
## The scene is staged this far from the room's middle, clear of the raised floor.
const O := Vector3(-4.5, 0.0, 3.0)

var _room: Node
var _she: AshCompanionKagari
var _out := "res://.agent-work/previews/m3"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_room = Room.new()
	root.add_child(_room)
	await _room.ready_room
	_she = _room.companion
	await _frames(90)
	for floor_name: String in (["dark", "light"] if args.size() < 2 else [args[1]]):
		if floor_name == "light":
			_light_floor()
		await _scene(floor_name)
	quit()

func _scene(floor_name: String) -> void:
	await _reset()
	await _frames(30)
	await _shot(floor_name + "_1_beside")
	var a: Node3D = _room.spawn(Room.GRUNT, O + Vector3(1.0, 0.0, -3.5), true)
	_room.spawn(Room.GRUNT, O + Vector3(-1.8, 0.0, -4.2), true)
	_room.spawn(Room.ELITE, O + Vector3(-2.6, 0.0, -1.6), true)
	await _frames(20)
	_tap(KEY_U)
	await _frames(14)
	await _shot(floor_name + "_2_warn")
	await _frames(45)
	await _shot(floor_name + "_3_still")
	_key(KEY_Q, true)
	await _frames(6)
	await _shot(floor_name + "_4_selected")
	var far: Node3D = _room.spawn(Room.GRUNT, O + Vector3(-6.0, 0.0, -4.0), true)
	_room.place(O + Vector3(-3.0, 0.0, -0.5), far.global_position - (O + Vector3(-3.0, 0.0, -0.5)))
	_key(KEY_Q, false)
	await _frames(3)
	_key(KEY_Q, true)
	await _frames(10)
	_tap(KEY_U)
	await _frames(5)
	await _shot(floor_name + "_5_pull")
	await _frames(10)
	await _shot(floor_name + "_6_pulled")
	await _frames(200)
	await _shot(floor_name + "_7_recharge")
	_tap(KEY_U)
	await _frames(6)
	await _shot(floor_name + "_8_not_ready")
	# A refusal: the elite inside a zone.
	await _reset()
	var elite: Node3D = _room.spawn(Room.ELITE, O + Vector3(0.0, 0.0, -3.0), true)
	await _frames(20)
	_key(KEY_Q, true)
	_tap(KEY_U)
	await _frames(40)
	_tap(KEY_U)
	await _frames(8)
	await _shot(floor_name + "_9_refused")
	# The offer.
	for i in 300:
		if _she._zone_spent():
			break
		await physics_frame
	await _reset(false)
	_room.player.health = 60.0
	var souls: AshSoulDirector = _room.arena.souls
	for spot: Vector3 in [O + Vector3(3.5, 0.0, -1.0), O + Vector3(2.0, 0.0, -3.0), O + Vector3(-3.0, 0.0, -2.5)]:
		souls.rules.spawn(spot, 1, souls.tick)
	await _frames(5)
	var absorb := KEY_NONE
	for event: InputEvent in InputMap.action_get_events(&"absorb_souls"):
		if event is InputEventKey:
			absorb = (event as InputEventKey).physical_keycode
	_key(absorb, true)
	await _frames(28)
	await _shot(floor_name + "_10_offering")
	await _frames(20)
	await _shot(floor_name + "_11_offered")
	_key(absorb, false)
	await _frames(30)
	_she.shoot_at(O + Vector3(3.0, 3.5, -4.0))
	await _frames(17)
	await _shot(floor_name + "_12_arrow")
	await _frames(40)

func _reset(her := true) -> void:
	_key(KEY_Q, false)
	_room.sweep()
	_room.arena.souls.rules.souls.clear()
	_room.player.reset_player()
	_room.arena.director.reset()
	_room.place(O, Vector3.FORWARD)
	if her:
		_she.clear()
	await _frames(40)

func _light_floor() -> void:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.68, 0.6)
	mat.roughness = 0.95
	mesh.material_override = mat
	mesh.position.y = 0.008
	_room.arena.add_child(mesh)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_room.player.collector.accept_input_event(event)

func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
