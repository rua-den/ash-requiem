extends "res://tests/tools/capture/lab_fit_capture.gd"
## Real game input and render timelines for comparing the same build fixtures.
## Run at --fixed-fps 60; saves every other framebuffer (30 fps playback) and
## records the exact 60 Hz motor, action phase and presentation clip separately.
## Arguments: absolute output directory; optional case id.

const REVIEWS := [
	{"id": "kagari-vesper", "fighter": &"kagari", "weapon": &"katana", "take": &"sword"},
	{"id": "kagari-moon", "fighter": &"kagari", "weapon": &"gauntlets", "take": &"moon"},
	{"id": "kane-vesper", "fighter": &"ronin", "weapon": &"katana", "take": &"sword"},
	{"id": "kagari-jupiter", "fighter": &"kagari", "weapon": &"bow", "take": &"bow"},
]
const TAKE_TICKS := 190


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless" or Engine.physics_ticks_per_second != 60:
		push_error("Pass an output directory; run with --fixed-fps 60 on a real display.")
		quit(1)
		return
	CharacterRegistry.config_path = "user://asset_lab_motion_capture_only.cfg"
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	_stage()
	for review: Dictionary in REVIEWS:
		var id: String = review["id"]
		if args.size() >= 2 and args[1] != id:
			continue
		var out := args[0].path_join(id)
		if DirAccess.make_dir_recursive_absolute(out) != OK or not await _take(out, review):
			quit(1)
			return
	quit()


func _event(player: Node, code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	player.collector.accept_input_event(event)


func _tap(player: Node, code: Key) -> void:
	_event(player, code, true)
	_event(player, code, false)


func _take(directory: String, review: Dictionary) -> bool:
	var fighter: StringName = review["fighter"]
	var weapon: StringName = review["weapon"]
	var take: StringName = review["take"]
	var skin: StringName = FIGHTERS[fighter]
	if not SkinRegistry.select(CharacterRegistry.get_def(fighter), skin):
		return false
	var player := PLAYER.instantiate() as Node3D
	root.add_child(player)
	CharacterRegistry.apply_to(player, fighter)
	var model: SkeletalCharacterModel = player.get_node("Motor/Body/CharModel")
	if not ((skin == &"kane_r4_graphite" and model is KaneR4GraphiteModel) or (skin == &"kagari_r34" and model is KagariR34Model)):
		return false
	if not player.set_loadout(WeaponRegistry.build_loadout([weapon])):
		return false
	player.reset_player()
	var motor: Node3D = player.get_node("Motor")
	motor.global_position = Vector3(0, 0.9, 0)
	for step in 24:
		await physics_frame
	await process_frame
	var side := -1.0 if take == &"bow" else 1.0
	var angle := -motor.global_basis.z * 4.6 + motor.global_basis.x * side * 3.9 + Vector3.UP * 0.90
	_camera.size = 2.95 if take != &"bow" else 2.55
	var trace := FileAccess.open(directory.path_join("trace.jsonl"), FileAccess.WRITE)
	if trace == null:
		return false
	var light_limit := 3
	var light_count := 0
	var queued_from := 0
	var action_ids: Array[StringName] = []
	for i in TAKE_TICKS:
		var runner: ActionRunner = player.action_runner
		var action: CombatAction = runner.current_action
		if take == &"bow":
			if i == 12 or i == 108:
				_event(player, KEY_K, i == 12)
		elif i == 15:
			_tap(player, KEY_J)
			light_count = 1
		elif light_count < light_limit and action != null and runner.instance_id != queued_from:
			var elapsed := float(runner.elapsed_ticks) / 60.0
			if elapsed >= action.startup_seconds + action.active_seconds * (0.5 if take == &"moon" else 0.85):
				queued_from = runner.instance_id
				light_count += 1
				_tap(player, KEY_J)
		elif i == 111:
			_tap(player, KEY_O)
		elif i == 155 and take == &"sword":
			_tap(player, KEY_SPACE)
		# Wait for the state update, visual seek, transforms, and renderer.
		var world_pos := motor.global_position
		var focus := Vector3(world_pos.x, 1.16, world_pos.z)
		_camera.look_at_from_position(focus + angle, focus)
		_camera.reset_physics_interpolation()
		await RenderingServer.frame_post_draw
		var snapshot := runner.snapshot()
		var action_id: StringName = snapshot["action_id"]
		if not action_id.is_empty() and not action_ids.has(action_id):
			action_ids.append(action_id)
		world_pos = motor.global_position
		trace.store_line(JSON.stringify({
			"t": i, "action": action_id, "phase": snapshot["phase"], "ticks": runner.elapsed_ticks,
			"state": player.get_state_label(), "position": [world_pos.x, world_pos.y, world_pos.z],
			"clip": model.animator.current_clip, "time": model.animation_player.current_animation_position,
		}))
		if (i & 1) == 0:
			var frame := root.get_texture().get_image()
			if frame == null or frame.is_empty() or frame.save_png(directory.path_join("%04d.png" % (i / 2))) != OK:
				return false
		await process_frame
	trace.close()
	var result := action_ids.size() >= 2 if take != &"bow" else not action_ids.is_empty()
	print("MOTION_CAPTURE ", review["id"], " ", action_ids, " states=", TAKE_TICKS, " captured=", result)
	player.queue_free()
	await process_frame
	return result
