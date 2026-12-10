extends SceneTree

# Windowed render of the gothic main-menu background (not run by the smokes).
#   godot --path . --resolution 1920x1080 --script res://tests/tools/capture/menu_background_capture.gd -- [out] [yaw_deg] [x] [y] [z]
# Low camera under the ruined gate, burning skyline and moon behind, a hooded figure silhouetted.
# Default output is game/ui/art/ash_menu_background.webp (lossy, quality 0.85); a .png path saves PNG.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
const OUT_DEFAULT := "res://game/ui/art/ash_menu_background.webp"

var _arena: Node

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else OUT_DEFAULT
	AshEnvQuality.forced_level = AshEnvQuality.HIGH
	CharacterRegistry.config_path = "user://menu_background_capture.cfg"
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_arena = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(_arena)
	_arena.ready_ok = false
	await _frames(8)
	for c in _arena.get_children():
		if (c is CanvasLayer or c is Control) and c.name != "SkyBackdrop":
			c.visible = false
	var player: Node = _arena.player
	CharacterRegistry.apply_to(player, &"kagari")
	player.reset_player()
	var motor := player.get_node("Motor") as Node3D
	motor.global_position = Vector3(3.2, 0.0, -11.0)
	motor.rotation.y = deg_to_rad(float(args[1])) if args.size() > 1 else PI * 0.85
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.far = 200.0
	_arena.add_child(cam)
	cam.make_current()
	var pos := Vector3(-0.2, 0.3, -2.0)
	if args.size() > 4:
		pos = Vector3(float(args[2]), float(args[3]), float(args[4]))
	cam.look_at_from_position(pos, Vector3(1.5, 4.6, -16.0))
	await _frames(240)
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	print("SIZE ", img.get_size())
	if out.ends_with(".png"):
		img.save_png(out)
	else:
		img.save_webp(ProjectSettings.globalize_path(out), false, 0.85)
	print("SAVED ", out)
	quit(0)
