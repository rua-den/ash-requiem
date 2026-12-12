extends SceneTree

# Windowed capture for the character art pass: every class in its default skin in the arena lighting.
#   godot --path . --resolution 1600x900 --script res://tests/tools/capture/character_art_capture.gd -- <out_dir> <tag> [classes]
# Writes, per class: <tag>_<class>_close.png (front + back, close-up), <tag>_<class>_game.png (arena game camera,
# native pixels, cropped around the player at its resting spot and again while running) and <tag>_close_sheet.png /
# <tag>_game_sheet.png with all classes side by side. `classes` is an optional comma list (default: all); `size`
# (default 2.5) is the close-up ortho size in metres and `yaw` an extra close-up yaw in degrees (zoomed inspections).
# A sixth argument `cycle` writes <tag>_<class>_cycle.png: six frames of the run cycle from the side (top), the
# rear three-quarter (middle) and the front three-quarter (bottom), tracking the hero. A sixth argument `poses` instead writes <tag>_<class>_poses.png: side and rear close-ups of the hero running,
# mid light attack and mid dodge (cloth/tabard clipping check), plus the real game camera on the same moments.
# A sixth argument `states` writes <tag>_<class>_states_{side,rear}_{a,b}.png: one row per state (a: idle, run, light
# attack, heavy; b: dodge, guard, jump/land, hit), STATE_FRAMES frames each (cloth check).
# A sixth argument `strips` writes <tag>_<class>_strip_<scenario>.png: eight frames across a state transition (run to attack,
# attack to idle, jump to land, guard in/out, hit, turn) from the side, game time slowed so each frame is exactly `STEP` physics
# ticks apart. `CAPTURE_STRIPS` is an optional comma list of scenarios and `CAPTURE_STEP` the ticks between frames (default 3).
# Uses a throwaway config path, never the real user:// settings.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
const CLOSE_CELL := Vector2i(520, 740)
const GAME_CELL := Vector2i(200, 220) # native pixels; sheets show them at GAME_ZOOM x
const GAME_ZOOM := 2
const CLOSE_SIZE := 2.5
const POSE_CELL := Vector2i(420, 600)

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

