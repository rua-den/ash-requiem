extends SceneTree

# Windowed capture for the character art pass: every class in its default skin in the arena lighting.
#   godot --path . --resolution 1600x900 --script res://tests/tools/capture/character_art_capture.gd -- <out_dir> <tag> [classes]
# Writes, per class: <tag>_<class>_close.png (front + back, close-up), <tag>_<class>_game.png (arena game camera,
# native pixels, cropped around the player at its resting spot and again while running) and <tag>_close_sheet.png /
# <tag>_game_sheet.png with all classes side by side. `classes` is an optional comma list (default: all); `size`
# (default 2.5) is the close-up ortho size in metres and `yaw` an extra close-up yaw in degrees (zoomed inspections).
# Uses a throwaway config path, never the real user:// settings.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
const CLOSE_CELL := Vector2i(520, 740)
const GAME_CELL := Vector2i(200, 220) # native pixels; sheets show them at GAME_ZOOM x
const GAME_ZOOM := 2
const CLOSE_SIZE := 2.5

var _out := "user://"
var _tag := "shot"
var _arena: Node
var _cam: Camera3D
var _game_cam: Camera3D

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var shot := root.get_viewport().get_texture().get_image()
	shot.convert(Image.FORMAT_RGBA8)
	return shot

func _aim(center: Vector3, size: float, yaw_deg: float) -> void:
	var b := Basis.from_euler(Vector3(-deg_to_rad(12.0), deg_to_rad(yaw_deg), 0.0))
	_cam.size = size
	_cam.global_transform = Transform3D(b, center + b.z * 20.0)
	_cam.make_current()

func _crop(shot: Image, camera: Camera3D, world: Vector3, cell: Vector2i, lift_px := 0) -> Image:
	var win := shot.get_size()
	var at := camera.unproject_position(world) * (Vector2(win) / root.get_visible_rect().size)
	var rect := Rect2i(clampi(int(at.x) - cell.x / 2, 0, win.x - cell.x), clampi(int(at.y) - cell.y / 2 - lift_px, 0, win.y - cell.y), cell.x, cell.y)
	return shot.get_region(rect)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	_tag = args[1] if args.size() > 1 else "shot"
	var wanted: PackedStringArray = args[2].split(",") if args.size() > 2 and args[2] != "all" else PackedStringArray()
	var close_size := float(args[3]) if args.size() > 3 else CLOSE_SIZE
	var extra_yaw := float(args[4]) if args.size() > 4 else 0.0
	CharacterRegistry.config_path = "user://character_art_capture.cfg"
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	_arena = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(_arena)
	_arena.ready_ok = false
	await _frames(8)
	var player: Node = _arena.player
	_game_cam = root.get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.near = 0.05
	_cam.far = 200.0
	_arena.add_child(_cam)
	var ids: Array = []
	for id in CharacterRegistry.ids():
		if wanted.is_empty() or wanted.has(String(id)):
			ids.append(id)
	var close_sheet := Image.create(CLOSE_CELL.x * ids.size(), CLOSE_CELL.y * 2, false, Image.FORMAT_RGBA8)
	close_sheet.fill(Color(0.05, 0.045, 0.055))
	var game_sheet := Image.create(GAME_CELL.x * GAME_ZOOM * ids.size(), GAME_CELL.y * GAME_ZOOM * 2, false, Image.FORMAT_RGBA8)
	game_sheet.fill(Color(0.05, 0.045, 0.055))
	for col in ids.size():
		var def := CharacterRegistry.get_def(ids[col])
		CharacterRegistry.apply_to(player, def.id)
		await _frames(12)
		var motor := player.get_node("Motor") as Node3D
		var face: Vector3 = motor.facing if motor.get("facing") is Vector3 else Vector3.FORWARD
		var front_yaw := rad_to_deg(atan2(face.x, face.z)) + 20.0
		var pair := Image.create(CLOSE_CELL.x * 2, CLOSE_CELL.y, false, Image.FORMAT_RGBA8)
		for row in 2:
			_aim(motor.global_position, close_size, front_yaw + extra_yaw + 180.0 * row)
			await _frames(4)
			var shot := await _grab()
			var cell := _crop(shot, _cam, motor.global_position + Vector3(0, 0.8, 0), CLOSE_CELL)
			pair.blit_rect(cell, Rect2i(Vector2i.ZERO, CLOSE_CELL), Vector2i(row * CLOSE_CELL.x, 0))
			close_sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, CLOSE_CELL), Vector2i(col * CLOSE_CELL.x, row * CLOSE_CELL.y))
		pair.save_png("%s/%s_%s_close.png" % [_out, _tag, def.id])
		# Game camera: the arena's own camera at its normal zoom.
		_game_cam.make_current()
		await _frames(6)
		var game_pair := Image.create(GAME_CELL.x * GAME_ZOOM * 2, GAME_CELL.y * GAME_ZOOM, false, Image.FORMAT_RGBA8)
		for state in 2:
			if state == 1:
				Input.action_press("move_up")
				await _frames(30)
			var shot2 := await _grab()
			var cell2 := _crop(shot2, _game_cam, motor.global_position + Vector3(0, 0.9, 0), GAME_CELL)
			cell2.resize(GAME_CELL.x * GAME_ZOOM, GAME_CELL.y * GAME_ZOOM, Image.INTERPOLATE_LANCZOS)
			var zoomed := Rect2i(Vector2i.ZERO, cell2.get_size())
			game_pair.blit_rect(cell2, zoomed, Vector2i(state * zoomed.size.x, 0))
			game_sheet.blit_rect(cell2, zoomed, Vector2i(col * zoomed.size.x, state * zoomed.size.y))
		Input.action_release("move_up")
		await _frames(20)
		game_pair.save_png("%s/%s_%s_game.png" % [_out, _tag, def.id])
		print("CAPTURED ", def.id)
	close_sheet.save_png("%s/%s_close_sheet.png" % [_out, _tag])
	game_sheet.save_png("%s/%s_game_sheet.png" % [_out, _tag])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CharacterRegistry.config_path))
	print("SAVED sheets")
	quit(0)
