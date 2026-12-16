extends SceneTree

# Windowed capture of the Warden (Quaternius Superhero body) in the arena: idle, light attack frames, guard, bow draw.
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/warden_capture.gd -- <out_dir>

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
const KEY_J := 74
const KEY_L := 76
const KEY_TAB := 4194306

var _out := "user://"
var _arena: Node
var _cam: Camera3D

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _save(file: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, file])
	print("SAVED ", file)

func _aim(center: Vector3, size: float, yaw_deg: float) -> void:
	var b := Basis.from_euler(Vector3(-deg_to_rad(18.0), deg_to_rad(yaw_deg), 0.0))
	_cam.size = size
	_cam.global_transform = Transform3D(b, center + b.z * 20.0)
	_cam.make_current()

func _key(player: Node, code: int, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.keycode = code as Key
	e.pressed = pressed
	player.collector.accept_input_event(e)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	CharacterRegistry.config_path = "user://warden_capture.cfg"
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	_arena = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(_arena)
	_arena.ready_ok = false
	await _frames(8)
	var player: Node = _arena.player
	player.set_loadout(WeaponRegistry.build_loadout([&"katana", &"bow"]))
	await _frames(4)
	# This is an archive preview, not a playable roster entry.
	var warden := load("res://game/characters/data/warden.tres") as CharacterDef
	var original_skin := load("res://game/characters/skins/data/warden_watch.tres") as SkinDef
	CharacterRegistry.apply_visual(player, warden, original_skin)
	await _frames(10)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.near = 0.05
	_cam.far = 200.0
	_arena.add_child(_cam)
	var motor := player.get_node("Motor") as Node3D
	var c := motor.global_position + Vector3(0, 0.0, 0)
	_aim(c, 3.2, 35.0)
	await _frames(6)
	await _save("warden_idle_front")
	_aim(c, 3.2, 215.0)
	await _frames(2)
	await _save("warden_idle_back")
	_aim(c, 3.2, 90.0)
	await _frames(2)
	_key(player, KEY_J, true)
	_key(player, KEY_J, false)
	for i in 4:
		await _frames(5)
		await _save("warden_attack_%d" % i)
	await _frames(60)
	_key(player, KEY_L, true)
	await _frames(14)
	await _save("warden_guard")
	_key(player, KEY_L, false)
	await _frames(20)
	_key(player, KEY_TAB, true)
	_key(player, KEY_TAB, false)
	await _frames(20)
	_key(player, KEY_J, true)
	await _frames(40)
	await _save("warden_bow_draw")
	quit(0)