## Presses/releases `action` through the player's own input collector (it reads key events, not the Input singleton).
func _key(action: String, pressed: bool) -> void:
	var player: Node = _arena.player
	var code := KEY_J
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			code = (e as InputEventKey).physical_keycode
			break
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	player.collector.accept_input_event(ev)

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
	var pose_mode := args.size() > 5 and args[5] == "poses"
	var cycle_mode := args.size() > 5 and args[5] == "cycle"
	var states_mode := args.size() > 5 and args[5] == "states"
	var strips_mode := args.size() > 5 and args[5] == "strips"
	var aim_lift := float(OS.get_environment("CAPTURE_AIM")) if OS.get_environment("CAPTURE_AIM") != "" else 0.0 # close-up camera lift (m): head shots
	var focus_y := float(OS.get_environment("CAPTURE_Y")) if OS.get_environment("CAPTURE_Y") != "" else 0.8 # close-up centre height (m)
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
	if cycle_mode:
		for id in ids:
			await _capture_cycle(player, id, close_size if args.size() > 3 else 3.6, extra_yaw)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CharacterRegistry.config_path))
		print("SAVED cycle")
		quit(0)
		return
	if states_mode:
		for id in ids:
			await _capture_states(player, id, close_size if args.size() > 3 else 6.2, extra_yaw)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CharacterRegistry.config_path))
		print("SAVED states")
		quit(0)
		return
	if strips_mode:
		var wanted_strips := OS.get_environment("CAPTURE_STRIPS").split(",") if OS.get_environment("CAPTURE_STRIPS") != "" else PackedStringArray(STRIP_SCENARIOS.keys())
		for id in ids:
			for scenario in wanted_strips:
				await _capture_strip(player, id, scenario, close_size if args.size() > 3 else 3.0)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CharacterRegistry.config_path))
		print("SAVED strips")
		quit(0)
		return
	if pose_mode:
		for id in ids:
			await _capture_poses(player, id, close_size if args.size() > 3 else 3.3, extra_yaw)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CharacterRegistry.config_path))
		print("SAVED poses")
		quit(0)
		return
	var close_sheet := Image.create(CLOSE_CELL.x * ids.size(), CLOSE_CELL.y * 2, false, Image.FORMAT_RGBA8)
	close_sheet.fill(Color(0.05, 0.045, 0.055))
	var game_sheet := Image.create(GAME_CELL.x * GAME_ZOOM * ids.size(), GAME_CELL.y * GAME_ZOOM * 2, false, Image.FORMAT_RGBA8)
	game_sheet.fill(Color(0.05, 0.045, 0.055))
	var home: Vector3 = (player.get_node("Motor") as Node3D).global_position
	for col in ids.size():
		var def := CharacterRegistry.get_def(ids[col])
		CharacterRegistry.apply_to(player, def.id)
		await _frames(12)
		var motor := player.get_node("Motor") as Node3D
		motor.global_position = home # the previous class ran away from its resting spot
		await _frames(30) # the camera rig follows the teleport; wait until it settles
		var face: Vector3 = motor.facing if motor.get("facing") is Vector3 else Vector3.FORWARD
		var front_yaw := rad_to_deg(atan2(face.x, face.z)) + 20.0
		var pair := Image.create(CLOSE_CELL.x * 2, CLOSE_CELL.y, false, Image.FORMAT_RGBA8)
		var hidden := _hide_props(player)
		for row in 2:
			_aim(motor.global_position + Vector3(0, aim_lift, 0), close_size, front_yaw + extra_yaw + 180.0 * row)
			await _frames(4)
			var shot := await _grab()
			var cell := _crop(shot, _cam, motor.global_position + Vector3(0, focus_y, 0), CLOSE_CELL)
			pair.blit_rect(cell, Rect2i(Vector2i.ZERO, CLOSE_CELL), Vector2i(row * CLOSE_CELL.x, 0))
			close_sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, CLOSE_CELL), Vector2i(col * CLOSE_CELL.x, row * CLOSE_CELL.y))
		for node in hidden:
			node.visible = true
		pair.save_png("%s/%s_%s_close.png" % [_out, _tag, def.id])
		# Game camera: the arena's own camera at its normal zoom.
		_game_cam.make_current()
		await _frames(6)
		var game_pair := Image.create(GAME_CELL.x * GAME_ZOOM * 2, GAME_CELL.y * GAME_ZOOM, false, Image.FORMAT_RGBA8)
		for state in 2:
			if state == 1:
				_key("move_up", true)
				await _frames(30)
			var shot2 := await _grab()
			var cell2 := _crop(shot2, _game_cam, motor.global_position + Vector3(0, 0.9, 0), GAME_CELL)
			cell2.resize(GAME_CELL.x * GAME_ZOOM, GAME_CELL.y * GAME_ZOOM, Image.INTERPOLATE_LANCZOS)
			var zoomed := Rect2i(Vector2i.ZERO, cell2.get_size())
			game_pair.blit_rect(cell2, zoomed, Vector2i(state * zoomed.size.x, 0))
			game_sheet.blit_rect(cell2, zoomed, Vector2i(col * zoomed.size.x, state * zoomed.size.y))
		_key("move_up", false)
		await _frames(20)
		game_pair.save_png("%s/%s_%s_game.png" % [_out, _tag, def.id])
		print("CAPTURED ", def.id)
	close_sheet.save_png("%s/%s_close_sheet.png" % [_out, _tag])
	game_sheet.save_png("%s/%s_game_sheet.png" % [_out, _tag])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CharacterRegistry.config_path))
	print("SAVED sheets")
	quit(0)

## Moments of the pose sheet: label, action to press, frames to wait after pressing, direction held while it plays.
const POSES := [
	["run_a", "", 28, "move_up"],
	["run_b", "", 5, "move_up"],
	["attack", "attack", 7, ""],
	["dodge", "dodge", 6, "move_right"],
]

