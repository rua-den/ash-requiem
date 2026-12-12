extends SceneTree
## Pause / Loadout / Controls overlays must not show HUD banner or F1 panel through them; resume restores the F1
## panel only if it was open and never resurrects an expired banner.
##   godot --headless --path . --script res://tests/playtest/hud_pause_smoke.gd

const ARENA := "res://game/playtest/playtest_arena.tscn"
var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _press(code: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.keycode = code as Key
	e.pressed = true
	Input.parse_input_event(e)

func _run() -> void:
	IsolatedUserConfig.begin("hud_pause")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	var arena: Node = (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	for i in 300:
		await physics_frame
		if bool(arena.get("ready_ok")):
			break
	await _frames(10)
	var h: Node = arena.hud
	var pm: Node = arena.pause_menu
	var panel: Control = h.controls_panel
	var banner: Label = h.center_label
	if panel.visible:
		_press(KEY_F1)
		await _frames(2)
	_press(KEY_F1)
	await _frames(2)
	_check(panel.visible, "F1 opens the panel")
	h.flash("WAVE 3", 5.0)
	await _frames(10)
	_check(banner.visible and banner.text != "", "banner showing before pause")
	var marker: Node3D = arena.get("_target_marker")
	if marker != null:
		marker.visible = true
	var panel_open := panel.visible
	panel.visible = false
	h.show_controls_hint()
	await _frames(2)
	_check(h.controls_hint.is_visible_in_tree(), "controls strip showing before pause")
	panel.visible = panel_open
	_press(KEY_ESCAPE)
	await _frames(3)
	_check(paused and pm.is_open(), "Esc opens pause")
	_check(not h.controls_hint.is_visible_in_tree(), "pause: controls strip hidden")
	_check(marker == null or not marker.visible, "pause: lock marker hidden")
	_check(not banner.is_visible_in_tree() and not panel.is_visible_in_tree(), "pause: banner and F1 panel hidden")
	pm._on_loadout()
	await _frames(3)
	_check(not banner.is_visible_in_tree() and not panel.is_visible_in_tree(), "loadout from pause: nothing from the HUD shows")
	_press(KEY_ESCAPE)
	await _frames(3)
	pm._on_controls()
	await _frames(3)
	_check(not banner.is_visible_in_tree() and not panel.is_visible_in_tree(), "controls from pause: nothing from the HUD shows")
	_press(KEY_ESCAPE)
	await _frames(3)
	_check(paused and not banner.is_visible_in_tree() and not panel.is_visible_in_tree(), "back to the pause menu: still hidden")
	pm.resume()
	await _frames(3)
	_check(not paused and panel.visible, "resume restores the F1 panel that was open")
	_check(h.controls_hint.visible, "resume restores the controls strip node")
	# Banner expires while paused: nothing stale comes back.
	await _frames(1)
	h.flash("WAVE 4", 0.3)
	await _frames(2)
	pm.open()
	await _frames(60)
	pm.resume()
	await _frames(90)
	_check(banner.text == "" and banner.modulate.a == 0.0, "no stale banner text after resume")
	# F1 closed before pause stays closed.
	_press(KEY_F1)
	await _frames(2)
	_check(not panel.visible, "F1 closes the panel")
	pm.open()
	await _frames(3)
	pm.resume()
	await _frames(3)
	_check(not panel.visible, "resume keeps a closed F1 panel closed")
	IsolatedUserConfig.end()
	print("HUD_PAUSE_SMOKE %s" % ("PASS" if _failures.is_empty() else "FAIL %d" % _failures.size()))
	quit(0 if _failures.is_empty() else 1)
