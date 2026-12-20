extends SceneTree
## End-to-end menu → Endless → paused controls → natural defeat → Retry.
## Uses Godot input events and actual scene routing, not an OS keyboard/rendered playtest.
const RECORDS_PATH := "user://iso_ux_flow_records.cfg"
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		failures.append(label)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _tap(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	var release := ev.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	await _frames(2)

func _click(control: Control) -> void:
	var pos := control.get_global_rect().get_center()
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = pos
	ev.global_position = pos
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	var release := ev.duplicate() as InputEventMouseButton
	release.pressed = false
	Input.parse_input_event(release)
	await _frames(2)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	IsolatedUserConfig.begin("ux_flow_probe")
	RunRecords.config_path = RECORDS_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RECORDS_PATH))
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 12
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await _frames(15)
	var menu: Node = current_scene
	_check(root.get_visible_rect().size == Vector2(1280, 720), "1280×720 viewport")
	await _click(menu._endless_button)
	_check(menu.character_select.visible and PlaytestSession.endless, "mouse selects Endless from menu")
	if not menu.character_select.visible:
		await _finish()
		return
	await _tap(KEY_ENTER)
	await _tap(KEY_ENTER)
	_check(menu.loadout_picker.visible, "keyboard confirms fighter and opens loadout")
	if not menu.loadout_picker.visible:
		await _finish()
		return
	await _tap(KEY_S)
	await _tap(KEY_ENTER)
	_check(root.gui_get_focus_owner() == menu.loadout_picker._confirm, "Enter on Slot 2 focuses Enter Battle")
	if root.gui_get_focus_owner() != menu.loadout_picker._confirm:
		await _finish()
		return
	await _tap(KEY_ENTER)
	await _frames(60)
	var arena: Node = current_scene
	_check(arena.scene_file_path == PlaytestSession.ARENA_SCENE and PlaytestSession.endless, "one confirm launches Endless")
	if arena.scene_file_path != PlaytestSession.ARENA_SCENE:
		await _finish()
		return
	for i in 600:
		await physics_frame
		if arena.ready_ok and not arena.grunts.is_empty():
			break
	_check(arena.ready_ok and not arena.grunts.is_empty(), "Endless wave starts")
	if arena.grunts.is_empty():
		await _finish()
		return
	await _tap(KEY_F1)
	_check(paused and arena.pause_menu.quick_help.is_visible_in_tree(), "F1 pauses combat with visible help")
	if not paused:
		await _finish()
		return
	var hp: float = arena.player.health
	var elapsed: float = arena.elapsed
	var enemy: Node3D = arena.grunts[0]
	var pos := enemy.global_position
	await _frames(600)
	_check(paused and arena.pause_menu.quick_help.is_visible_in_tree() and arena.player.health == hp and arena.elapsed == elapsed and is_instance_valid(enemy) and enemy.global_position == pos, "600 frames F1 frozen HP/time/position")
	await _tap(KEY_F1)
	_check(not paused and not arena.pause_menu.quick_help.visible, "F1 closes help to live combat")
	for i in 3600:
		await physics_frame
		if arena.finished:
			break
	await _frames(8)
	_check(arena.results.visible, "Endless natural defeat displays Results")
	if not arena.results.visible:
		await _finish()
		return
	# Results grace is real wall-clock; do not bypass it.
	var deadline: int = Time.get_ticks_msec() + 700
	while Time.get_ticks_msec() < deadline:
		await process_frame
	await _tap(KEY_S)
	_check(root.gui_get_focus_owner() == arena.results.retry_button, "S focuses Retry")
	if root.gui_get_focus_owner() != arena.results.retry_button:
		await _finish()
		return
	var prior_id: int = arena.get_instance_id()
	await _tap(KEY_J)
	await _frames(60)
	_check(is_instance_valid(current_scene) and current_scene.get_instance_id() != prior_id and PlaytestSession.endless, "J retries Endless once")
	if not is_instance_valid(current_scene):
		await _finish()
		return
	var retry_id: int = current_scene.get_instance_id()
	await _frames(120)
	_check(current_scene.get_instance_id() == retry_id, "Retry does not reload twice")
	await _finish()

func _finish() -> void:
	paused = false
	if is_instance_valid(current_scene):
		current_scene.queue_free()
		await _frames(5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RECORDS_PATH))
	RunRecords.config_path = RunRecords.DEFAULT_PATH
	IsolatedUserConfig.end()
	print("UX_FLOW ",failures)
	quit(0 if failures.is_empty() else 1)