func _capture_poses(player: Node, id: StringName, size: float, extra_yaw: float) -> void:
	CharacterRegistry.apply_to(player, id)
	await _frames(12)
	var motor := player.get_node("Motor") as Node3D
	var sheet := Image.create(POSE_CELL.x * POSES.size(), POSE_CELL.y * 3, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.05, 0.045, 0.055))
	for col in POSES.size():
		var pose: Array = POSES[col]
		var move_action: String = pose[3]
		if col == 0 or col == 2 or col == 3:
			for action in ["move_up", "move_right", "attack", "dodge"]:
				_key(action, false)
			await _frames(40)
			# Back to open floor near the middle so the run never ends against a wall or prop.
			motor.global_position = Vector3(0.0, 0.1, 5.0) if col == 0 else Vector3(0.0, 0.1, 1.0)
			await _frames(6)
		if move_action != "":
			_key(move_action, true)
		if pose[1] != "":
			_key(pose[1], true)
			await _frames(2)
			_key(pose[1], false)
		await _frames(int(pose[2]))
		var face: Vector3 = motor.facing if motor.get("facing") is Vector3 else Vector3.FORWARD
		var yaw := rad_to_deg(atan2(face.x, face.z))
		var hidden := _hide_props(player)
		for row in 2:
			_aim(motor.global_position, size, yaw + (90.0 if row == 0 else 160.0) + extra_yaw)
			var shot := await _grab()
			var cell := _crop(shot, _cam, motor.global_position + Vector3(0, 0.95, 0), POSE_CELL)
			sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, POSE_CELL), Vector2i(col * POSE_CELL.x, row * POSE_CELL.y))
		for node in hidden:
			node.visible = true
		_game_cam.make_current()
		var game_shot := await _grab()
		var game_cell := _crop(game_shot, _game_cam, motor.global_position + Vector3(0, 0.9, 0), Vector2i(150, 170))
		game_cell.resize(POSE_CELL.x, int(POSE_CELL.x * 170.0 / 150.0), Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(game_cell, Rect2i(Vector2i.ZERO, Vector2i(POSE_CELL.x, mini(game_cell.get_height(), POSE_CELL.y))), Vector2i(col * POSE_CELL.x, POSE_CELL.y * 2))
	for action in ["move_up", "move_right", "attack", "dodge"]:
		_key(action, false)
	await _frames(30)
	sheet.save_png("%s/%s_%s_poses.png" % [_out, _tag, id])
	print("POSES ", id)

## Hides the tall arena props (pillars, boundary walls) that would stand between the close-up camera and the hero.
func _hide_props(player: Node) -> Array[MeshInstance3D]:
	var hidden: Array[MeshInstance3D] = []
	for node in _arena.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.visible or player.is_ancestor_of(mesh):
			continue
		var box := mesh.global_transform * mesh.mesh.get_aabb()
		var near_floor := box.end.y <= 0.9 and box.size.x < 12.0 and absf(box.get_center().x) < 9.5 and absf(box.get_center().z) < 9.5
		if (box.end.y > 0.9 and box.size.y > 0.9 or not near_floor and box.size.x < 12.0) and box.size.y > 0.15:
			mesh.visible = false
			hidden.append(mesh)
	if OS.get_environment("CAPTURE_DEBUG") != "":
		for node in _arena.find_children("*", "GeometryInstance3D", true, false):
			var geo := node as GeometryInstance3D
			if geo.visible and not player.is_ancestor_of(geo) and not hidden.has(geo):
				print("  kept ", geo.get_class(), " ", geo.get_path(), " ", geo.global_transform * geo.get_aabb())
	return hidden

const CYCLE_FRAMES := 6
const CYCLE_STEP := 5 # physics frames between cycle shots
const CYCLE_CELL := Vector2i(300, 560)

func _capture_cycle(player: Node, id: StringName, size: float, extra_yaw: float) -> void:
	CharacterRegistry.apply_to(player, id)
	await _frames(12)
	var motor := player.get_node("Motor") as Node3D
	for action in ["move_up", "move_right", "attack", "dodge"]:
		_key(action, false)
	await _frames(30)
	motor.global_position = Vector3(0.0, 0.1, 6.0)
	await _frames(30)
	var sheet := Image.create(CYCLE_CELL.x * CYCLE_FRAMES, CYCLE_CELL.y * 3, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.05, 0.045, 0.055))
	_key("move_up", true)
	await _frames(20)
	var hidden := _hide_props(player)
	for col in CYCLE_FRAMES:
		var face: Vector3 = motor.facing if motor.get("facing") is Vector3 else Vector3.FORWARD
		var yaw := rad_to_deg(atan2(face.x, face.z))
		for row in 3:
			_aim(motor.global_position, size, yaw + [90.0, 150.0, -35.0][row] + extra_yaw)
			var shot := await _grab()
			var cell := _crop(shot, _cam, motor.global_position + Vector3(0, 0.62, 0), CYCLE_CELL)
			sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, CYCLE_CELL), Vector2i(col * CYCLE_CELL.x, row * CYCLE_CELL.y))
		await _frames(CYCLE_STEP)
	for node in hidden:
		node.visible = true
	_key("move_up", false)
	await _frames(30)
	sheet.save_png("%s/%s_%s_cycle.png" % [_out, _tag, id])
	print("CYCLE ", id)

