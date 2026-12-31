extends "res://tests/playtest/support/smoke_base.gd"
## Contact sheets of the heavies and their chains through the real arena camera, one sheet per weapon and input
## string. A frame with an open hit window has a red border, so the swing and its trail can be read against the hit.
## Needs a real renderer (not headless):
##   godot --path . --fixed-fps 60 --resolution 1280x720 --script res://tests/tools/capture/heavy_chain_capture.gd -- <out_dir> [weapon]
## Tokens: K heavy, J light, D dodge (a J right after it is the dash attack). Each next token is pressed two ticks
## after the previous move starts and waits in the input buffer for its window.

const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const WEAPONS: Array[StringName] = [&"katana", &"gauntlets", &"twin_blades", &"chain_whip", &"bow"]
const STRINGS := ["K J", "J K J", "J J K", "J J J K", "D J J"]
## The crop around the fighter in the captured picture, shown twice the size.
const CROP := Vector2i(220, 180)
const CELL := Vector2i(440, 360)
const COLUMNS := 6
const EVERY := 3

var _player: Node3D

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	DirAccess.make_dir_recursive_absolute(out)
	IsolatedUserConfig.begin("heavy_chain_capture")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	var arena := ARENA.instantiate() as Node3D
	root.add_child(arena)
	current_scene = arena
	arena.set_physics_process(false)  # no waves
	_player = arena.player
	input_target = _player
	await _frames(30)
	var home: Vector3 = _player.motor.global_position
	var ahead: Vector3 = _player.camera_right
	var director := AshGruntDirector.new()
	root.add_child(director)
	for id: StringName in WEAPONS:
		if args.size() > 1 and String(id) != args[1]:
			continue
		for text: String in STRINGS:
			_player.reset_player()
			_player.set_loadout(WeaponRegistry.build_loadout([id]))
			_player.motor.global_position = home
			_player.motor.velocity = Vector3.ZERO
			_player.motor.facing = ahead
			await _frames(40)
			var grunt: Node3D = GRUNT.instantiate()
			root.add_child(grunt)
			grunt.global_position = home * Vector3(1, 0, 1) + ahead * 2.2
			grunt.setup(_player, director, 700, 5000.0)
			grunt.set_physics_process(false)
			_player.set_target_candidates([grunt])
			await _frames(4)
			await _string(out, id, text)
			grunt.queue_free()
			await _frames(30)
	IsolatedUserConfig.end()
	quit(0)

func _press(token: String) -> void:
	_tap(InputSettings.current_key("dodge") if token == "D" else (KEY_J if token == "J" else KEY_K))

func _string(out: String, id: StringName, text: String) -> void:
	var tokens := text.split(" ")
	var runner: ActionRunner = _player.action_runner
	var frames: Array[Image] = []
	var next := 1
	var seen := runner.instance_id
	var since := -1
	var idle := 0
	var line: Array[String] = []
	_press(tokens[0])
	if tokens[0] == "D":
		await _frames(4)
		_press(tokens[1])
		next = 2
	for tick in 420:
		await physics_frame
		runner = _player.action_runner
		if runner.instance_id != seen and runner.current_action != null:
			seen = runner.instance_id
			since = 0
			line.append("%d:%s@%d" % [frames.size(), runner.current_action_id, tick])
		elif since >= 0:
			since += 1
		if next < tokens.size() and since == 2:
			_press(tokens[next])
			next += 1
			since = 3
		idle = idle + 1 if runner.current_action == null else 0
		if tick % EVERY == 0:
			await RenderingServer.frame_post_draw
			frames.append(_crop(runner))
		if idle > 9:
			break
	var rows := ceili(float(frames.size()) / COLUMNS)
	var sheet := Image.create(CELL.x * COLUMNS, CELL.y * maxi(rows, 1), false, Image.FORMAT_RGBA8)
	for i in frames.size():
		sheet.blit_rect(frames[i], Rect2i(Vector2i.ZERO, CELL), Vector2i((i % COLUMNS) * CELL.x, (i / COLUMNS) * CELL.y))
	var name := "%s_%s" % [id, text.replace(" ", "")]
	sheet.save_png("%s/%s.png" % [out, name])
	print("SHEET %s frames=%d %s" % [name, frames.size(), " ".join(line)])

func _crop(runner: ActionRunner) -> Image:
	var image := root.get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	var camera := root.get_viewport().get_camera_3d()
	var scale := Vector2(image.get_size()) / root.get_viewport().get_visible_rect().size
	var at := Vector2i(camera.unproject_position(_player.motor.global_position) * scale)
	var cell := image.get_region(Rect2i(at - CROP / 2, CROP))
	cell.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	var action := runner.current_action
	if action != null:
		var elapsed := float(runner.elapsed_ticks) / 60.0
		for window in action.hit_windows:
			if elapsed >= window.x - 0.0001 and elapsed < window.y:
				for edge: Rect2i in [Rect2i(0, 0, CELL.x, 5), Rect2i(0, CELL.y - 5, CELL.x, 5), Rect2i(0, 0, 5, CELL.y), Rect2i(CELL.x - 5, 0, 5, CELL.y)]:
					cell.fill_rect(edge, Color.RED)
	return cell
