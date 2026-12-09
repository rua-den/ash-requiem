extends SceneTree

# Windowed capture of walk cycles (player, grunt, elite) from the game's 45 deg yaw / 52 deg pitch
# orthographic camera. Writes contact sheets of 6 frames (0.1 s apart) per subject.
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/anim_capture.gd -- <out_dir> [ortho_size]

const KEY_W := 87
const GRUNT := preload("res://game/enemy/grunt.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")
const FRAMES := 6
const STEP := 6          # physics frames between captures
const CELL := Vector2i(480, 480)

class FakePlayer extends Node3D:
	var motor := Node3D.new()
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func receive_enemy_attack(_p: Dictionary) -> String:
		return "hit"
	func is_dead() -> bool:
		return false

var _out := ""
var _ortho := 4.0
var _cam: Camera3D
var _player: Node3D

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

func _sheet(name: String, subject: Node3D, height: float) -> void:
	var sheet := Image.create(CELL.x * 3, CELL.y * 2, false, Image.FORMAT_RGBA8)
	for i in FRAMES:
		await _frames(STEP)
		var focus := subject.global_position + Vector3(0, height, 0)
		var dir := Vector3(sin(deg_to_rad(45.0)) * cos(deg_to_rad(52.0)), sin(deg_to_rad(52.0)), cos(deg_to_rad(45.0)) * cos(deg_to_rad(52.0)))
		_cam.global_position = focus + dir * 30.0
		await process_frame
		await process_frame
		var img := get_root().get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var c := Vector2i(img.get_width() / 2, img.get_height() / 2)
		var crop := img.get_region(Rect2i(c - CELL / 2, CELL))
		sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, CELL), Vector2i((i % 3) * CELL.x, (i / 3) * CELL.y))
	sheet.save_png("%s/anim_%s.png" % [_out, name])
	print("saved ", name)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	_ortho = float(args[1]) if args.size() > 1 else 4.0
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.2, 0.22, 0.3)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.62, 0.7)
	e.ambient_light_energy = 0.6
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	world.add_child(sun)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	shape.shape = box
	floor_body.add_child(shape)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	floor_mesh.mesh = pm
	floor_mesh.position = Vector3(0, 0.5, 0)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.32, 0.3, 0.28)
	floor_mesh.material_override = fm
	floor_body.add_child(floor_mesh)
	floor_body.position = Vector3(0, -0.5, 0)
	world.add_child(floor_body)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = _ortho
	_cam.far = 200.0
	_cam.rotation = Vector3(-deg_to_rad(52.0), deg_to_rad(45.0), 0.0)
	world.add_child(_cam)
	_cam.current = true

	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	world.add_child(_player)
	await _frames(30)
	_key(KEY_W, true)
	await _frames(40)
	await _sheet("player", _player.get_node("Motor"), 0.2)
	_key(KEY_W, false)
	await _frames(30)
	await _sheet("player_idle", _player.get_node("Motor"), 0.2)
	_player.queue_free()
	await _frames(2)

	for kind in ["grunt", "elite"]:
		var fake := FakePlayer.new()
		world.add_child(fake)
		var director := AshGruntDirector.new()
		world.add_child(director)
		var en: AshGrunt = (GRUNT if kind == "grunt" else ELITE).instantiate()
		world.add_child(en)
		en.global_position = Vector3(30, 0, 30)
		fake.motor.global_position = Vector3(-30, 0, -30)
		en.setup(fake, director, 900, 80.0)
		await _frames(40)
		await _sheet(kind, en, 1.0)
		en.queue_free()
		fake.queue_free()
		director.queue_free()
		await _frames(2)
	quit(0)