const STATE_FRAMES := 6
const STATE_CELL := Vector2i(300, 540) # ~2.1 m tall at the default size (width-keyed ortho: ~258 px per metre)
## Rows of the states sheet: label, held direction, tapped action ("" none, "hit" = enemy strike from the front,
## "guard" = held), frames waited after the tap before the first shot, physics frames between shots.
const STATES := [
	["idle", "", "", 0, 8],
	["run", "move_up", "", 24, 5],
	["attack", "", "attack", 1, 4],
	["heavy", "", "heavy_attack", 1, 6],
	["dodge", "move_right", "dodge", 1, 3],
	["guard", "", "guard", 2, 6],
	["jump", "", "jump", 1, 7],
	["hit", "", "hit", 1, 4],
]

func _capture_states(player: Node, id: StringName, size: float, extra_yaw: float) -> void:
	CharacterRegistry.apply_to(player, id)
	await _frames(12)
	var motor := player.get_node("Motor") as Node3D
	var sheets: Array[Image] = []
	for view in 2:
		var sheet := Image.create(STATE_CELL.x * STATE_FRAMES, STATE_CELL.y * STATES.size(), false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.05, 0.045, 0.055))
		sheets.append(sheet)
	var hidden := _hide_props(player)
	for row in STATES.size():
		var state: Array = STATES[row]
		for action in ["move_up", "move_right", "attack", "dodge", "guard", "heavy_attack", "jump"]:
			_key(action, false)
		await _frames(50)
		motor.global_position = Vector3(0.0, 0.1, 3.0)
		await _frames(30)
		if String(state[1]) != "":
			_key(String(state[1]), true)
			if String(state[0]) == "run":
				await _frames(int(state[3]))
		var tap := String(state[2])
		if tap == "hit":
			var face: Vector3 = motor.facing if motor.get("facing") is Vector3 else Vector3.FORWARD
			player.receive_enemy_attack({"damage": 1.0, "attacker_position": motor.global_position + face * 2.0, "attacker_id": 1})
		elif tap == "guard":
			_key("guard", true)
		elif tap != "":
			_key(tap, true)
			await _frames(2)
			_key(tap, false)
		if tap != "" and String(state[0]) != "run":
			await _frames(int(state[3]))
		for col in STATE_FRAMES:
			var face2: Vector3 = motor.facing if motor.get("facing") is Vector3 else Vector3.FORWARD
			var yaw := rad_to_deg(atan2(face2.x, face2.z))
			for view in 2:
				_aim(motor.global_position, size, yaw + (90.0 if view == 0 else 150.0) + extra_yaw)
				var shot := await _grab()
				var cell := _crop(shot, _cam, motor.global_position + Vector3(0, 0.95, 0), STATE_CELL)
				sheets[view].blit_rect(cell, Rect2i(Vector2i.ZERO, STATE_CELL), Vector2i(col * STATE_CELL.x, row * STATE_CELL.y))
			await _frames(int(state[4]))
	for node in hidden:
		if is_instance_valid(node):
			node.visible = true
	for action in ["move_up", "move_right", "attack", "dodge", "guard", "heavy_attack", "jump"]:
		_key(action, false)
	await _frames(30)
	var half := STATES.size() / 2
	for view in 2:
		for part in 2:
			var piece := sheets[view].get_region(Rect2i(0, part * half * STATE_CELL.y, STATE_CELL.x * STATE_FRAMES, half * STATE_CELL.y))
			piece.save_png("%s/%s_%s_states_%s_%s.png" % [_out, _tag, id, "side" if view == 0 else "rear", "a" if part == 0 else "b"])
	print("STATES ", id)

