extends SceneTree
## Confirming a fighter starts the first Combat Lab promptly. Its optional Wave 1 coaching
## looks at real input outcomes and does not affect retries, Endless, or Training.

const ARENA := "res://game/playtest/playtest_arena.tscn"

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _new_arena() -> Node:
	var arena := (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	for i in 240:
		await physics_frame
		if bool(arena.get("ready_ok")):
			break
	return arena

func _free_arena(arena: Node) -> void:
	paused = false
	arena.queue_free()
	await process_frame
	await process_frame

func _press(keycode: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = keycode
		ev.physical_keycode = keycode
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await physics_frame

func _live(arena: Node) -> int:
	var n := 0
	for g in arena.get("grunts"):
		if is_instance_valid(g) and not g.is_dead():
			n += 1
	return n

func _waves_started(arena: Node, counter: Array) -> void:
	arena.get("runner").wave_started.connect(func(_i: int, _t: String) -> void: counter[0] += 1)

func _run() -> void:
	IsolatedUserConfig.begin("intro_gate_smoke")
	InputSettings.apply_saved()
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	PlaytestSession.fixed_seed = 77
	PlaytestSession.intro_seen = false
	await _test_launch_from_picker()
	await _test_wave_one_coach(false)
	if (load("res://game/enemy/grunt.gd") as Script).get_script_method_list().any(func(method: Dictionary) -> bool: return method["name"] == &"strike_contains"):
		await _test_wave_one_coach(true)
	await _test_wave_one_practice_enemy()
	await _test_restart_skips_card()
	await _test_other_modes()
	InputSettings.apply_saved()
	PlaytestSession.fixed_seed = -1
	print("INTRO_GATE_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	IsolatedUserConfig.end()
	quit(1 if not _failures.is_empty() else 0)

func _test_launch_from_picker() -> void:
	PlaytestSession.intro_seen = false
	var menu: Node = (load(PlaytestSession.MENU_SCENE) as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu._on_play() # Explicit authored challenge, not the new menu practice route.
	var picker: CharacterSelect = menu.character_select
	picker.cards[0].pressed.emit()
	_check(current_scene == menu and picker.visible and picker.continue_button.is_visible_in_tree(), "fighter click stays on preview with Continue visible")
	await process_frame
	_check(root.get_visible_rect().encloses(picker.continue_button.get_global_rect()), "Continue fits the viewport")
	picker.continue_button.grab_focus()
	var pad: String = InputSettings.current_pad("attack")
	_check(pad.begins_with("b"), "Attack has a gamepad button")
	await _press_pad(int(pad.substr(1)) as JoyButton)
	var loadout: Control = menu.loadout_picker
	_check(current_scene == menu and loadout.visible and not picker.visible, "gamepad activates Continue and opens loadout")
	if not loadout.visible:
		return
	var enter_battle: Button = loadout.get("_confirm")
	_check(enter_battle.text == "ENTER BATTLE", "loadout exposes direct Enter Battle")
	enter_battle.pressed.emit()
	for frame in range(20):
		if is_instance_valid(current_scene) and current_scene.scene_file_path == ARENA:
			break
		await process_frame
	var arena: Node = current_scene
	_check(is_instance_valid(arena) and arena.scene_file_path == ARENA, "Enter Battle activates the confirmed loadout")
	if not is_instance_valid(arena) or arena.scene_file_path != ARENA:
		return
	_check(arena.ready_ok and not arena.is_intro_open(), "Enter Battle opens the arena without a second gate")
	_check(not arena.player.collector.input_gated, "combat input is live on entry")
	var waves: Array[int] = [0]
	_waves_started(arena, waves)
	await _frames(60)
	_check(waves[0] == 1 and _live(arena) >= 1 and arena.elapsed < 1.2, "first PLAY spawns Wave 1 within a second without another press")
	await _free_arena(arena)

func _press_pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame

func _test_restart_skips_card() -> void:
	PlaytestSession.intro_seen = false
	var arena := await _new_arena()
	await _frames(60)
	_check(arena.wave_one_coach.visible, "first-run coach is present before defeat")
	arena.player.receive_enemy_attack({"damage": 10000.0})
	await _frames(3)  # Results are presented a frame after the kill, off the kill frame
	_check(arena.results.visible and not arena.wave_one_coach.visible, "deliberate Results overlay replaces coaching on defeat")
	arena.results.retry_requested.emit()
	for frame in range(20):
		if is_instance_valid(current_scene) and current_scene != arena:
			break
		await process_frame
	var again: Node = current_scene
	_check(is_instance_valid(again) and again != arena, "Results Retry reloads the encounter")
	if not is_instance_valid(again) or again == arena:
		return
	var waves := [0]
	_waves_started(again, waves)
	_check(not again.is_intro_open(), "restart shows no card")
	_check(again.wave_one_coach == null, "restart shows no Wave 1 coaching")
	await _frames(60)
	_check(waves[0] == 1, "restart runs the encounter straight away")
	await _free_arena(again)

func _test_other_modes() -> void:
	PlaytestSession.intro_seen = false
	PlaytestSession.endless = true
	var arena := await _new_arena()
	await _frames(60)
	_check(not arena.is_intro_open() and _live(arena) >= 1, "endless mode is not gated")
	_check(arena.wave_one_coach == null and arena.tutorial == null, "Endless has no coaching or lessons")
	await _free_arena(arena)
	PlaytestSession.endless = false
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	arena = await _new_arena()
	await _frames(60)
	_check(not arena.is_intro_open() and _live(arena) >= 1, "training mode is not gated")
	_check(arena.wave_one_coach == null and arena.tutorial == null, "free Training has no coaching or lessons")
	await _free_arena(arena)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY

func _test_wave_one_coach(spatial: bool) -> void:
	PlaytestSession.intro_seen = false
	# The launch test above played with a pad, and prompts follow the device in use; this one reads keyboard names.
	AshTutorialKeys.last_device = AshTutorialKeys.DEVICE_UNKNOWN
	var saved_attack: int = InputSettings.current_key("attack")
	_check(InputSettings.set_binding("attack", KEY_P).is_empty(), "test can rebind Attack")
	var arena: Node = await _new_arena()
	var coach: AshWaveOneCoach = arena.wave_one_coach
	_check(coach != null and not coach.visible and arena.tutorial == null, "first PLAY prepares only the Wave 1 coach during the spawn lead-in")
	await _frames(48)
	var attack_row: Label = coach._rows[&"attack"]
	var dodge_row: Label = coach._rows[&"dodge"]
	var lock_row: Label = coach._rows[&"target_lock"]
	_check(coach.visible and arena.wave == 1, "coaching is visible as soon as Wave 1 starts")
	_check(attack_row.text.contains("P") and dodge_row.text.contains(AshTutorialKeys.both("dodge")) and lock_row.text.contains(AshTutorialKeys.both("target_lock")), "all three cues show current keyboard and controller bindings")
	var player: Node3D = arena.player
	var motor: AshPlayerMotor = player.get_node("Motor")
	var grunt: AshGrunt = null if arena.grunts.is_empty() else arena.grunts[0] as AshGrunt
	_check(grunt != null, "coach runs against an actual authored Wave 1 enemy")
	if grunt != null:
		grunt.set_physics_process(false)
		grunt.global_position = motor.global_position + Vector3(0, 0, -24)
		await _press(KEY_P)
		await _frames(36)
		await _press(InputSettings.current_key("dodge") as Key)
		await _frames(100)
		_check(not coach.completed(&"attack") and not coach.completed(&"dodge"), "a whiff and an empty dodge do not pass lessons")
		arena.director.max_attackers = 0
		grunt._strafe_sign = 0.0
		grunt.state = AshGrunt.State.CIRCLE
		motor.facing = Vector3.FORWARD
		grunt.global_position = motor.global_position + Vector3(0, 0, -1.1)
		grunt.set_physics_process(true)
		await _press(KEY_P)
		await _frames(32)
		_check(coach.completed(&"attack") and attack_row.text.contains("Hit landed"), "a real player hit passes the attack and updates the cue")
		coach._on_issen("true", grunt)
		_check(not coach.completed(&"dodge") and dodge_row.text.contains("Counter landed"), "a counter has its own feedback and does not pass Dodge")
		player.reset_player()
		arena.director.reset()
		arena.director.max_attackers = 1
		grunt._end_attack()
		grunt.state = AshGrunt.State.CIRCLE
		grunt.global_position = motor.global_position + Vector3(0, 0, -1.4)
		grunt.set_physics_process(true)
		var outcomes: Array[String] = []
		player.damaged.connect(func(result: Dictionary) -> void: outcomes.append(result["outcome"]))
		var dodge_pressed: bool = false
		for tick in range(240):
			await physics_frame
			var threat: Dictionary = grunt.get_threat()
			if not dodge_pressed and threat["threatening"] and float(threat["seconds_to_strike"]) * 60.0 <= 14.0:
				dodge_pressed = true
				if not spatial:
					_collector_key(player, "move_down", true)
				_collector_key(player, "dodge", true)
				_collector_key(player, "dodge", false)
				if not spatial:
					await physics_frame
					_collector_key(player, "move_down", false)
			if coach.completed(&"dodge"):
				break
		_check(dodge_pressed and coach.completed(&"dodge") and dodge_row.text.contains("Strike dodged"), "dodging a resolved real telegraph passes the dodge cue")
		if spatial:
			_check(grunt.last_attack_result == "miss" and outcomes.is_empty(), "a roll completely outside the warning counts without a hit receipt")
		else:
			_check(grunt.last_attack_result == "dodge" and outcomes.has("dodge"), "the hit receiver credits an ordinary roll (%s / %s)" % [grunt.last_attack_result, outcomes])
		if not grunt.is_dead():
			grunt.set_physics_process(false)
			grunt.global_position = motor.global_position + Vector3(0, 0, -2.5)
		await _press(InputSettings.current_key("target_lock") as Key)
		await _frames(5)
		_check(coach.completed(&"target_lock") and lock_row.text.contains("Target locked"), "a real target lock passes the lock cue")
		_check(coach.extra_enemy(0) == &"", "no extra practice is needed after the three lessons")
	await _free_arena(arena)
	InputSettings.set_binding("attack", saved_attack)

func _test_wave_one_practice_enemy() -> void:
	PlaytestSession.intro_seen = false
	var arena: Node = await _new_arena()
	var coach: AshWaveOneCoach = arena.wave_one_coach
	# The authored size and pacing of Wave 1 come from the encounter itself.
	var wave_one: AshWaveDef = arena.encounter.waves[0]
	var authored: int = 0
	var authored_casters: int = 0
	var authored_seconds: float = wave_one.intro_delay
	for group: AshSpawnGroup in wave_one.groups:
		authored += group.count
		authored_casters += group.count if group.kind == &"caster" else 0
		authored_seconds += group.delay + group.stagger * group.count
	var seen: Dictionary = {}
	var casters: int = 0
	var seen_when_note_appeared: int = -1
	var last_is_grunt: bool = false
	for tick in range(int(authored_seconds * 60.0) + 600):
		await physics_frame
		if arena.wave > 1:
			break
		# Targets are candidates, not grunts: the wave now mixes in casters.
		for enemy: AshTargetCandidate in arena.grunts.duplicate():
			if not seen.has(enemy.stable_id):
				seen[enemy.stable_id] = true
				casters += 1 if enemy is AshCaster else 0
				last_is_grunt = enemy is AshGrunt and not enemy is AshElite
			if seen_when_note_appeared < 0 and coach._practice_note.is_visible_in_tree():
				seen_when_note_appeared = seen.size()
			enemy.receiver.apply_damage({"damage": 10000.0, "style_event": "light"})
	_check(seen.size() == authored + 1 and casters == authored_casters and last_is_grunt,
		"fast clearing Wave 1 meets the %d authored enemies plus exactly one practice grunt (saw %d, %d casters)" % [authored, seen.size(), casters])
	_check(seen_when_note_appeared == authored + 1, "the practice note appears with the extra opponent, not before (at enemy %d)" % seen_when_note_appeared)
	_check(arena.wave == 2 and not coach.visible, "the extra opponent can be defeated to continue without completing every lesson")
	await _free_arena(arena)

func _collector_key(player: Node, action: String, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = InputSettings.current_key(action) as Key
	event.keycode = event.physical_keycode
	event.pressed = pressed
	player.collector.accept_input_event(event)
