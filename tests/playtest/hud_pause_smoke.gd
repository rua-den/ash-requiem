extends SceneTree
## Quick controls guide owns a real pause (Endless Wave 2, injured player), and never leaks stale input or HUD
## layers. Other Pause submenus continue to return to Pause rather than resuming combat.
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

func _key(code: int, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.keycode = code as Key
	e.pressed = pressed
	Input.parse_input_event(e)

func _tap(code: int) -> void:
	_key(code, true)
	await process_frame
	_key(code, false)
	await process_frame

func _arena(mode: int) -> Node:
	PlaytestSession.mode = mode
	PlaytestSession.endless = mode == PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 42
	var arena: Node = (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	for i in 300:
		await physics_frame
		if arena.wave > 0:
			break
	return arena

func _run() -> void:
	IsolatedUserConfig.begin("hud_pause")
	var arena: Node = await _arena(PlaytestSession.Mode.PLAY)
	# Establish an injured Wave 2 fixture; thereafter all input uses the real viewport event path.
	for enemy in arena.grunts.duplicate():
		arena.despawn_enemy(enemy)
	for i in 300:
		if arena.wave >= 2:
			break
		await physics_frame
	_check(arena.wave == 2 and arena.grunts.size() == 2, "Endless wave 2 fixture")
	arena.player.health = 26.0
	var h: Node = arena.hud
	var pm: Node = arena.pause_menu
	var collector: Node = arena.player.collector
	var banner: Label = h.center_label
	var panel: Control = pm.quick_help
	_check(not panel.visible and not paused, "quick guide starts closed and unpaused")
	h.flash("WAVE 2", 5.0)
	h.show_controls_hint()
	_check(banner.visible and banner.text != "" and h.controls_hint.is_visible_in_tree(), "banner and strip showing before help")
	var marker: Node3D = arena.get("_target_marker")
	if marker != null:
		marker.visible = true
	await _tap(KEY_F1)
	_check(paused and pm.is_open() and panel.is_visible_in_tree(), "F1 opens visible paused guide")
	_check(root.gui_get_focus_owner() == pm._quick_resume and not pm._box.visible, "guide owns focus instead of Pause buttons")
	_check(not banner.is_visible_in_tree() and not h.controls_hint.is_visible_in_tree(), "guide hides banner and strip")
	_check(marker == null or not marker.visible, "pause hides lock marker")
	_check(pm.quick_help_label.get_theme_font_size("font_size") >= 20 and pm.quick_help_label.text.contains("camera zoom"), "readable full controls guide")
	var charge_key := InputSettings.get_binding_text("heavy_attack")
	_check(pm.quick_help_label.text.contains("Hold %s with MOON = charge" % charge_key)
		and not pm.quick_help_label.text.contains("Radiant Fists"), "F1 shows MOON and the current charge binding")
	var hp: float = arena.player.health
	var time_before: float = arena.elapsed
	var positions: Array[Vector3] = []
	for enemy in arena.grunts:
		positions.append(enemy.global_position)
	for i in 600:  # Ten seconds at the repo's fixed 60 Hz smoke step.
		await physics_frame
	var unchanged: bool = arena.grunts.size() == positions.size()
	if unchanged:
		for i in positions.size():
			unchanged = unchanged and arena.grunts[i].global_position == positions[i]
	_check(paused and panel.is_visible_in_tree(), "guide still readable after 600 physics frames")
	var bounds: Rect2 = root.get_visible_rect()
	_check(bounds.encloses(pm.quick_help_label.get_global_rect()) and bounds.encloses(pm._quick_resume.get_global_rect()), "guide text and Resume fit the viewport")
	_check(arena.player.health == hp and arena.elapsed == time_before and unchanged, "10s reading: HP, clock, enemy positions frozen")
	print("HELP_FREEZE hp=%s -> %s elapsed=%s -> %s positions_unchanged=%s" % [hp, arena.player.health, time_before, arena.elapsed, unchanged])
	# A movement key held while closing must be live afterwards; an attack used while reading must not fire.
	_key(KEY_J, true)  # Select closes directly, no pending attack edge.
	await _frames(3)
	_check(not paused and not pm.is_open() and not panel.visible, "guide confirm resumes exactly once")
	_check(not collector.get_held(&"attack") and collector.get_pending_edges().is_empty() and arena.player.action_runner.current_action == null, "closing with Attack does not attack")
	_key(KEY_J, false)
	await process_frame
	await _tap(KEY_H)
	_check(paused and panel.is_visible_in_tree(), "H opens same guide")
	_key(KEY_W, true)
	await process_frame
	_key(KEY_F1, true)
	await process_frame
	_check(not paused and not panel.visible and collector.get_direction().y < 0.0, "F1 closes; held movement resyncs")
	_key(KEY_F1, false)
	_key(KEY_W, false)
	await process_frame
	_check(collector.get_direction() == Vector2.ZERO, "release after closing clears held movement")
	# An actual fresh attack works after closing.
	_key(KEY_J, true)
	for i in 3:
		await physics_frame
	_check(arena.player.action_runner.current_action != null, "fresh attack after resume works")
	_key(KEY_J, false)
	await process_frame
	InputSettings.set_binding("attack", KEY_H)
	await _tap(KEY_F1)
	_check(paused and pm.quick_help_label.text.contains("H light") and not pm.quick_help_label.text.contains("F1/H resume"), "guide reflects remapped H combat key, F1 stays available")
	await _tap(KEY_ESCAPE)
	_check(not paused and not panel.visible, "Esc closes direct guide")
	await _tap(KEY_H)
	_check(not paused and not panel.visible, "H rebound to Attack does not reopen guide")
	InputSettings.reset_to_defaults()
	arena._finish("DEFEAT")
	await _frames(3)
	await _tap(KEY_F1)
	await _tap(KEY_H)
	_check(arena.results.visible and not pm.is_open() and not paused, "Results cannot be covered by quick help")
	arena.queue_free()
	await _frames(2)

	# Existing normal pause, loadout and controls flows remain paused until explicit Resume.
	arena = await _arena(PlaytestSession.Mode.TRAINING)
	h = arena.hud
	pm = arena.pause_menu
	panel = pm.quick_help
	banner = h.center_label
	h.flash("WAVE 3", 5.0)
	h.show_controls_hint()
	paused = true
	await _tap(KEY_F1)
	_check(paused and not pm.is_open(), "external paused modal cannot be replaced by quick help")
	paused = false
	await _tap(KEY_ESCAPE)
	_check(paused and pm.is_open() and not panel.visible, "Esc opens normal pause")
	_check(not banner.is_visible_in_tree() and not h.controls_hint.is_visible_in_tree(), "pause: banner and controls strip hidden")
	pm._on_loadout()
	await _frames(3)
	await _tap(KEY_F1)
	_check(pm.loadout_picker.visible and not panel.visible and not banner.is_visible_in_tree(), "F1 cannot replace pause loadout")
	await _tap(KEY_ESCAPE)
	_check(paused and pm._box.visible and root.gui_get_focus_owner() == pm._loadout_button, "loadout Back restores Pause focus")
	await _tap(KEY_S)
	_check(root.gui_get_focus_owner() == pm._controls_button, "S moves Pause focus to Controls")
	await _tap(KEY_J)
	_check(paused and pm.controls_menu.visible and not panel.visible and not banner.is_visible_in_tree(), "Controls from Pause remain paused")
	var how_to: String = pm.controls_menu._howto_head.tooltip_text
	_check(how_to.contains("MOON: hold %s to charge (3 levels)" % charge_key)
		and not how_to.contains("Radiant Fists"), "Options How To shows MOON and the current charge binding")
	await _tap(KEY_H)
	_check(pm.controls_menu.visible and not panel.visible, "H cannot replace Controls")
	var move_up := InputSettings.current_key("move_up")
	_check(InputSettings.set_binding("move_up", KEY_Y).is_empty(), "rebind Move while Controls is open")
	await _tap(KEY_ESCAPE)
	_check(paused and pm._box.visible and root.gui_get_focus_owner() == pm._controls_button and not panel.visible, "Controls Back restores Pause focus, not combat")
	var footer: Array = pm._hints.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
	_check(footer.has("Y"), "pause footer shows the rebound Move key at once (%s)" % [footer])
	InputSettings.set_binding("move_up", move_up)
	await _tap(KEY_ESCAPE)
	_check(not paused and not pm.is_open() and h.controls_hint.visible, "Esc resumes and restores controls strip node")
	# Banner expires after unpause: nothing stale comes back.
	h.flash("WAVE 4", 0.3)
	await _frames(2)
	pm.open()
	await _frames(60)
	pm.resume()
	await _frames(90)
	_check(banner.text == "" and banner.modulate.a == 0.0, "no stale banner text after resume")
	pm.open()
	await _frames(3)
	pm.resume()
	await _frames(3)
	_check(not panel.visible, "normal resume never opens quick guide")
	IsolatedUserConfig.end()
	print("HUD_PAUSE_SMOKE %s" % ("PASS" if _failures.is_empty() else "FAIL %d" % _failures.size()))
	quit(0 if _failures.is_empty() else 1)
