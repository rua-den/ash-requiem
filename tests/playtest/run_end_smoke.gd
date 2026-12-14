extends SceneTree
## Run-end safety: normal Combat Lab ignores the restart action, while defeat Results
## exposes a deliberate loadout-first action and a separate Retry action.

const ARENA := "res://game/playtest/playtest_arena.tscn"
var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _frames(count: int) -> void:
	for _i in count:
		await process_frame

func _run() -> void:
	IsolatedUserConfig.begin("run_end")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false
	PlaytestSession.intro_seen = true
	var arena := (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	for _i in 300:
		await physics_frame
		if bool(arena.get("ready_ok")):
			break
	_check(bool(arena.get("ready_ok")), "normal arena ready")
	arena.set("training", false)
	arena.set("dead", true)
	var r := InputEventKey.new()
	r.keycode = KEY_R
	r.physical_keycode = KEY_R
	r.pressed = true
	arena.call("_unhandled_input", r)
	_check(is_instance_valid(arena) and not bool(arena.get("finished")), "normal defeat ignores R restart")

	var results := AshResultsScreen.new()
	root.add_child(results)
	results.show_results({"outcome": "DEFEAT", "time": 3.0})
	_check(results.restart_button.text == "MAIN MENU" and results.menu_button.text == "RETRY", "normal defeat keeps loadout out of results")
	var wave_row: Control = (results.rows["wave"] as Label).get_parent() as Control
	_check(wave_row.get_index() == 3, "defeat prioritizes wave reached beside cause and tip")
	var restart_hits := [0]
	var loadout_hits := [0]
	var retry_hits := [0]
	results.restart_requested.connect(func() -> void: restart_hits[0] += 1)
	results.menu_requested.connect(func() -> void: loadout_hits[0] += 1)
	results.change_loadout_requested.connect(func() -> void: loadout_hits[0] += 1)
	results.retry_requested.connect(func() -> void: retry_hits[0] += 1)
	results.set("_shown_msec", Time.get_ticks_msec() - 1000)
	results.restart_button.pressed.emit()
	results.menu_button.pressed.emit()
	_check(restart_hits[0] == 0 and loadout_hits[0] == 1 and retry_hits[0] == 1, "normal defeat actions do not open loadout")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	results.show_results({"outcome": "DEFEAT", "time": 3.0})
	_check(results.restart_button.text == "CHANGE LOADOUT" and results.menu_button.text == "RETRY", "training defeat exposes loadout editing")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	results.show_results({"outcome": "VICTORY", "time": 3.0})
	_check(wave_row.get_index() == 10, "victory keeps the established stat order")
	await _frames(2)
	IsolatedUserConfig.end()
	print("RUN_END_SMOKE %s" % ("PASS" if _failures.is_empty() else "FAIL %d" % _failures.size()))
	quit(0 if _failures.is_empty() else 1)