const STRIP_FRAMES := 8
const STRIP_CELL := Vector2i(330, 680)
const STRIP_SLOW := 0.12
## Scenario -> [held keys before the trigger, frames of lead-in, action pressed at the trigger, ticks to skip after it].
const STRIP_SCENARIOS := {
	"run_attack": [["move_up"], 40, "attack", 0],
	"attack_idle": [[], 20, "attack", 16],
	"jump_land": [[], 20, "jump", 6],
	"guard": [[], 20, "guard", 0],
	"dodge": [["move_right"], 30, "dodge", 0],
	"hit": [[], 20, "", 0],
	"turn": [["move_up"], 40, "", 0],
}

func _capture_strip(player: Node, id: StringName, scenario: String, size: float) -> void:
	if not STRIP_SCENARIOS.has(scenario):
		return
	var spec: Array = STRIP_SCENARIOS[scenario]
	var step := int(OS.get_environment("CAPTURE_STEP")) if OS.get_environment("CAPTURE_STEP") != "" else 3
	player.set_loadout(WeaponRegistry.build_loadout([&"katana", &"gauntlets"]))
	CharacterRegistry.apply_to(player, id)
	await _frames(12)
	var motor := player.get_node("Motor") as Node3D
	for action in ["move_up", "move_down", "move_left", "move_right", "attack", "dodge", "guard", "jump"]:
		_key(action, false)
	if player.has_method("reset_player"):
		player.reset_player()
	await _frames(20)
	motor.global_position = Vector3(0.0, 0.1, 6.0 if scenario == "run_attack" or scenario == "turn" else 1.0)
	await _frames(20)
	var hidden := _hide_props(player)
	for action in spec[0]:
		_key(action, true)
	for i in int(spec[1]):
		await physics_frame
	Engine.time_scale = STRIP_SLOW
	if String(spec[2]) != "":
		_key(String(spec[2]), true)
		await physics_frame
		_key(String(spec[2]), false)
	elif scenario == "hit":
		player.receive_enemy_attack({"damage": 1.0, "attacker_position": motor.global_position + Vector3(0, 0, 4), "attacker_id": 0})
	for i in int(spec[3]):
		await physics_frame
	var sheet := Image.create(STRIP_CELL.x * STRIP_FRAMES, STRIP_CELL.y, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.05, 0.045, 0.055))
	for col in STRIP_FRAMES:
		if scenario == "turn" and col == 2:
			_key("move_up", false)
			_key("move_right", true) # swing the heading 90 degrees while running
		var face: Vector3 = motor.facing if motor.get("facing") is Vector3 else Vector3.FORWARD
		var yaw := rad_to_deg(atan2(face.x, face.z))
		_aim(motor.global_position, size, 90.0 if scenario != "turn" else yaw + 150.0)
		var shot := await _grab()
		var cell := _crop(shot, _cam, motor.global_position + Vector3(0, 0.95, 0), STRIP_CELL)
		sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, STRIP_CELL), Vector2i(col * STRIP_CELL.x, 0))
		for i in step:
			await physics_frame
	Engine.time_scale = 1.0
	for action in ["move_up", "move_down", "move_left", "move_right", "attack", "dodge", "guard", "jump"]:
		_key(action, false)
	for node in hidden:
		node.visible = true
	sheet.save_png("%s/%s_%s_strip_%s.png" % [_out, _tag, id, scenario])
	print("STRIP ", id, " ", scenario)
	await _frames(30)
