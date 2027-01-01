extends SceneTree
## Run-end safety: normal Combat Lab ignores the restart action, while defeat Results
## defaults to Main Menu and exposes a separate Retry action.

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

func _key(code: Key, down: bool, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	event.echo = echo
	Input.parse_input_event(event)

func _tap(code: Key) -> void:
	_key(code, true)
	await _frames(2)
	_key(code, false)
	await _frames(2)

func _pad_tap(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(2)
	var released := event.duplicate() as InputEventJoypadButton
	released.pressed = false
	Input.parse_input_event(released)
	await _frames(2)

func _check_results_input(results: AshResultsScreen, menu_hits: Array, retry_hits: Array) -> void:
	var menu_start := int(menu_hits[0])
	var retry_start := int(retry_hits[0])
	var attack_key := InputSettings.current_key("attack")
	_check(attack_key == KEY_J, "isolated default Light Attack maps to physical J")
	await _frames(2)
	_check(root.gui_get_focus_owner() == results.restart_button, "defeat starts focused on Main Menu")
	# The same focus cycle must work through native arrows and the live movement bindings,
	# even during the accept grace period. Navigation alone must never confirm a choice.
	await _tap(KEY_DOWN)
	_check(root.gui_get_focus_owner() == results.retry_button, "native Down moves focus to Retry")
	await _tap(KEY_UP)
	_check(root.gui_get_focus_owner() == results.restart_button, "native Up moves focus to Main Menu")
	_check(InputSettings.current_key("move_down") == KEY_S and InputSettings.current_key("move_up") == KEY_W,
		"isolated movement defaults are S and W")
	results.set("_shown_msec", Time.get_ticks_msec())
	await _tap(KEY_S)
	_check(root.gui_get_focus_owner() == results.retry_button, "mapped S moves focus to Retry during grace")
	await _tap(KEY_W)
	_check(root.gui_get_focus_owner() == results.restart_button, "mapped W moves focus to Main Menu")

	_check(InputSettings.set_binding("move_down", KEY_F6).is_empty(), "remap Move Down to F6")
	_check(InputSettings.set_binding("move_up", KEY_F7).is_empty(), "remap Move Up to F7")
	await _tap(KEY_S)
	_check(root.gui_get_focus_owner() == results.restart_button, "old S no longer moves focus")
	await _tap(KEY_F6)
	_check(root.gui_get_focus_owner() == results.retry_button, "remapped F6 moves focus to Retry")
	await _tap(KEY_W)
	_check(root.gui_get_focus_owner() == results.retry_button, "old W no longer moves focus")
	await _tap(KEY_F7)
	_check(root.gui_get_focus_owner() == results.restart_button, "remapped F7 moves focus to Main Menu")
	_check(InputSettings.set_binding("move_down", KEY_DOWN).is_empty(), "Move Down can overlap native Down")
	_check(InputSettings.set_binding("move_up", KEY_UP).is_empty(), "Move Up can overlap native Up")
	await _tap(KEY_DOWN)
	_check(root.gui_get_focus_owner() == results.retry_button, "native Down plus mapped Move Down moves once")
	await _tap(KEY_UP)
	_check(root.gui_get_focus_owner() == results.restart_button, "native Up plus mapped Move Up moves once")
	_check(InputSettings.set_binding("move_down", KEY_S).is_empty(), "restore Move Down")
	_check(InputSettings.set_binding("move_up", KEY_W).is_empty(), "restore Move Up")
	_check(menu_hits[0] == menu_start and retry_hits[0] == retry_start, "navigation never accepts Results")
	await _tap(KEY_S)
	_check(root.gui_get_focus_owner() == results.retry_button, "mapped S puts focus on Retry for confirmation")

	results.set("_shown_msec", Time.get_ticks_msec())
	await _tap(KEY_J)
	_check(retry_hits[0] == retry_start and menu_hits[0] == menu_start, "early mapped tap is ignored by Results grace")
	results.set("_shown_msec", Time.get_ticks_msec())
	_key(KEY_J, true)
	await _frames(2)
	results.set("_shown_msec", Time.get_ticks_msec() - 1000)
	_key(KEY_J, true, true)
	await _frames(2)
	_check(retry_hits[0] == retry_start, "attack held across the grace window cannot trigger Retry via echo")
	_key(KEY_J, false)
	await _frames(2)

	_key(KEY_J, true)
	await _frames(2)
	_check(retry_hits[0] == retry_start + 1 and menu_hits[0] == menu_start,
		"fresh mapped J on focused Retry dispatches exactly once")
	var after_press := int(retry_hits[0])
	_key(KEY_J, true, true)
	await _frames(2)
	_key(KEY_J, false)
	await _frames(2)
	_check(retry_hits[0] == after_press, "repeat and release cannot dispatch another Retry")

	var outside := Button.new()
	root.add_child(outside)
	outside.grab_focus()
	_check(root.gui_get_focus_owner() == outside, "outside-button focus control is active")
	var before := int(retry_hits[0])
	await _tap(KEY_J)
	_check(retry_hits[0] == before and menu_hits[0] == menu_start, "mapped accept never steals outside focus")
	await _tap(KEY_S)
	_check(root.gui_get_focus_owner() == outside, "mapped navigation never steals outside focus")
	outside.queue_free()
	await _frames(2)

	results.retry_button.grab_focus()
	results.retry_button.disabled = true
	await _tap(KEY_J)
	_check(retry_hits[0] == before, "disabled Retry ignores mapped accept")
	results.retry_button.disabled = false
	results.retry_button.grab_focus()
	_check(InputSettings.set_binding("attack", KEY_F8).is_empty(), "Light Attack rebound to an unused keyboard key")
	await _tap(KEY_J)
	_check(retry_hits[0] == before, "old J is no longer an accept after rebinding")
	await _tap(KEY_F8)
	_check(retry_hits[0] == before + 1, "new mapped keyboard accept dispatches Retry exactly once")

	before = int(retry_hits[0])
	_check(InputSettings.set_binding("attack", KEY_ENTER).is_empty(), "Light Attack can overlap native Enter")
	await _tap(KEY_ENTER)
	_check(retry_hits[0] == before + 1 and menu_hits[0] == menu_start,
		"native Enter plus mapped attack dispatches one action, not two")
	_check(InputSettings.set_binding("attack", 0).is_empty(), "Light Attack keyboard binding can be cleared")
	before = int(retry_hits[0])
	await _tap(KEY_J)
	await _tap(KEY_F8)
	_check(retry_hits[0] == before, "unbound attack keys leave Results alone")
	await _tap(KEY_ENTER)
	_check(retry_hits[0] == before + 1, "ordinary Enter still dispatches Retry once")
	before = int(retry_hits[0])
	await _pad_tap(JOY_BUTTON_A)
	_check(retry_hits[0] == before + 1, "pad A (ui_accept) dispatches Retry exactly once")
	_check(InputSettings.set_binding("attack", attack_key).is_empty(), "restore default binding for the last control")
	results.restart_button.grab_focus()
	before = int(retry_hits[0])
	await _tap(KEY_J)
	_check(menu_hits[0] == menu_start + 1 and retry_hits[0] == before,
		"mapped J dispatches the focused Main Menu action, not Retry")
	await _check_pad_b(results, results.restart_button, results.retry_button, menu_hits, retry_hits)

## B is also Dodge: however often it is mashed it only selects MAIN MENU, and A then confirms.
func _check_pad_b(results: AshResultsScreen, main_menu: Button, other: Button, menu_hits: Array, retry_hits: Array) -> void:
	var menu_before := int(menu_hits[0])
	var retry_before := int(retry_hits[0])
	other.grab_focus()
	results.set("_shown_msec", Time.get_ticks_msec())
	await _pad_tap(JOY_BUTTON_B)
	_check(root.gui_get_focus_owner() == other, "pad B does nothing during the grace")
	results.set("_shown_msec", Time.get_ticks_msec() - 1000)
	for i in 6:
		await _pad_tap(JOY_BUTTON_B)
	_check(menu_hits[0] == menu_before and retry_hits[0] == retry_before and results.visible, "mashed pad B never leaves Results")
	_check(root.gui_get_focus_owner() == main_menu, "pad B selects Main Menu")
	await _pad_tap(JOY_BUTTON_A)
	_check(menu_hits[0] == menu_before + 1 and retry_hits[0] == retry_before, "pad A then goes to the main menu")

## A real death with B mashed from the last moment of the fight until well past the grace.
func _check_mash_through_run_end(arena: Node) -> void:
	arena.set("dead", false)
	await _pad_tap(JOY_BUTTON_B)
	arena.call("_on_player_died")
	var until := Time.get_ticks_msec() + 1600
	while Time.get_ticks_msec() < until:
		await _pad_tap(JOY_BUTTON_B)
	var results: AshResultsScreen = arena.get("results")
	_check(current_scene == arena and results.visible, "mashing pad B through a death stays on its Results")
	_check(root.gui_get_focus_owner() == results.restart_button, "Main Menu is selected, waiting for A")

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
	Input.parse_input_event(r)
	await process_frame
	await process_frame
	_check(is_instance_valid(arena) and current_scene == arena and not bool(arena.get("finished")), "R restarts nothing")

	var results := AshResultsScreen.new()
	root.add_child(results)
	results.show_results({"outcome": "DEFEAT", "time": 3.0, "damage_taken": 24.0})
	_check((results.rows["damage"] as Label).text == "24", "damage tile shows damage_taken")
	var damage_caption_found: bool = false
	for child: Node in results.tile_of("damage").find_children("*", "Label", true, false):
		if (child as Label).text == "DAMAGE TAKEN":
			damage_caption_found = true
	_check(damage_caption_found, "damage tile caption explicitly reads DAMAGE TAKEN")
	_check(results.restart_button.text == "MAIN MENU" and results.menu_button.text == "RETRY", "normal defeat keeps loadout out of results")
	var wave_row: Control = results.tile_of("wave")
	_check(wave_row.get_index() == 0, "defeat prioritizes wave reached first in the tile grid")
	var restart_hits := [0]
	var menu_hits := [0]
	var retry_hits := [0]
	results.restart_requested.connect(func() -> void: restart_hits[0] += 1)
	results.menu_requested.connect(func() -> void: menu_hits[0] += 1)
	results.retry_requested.connect(func() -> void: retry_hits[0] += 1)
	results.set("_shown_msec", Time.get_ticks_msec() - 1000)
	results.restart_button.pressed.emit()
	results.menu_button.pressed.emit()
	_check(restart_hits[0] == 0 and menu_hits[0] == 1 and retry_hits[0] == 1, "normal defeat actions do not open loadout")
	results.show_results({"outcome": "DEFEAT", "time": 3.0})
	await _check_results_input(results, menu_hits, retry_hits)
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	results.show_results({"outcome": "DEFEAT", "time": 3.0})
	_check(results.restart_button.text == "MAIN MENU" and results.menu_button.text == "RETRY", "training defeat keeps loadout editing in pause")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	results.show_results({"outcome": "VICTORY", "time": 3.0})
	_check(wave_row.get_index() == wave_row.get_parent().get_child_count() - 1, "victory keeps the established stat order")
	await _frames(2)
	await _check_pad_b(results, results.menu_button, results.restart_button, menu_hits, retry_hits)
	results.hide()
	await _check_mash_through_run_end(arena)
	IsolatedUserConfig.end()
	print("RUN_END_SMOKE %s" % ("PASS" if _failures.is_empty() else "FAIL %d" % _failures.size()))
	quit(0 if _failures.is_empty() else 1)
