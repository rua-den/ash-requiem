extends SceneTree
## Arena intro gating: while the premise card is open the match clock, style and encounter runner stand
## still (no enemies, no damage); the confirm key starts wave 1 once and is not an attack.
##   godot --headless --path . --script res://tests/playtest/intro_gate_smoke.gd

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
	await _test_idle_then_confirm()
	await _test_timeout()
	await _test_rebound_and_escape()
	await _test_restart_skips_card()
	await _test_other_modes()
	InputSettings.apply_saved()
	PlaytestSession.fixed_seed = -1
	print("INTRO_GATE_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	IsolatedUserConfig.end()
	quit(1 if not _failures.is_empty() else 0)

func _test_idle_then_confirm() -> void:
	PlaytestSession.intro_seen = false
	var arena := await _new_arena()
	var player: Node = arena.get("player")
	var max_hp: float = player.get("max_health")
	var waves := [0]
	_waves_started(arena, waves)
	_check(arena.is_intro_open(), "intro card open on first Combat Lab entry")
	await _frames(430)  # 7s, no input
	_check(arena.is_intro_open(), "card still open at 7s")
	_check(is_equal_approx(float(player.get("health")), max_hp), "HP untouched at 7s (%.0f)" % float(player.get("health")))
	_check(_live(arena) == 0, "no active enemies at 7s")
	_check(is_zero_approx(float(arena.get("elapsed"))), "match time is 0 at 7s")
	_check(waves[0] == 0, "wave 1 not started at 7s")
	var motor := player.get_node("Motor") as Node3D
	var start_pos := motor.global_position
	await _frames(5)
	start_pos = motor.global_position
	for key in [KEY_W, KEY_F, KEY_U]:
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.physical_keycode = key
		ev.pressed = true
		Input.parse_input_event(ev)
	await _frames(30)
	_check(motor.global_position.distance_to(start_pos) < 0.05 and str(player.get_state_label()) == "idle", "move/dodge/ability keys do nothing behind the card (%s, moved %.2f)" % [str(player.get_state_label()), motor.global_position.distance_to(start_pos)])
	for key in [KEY_W, KEY_F, KEY_U]:
		var up := InputEventKey.new()
		up.keycode = key
		up.physical_keycode = key
		up.pressed = false
		Input.parse_input_event(up)
	await _frames(2)
	await _press(KEY_J)
	_check(not arena.is_intro_open(), "confirm key closes the card")
	_check(not bool(player.get("collector").input_gated), "input is live again after the card closes")
	await _frames(20)  # < 0.5 s delay
	_check(waves[0] == 0 and _live(arena) == 0, "wave 1 waits for its configured delay after confirm")
	await _frames(60)
	_check(waves[0] == 1, "wave 1 started exactly once (%d)" % waves[0])
	_check(_live(arena) >= 1, "enemies spawned after confirm")
	_check(float(arena.get("elapsed")) > 0.5 and float(arena.get("elapsed")) < 2.0, "match clock started at confirm (%.2f)" % float(arena.get("elapsed")))
	var label: String = str(player.get_state_label()).to_lower()
	_check(not label.contains("attack") and not label.contains("light"), "confirm key was not an attack (%s)" % label)
	await _free_arena(arena)

func _test_timeout() -> void:
	PlaytestSession.intro_seen = false
	var arena := await _new_arena()
	var waves := [0]
	_waves_started(arena, waves)
	var card: AshIntroCard = arena.intro_card
	_check(card._prompt.text.contains("starts by itself"), "card states the auto-start")
	await _frames(470)  # 7.8 s
	_check(arena.is_intro_open() and waves[0] == 0, "still gated just before the 8s timeout")
	await _frames(40)
	_check(not arena.is_intro_open(), "card auto-dismisses after the timeout")
	await _frames(60)
	_check(waves[0] == 1 and _live(arena) >= 1, "wave 1 starts once after timeout")
	await _free_arena(arena)

func _test_rebound_and_escape() -> void:
	PlaytestSession.intro_seen = false
	InputMap.action_erase_events("attack")
	var k := InputEventKey.new()
	k.keycode = KEY_K
	k.physical_keycode = KEY_K
	InputMap.action_add_event("attack", k)
	var arena := await _new_arena()
	var card: AshIntroCard = arena.intro_card
	_check(card._prompt.text.contains("K") and not card._prompt.text.contains("Press J"), "prompt shows the rebound key")
	await _press(KEY_J)
	_check(arena.is_intro_open(), "old key no longer confirms")
	await _press(KEY_ESCAPE)
	await _frames(15)
	_check(arena.is_intro_open(), "Esc does not confirm the card")
	_check(arena.pause_menu.is_open() and paused, "Esc opens the pause menu over the card")
	arena.pause_menu.resume()
	await _frames(15)
	await _press(KEY_K)
	_check(not arena.is_intro_open(), "rebound key confirms")
	await _free_arena(arena)
	InputSettings.apply_saved()

func _test_restart_skips_card() -> void:
	PlaytestSession.intro_seen = false
	var arena := await _new_arena()
	await _press(KEY_J)
	await _free_arena(arena)
	var again := await _new_arena()  # what R does: reload with intro_seen already true
	var waves := [0]
	_waves_started(again, waves)
	_check(not again.is_intro_open(), "restart shows no card")
	await _frames(60)
	_check(waves[0] == 1, "restart runs the encounter straight away")
	await _free_arena(again)

func _test_other_modes() -> void:
	PlaytestSession.intro_seen = false
	PlaytestSession.endless = true
	var arena := await _new_arena()
	await _frames(60)
	_check(not arena.is_intro_open() and _live(arena) >= 1, "endless mode is not gated")
	await _free_arena(arena)
	PlaytestSession.endless = false
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	arena = await _new_arena()
	await _frames(60)
	_check(not arena.is_intro_open() and _live(arena) >= 1, "training mode is not gated")
	await _free_arena(arena)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
