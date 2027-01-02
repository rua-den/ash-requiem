extends "res://tests/playtest/garden_save_base.gd"
## UI fixtures use the real Results controls and routing signals. The sister receipt smoke
## drives title → Varkhan and asserts the first actually saved Moon / XP / Cinders on this page.

var screen: AshResultsScreen
var garden_calls := 0
var other_calls := 0

func _event(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame

func _keyboard(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	await _event(event)

func _tap_key(code: Key) -> void:
	await _keyboard(code, true)
	await _keyboard(code, false)

func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		await _event(event)

func _click(button: Button) -> void:
	var at := button.get_global_transform_with_canvas() * (button.size * 0.5)
	var hover := InputEventMouseMotion.new()
	hover.position = at
	root.push_input(hover, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = down
		root.push_input(event, true)
		await process_frame

func _ready_to_act() -> void:
	var deadline := Time.get_ticks_msec() + 900
	while not screen.accepting_input() and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(screen.accepting_input(), "a fresh confirmation is available")

func _settle() -> void:
	for i in 4:
		await process_frame

func _text(container: Control) -> String:
	var words := ""
	for label: Label in container.find_children("*", "Label", true, false):
		if label.is_visible_in_tree():
			words += label.text + "|"
	return words

func _geometry(label: String) -> void:
	var view := root.get_visible_rect()
	var page := screen.progression
	_check(page.is_visible_in_tree() and page.get_global_rect().is_equal_approx(view)
		and not screen.title_label.is_visible_in_tree() and not screen.hero.is_visible_in_tree(), label + " distinct full page; no Results or hero behind it")
	_check(view.encloses(page.back.get_global_rect()) and (not page.advance.visible or view.encloses(page.advance.get_global_rect()))
		and page.scroll.get_global_rect().end.y <= page.back.get_global_rect().position.y, label + " footer cannot overlap updates")
	for section: Control in page.body.get_children():
		_check(section.get_global_rect().end.x <= page.scroll.get_global_rect().end.x + 1, label + " no horizontal clipping")

func _run() -> void:
	IsolatedUserConfig.begin("w5_screen")
	_setup("w5_ui")
	VeyrChapter.save_path = _veyr_path
	GardenChapter.save_path = _save_path
	screen = AshResultsScreen.new()
	root.add_child(screen)
	screen.garden_requested.connect(func() -> void: garden_calls += 1)
	screen.retry_requested.connect(func() -> void: other_calls += 1)
	screen.restart_requested.connect(func() -> void: other_calls += 1)
	screen.menu_requested.connect(func() -> void: other_calls += 1)
	var mastery := {&"katana": {"xp_before": 56, "xp_after": 63, "xp_delta": 7, "rank_before": 0, "rank_after": 1},
		&"twin_blades": {"xp_before": 173, "xp_after": 185, "xp_delta": 12, "rank_before": 1, "rank_after": 2}}
	var receipt := {"has_delta": true, "mode": "campaign", "weapon_unlocks": [&"gauntlets"], "weapon_mastery": mastery,
		"chapter_cinders": 40, "chapter_best": {"rank": "S", "best": "S"}, "failed": []}
	var summary := {"chapter": VeyrChapter.ID, "outcome":"VICTORY", "progression_receipt":receipt}
	var original := summary.duplicate(true)
	for dim: Vector2i in [Vector2i(1024, 576), Vector2i(1920, 1080), Vector2i(1280, 720)]:
		root.size = dim
		screen.show_results(summary)
		await _settle()
		_check(screen.garden_button.has_focus() and not screen.review_button.visible and "MASTERY" not in _text(screen._results_page), "%s no legacy rank block" % dim)
		var routed := garden_calls
		await _ready_to_act()
		await _click(screen.garden_button)
		await _settle()
		_geometry("pointer %s" % dim)
		_check(screen.progression.advance.has_focus() and garden_calls == routed, "forward choice awaits its second confirmation")
		var words := _text(screen.progression)
		_check("WEAPON UNLOCKED · MOON (Gauntlets)" in words and "Varkhan" in words and "Seal I" in words
			and "Campaign → Weapons" in words and "56 → 63 XP" in words and "173 → 185 XP" in words
			and "+40 Cinders" in words and "New chapter best · S" in words, "all actual receipt groups remain readable")
		await _click(screen.progression.advance)
		_check(screen.progression.visible and garden_calls == routed, "rapid double pointer does not skip")
		await _pad(JOY_BUTTON_B)
		await _settle()
		_check(not screen.progression.visible and screen.garden_button.has_focus() and garden_calls == routed, "pad Back restores selected Continue")
		await _ready_to_act()
		await _keyboard(KEY_ENTER, true)
		await _keyboard(KEY_ENTER, false)
		await _settle()
		_check(screen.progression.visible and garden_calls == routed, "keyboard opens page once")
		await _keyboard(KEY_ENTER, true)
		var until := Time.get_ticks_msec() + 710
		while Time.get_ticks_msec() < until:
			await process_frame
		_check(not screen.accepting_input() and garden_calls == routed, "held confirm through the page grace cannot route")
		await _keyboard(KEY_ENTER, false)
		await _settle()
		await _ready_to_act()
		await _pad(JOY_BUTTON_A)
		_check(garden_calls == routed + 1 and not screen.progression.visible and other_calls == 0, "fresh gamepad accept dispatches only original Garden")
		await _pad(JOY_BUTTON_A)
		_check(garden_calls == routed + 1, "duplicate confirm after dispatch cannot route twice")
	_check(summary == original, "UI never edits the run summary or its receipt")
	_veyr_untouched("all three navigation cycles")
	# Existing non-forward actions stay direct. Only scored gains offer optional review.
	var score := {"has_delta": true, "mode":"lab", "score_cinders": 18, "style_mastery":{"edge": {"xp": 7, "total": 67, "rank_before": 0, "rank": 1}},
		"record":{"board":"lab", "place":2, "is_new_best":false, "best":{"rank":"A","time":24}}}
	screen.show_results({"outcome":"DEFEAT", "progression_receipt":score})
	await _settle()
	_check(screen.review_button.visible and screen.restart_button.has_focus(), "scored review optional, default Main Menu unchanged")
	var original_binding := InputSettings.current_key("attack")
	_check(InputSettings.set_binding("attack", KEY_F8).is_empty(), "synthetic attack rebound for UI test")
	await _ready_to_act()
	screen.review_button.grab_focus()
	await _tap_key(KEY_F8)
	await _settle()
	_check(screen.progression.visible and not screen.progression.advance.visible and screen.progression.back.has_focus()
		and "+18 Cinders" in _text(screen.progression) and "EDGE MASTERY" in _text(screen.progression)
		and "Placed #2" in _text(screen.progression) and "New best:" not in _text(screen.progression), "remapped accept opens scored, no false best")
	await _ready_to_act()
	await _tap_key(KEY_F8)
	_check(not screen.progression.visible and screen.review_button.has_focus(), "Done using remapped key returns to same optional control")
	InputSettings.set_binding("attack", original_binding)
	await _ready_to_act()
	await _click(screen.retry_button)
	_check(other_calls == 1 and not screen.progression.visible, "Retry direct even with genuine saved gains")
	screen.show_results({"outcome":"VICTORY", "chapter":VeyrChapter.ID, "progression_receipt":receipt})
	await _ready_to_act()
	await _click(screen.restart_button)
	_check(other_calls == 2 and not screen.progression.visible, "Replay direct even with a new chapter award")
	await _click(screen.menu_button)
	_check(other_calls == 3 and not screen.progression.visible, "Main Menu remains direct")
	# Cold/failed previews must not advertise mastery or a stale award. Route failure remains visible.
	var before := garden_calls
	screen.show_results({"chapter":VeyrChapter.ID,"outcome":"VICTORY", "progression_receipt":{"has_delta":false,"failed":[&"weapon_mastery"]}})
	await _settle()
	_check(not screen.review_button.visible and "could not be saved" in _text(screen._results_page), "failure-only never invents a review or award")
	await _ready_to_act()
	await _click(screen.garden_button)
	_check(garden_calls == before + 1 and not screen.progression.visible, "zero delta goes straight to selected route")
	screen.show_notice("GARDEN SAVE ERROR / TRY AGAIN")
	_check(screen._chapter_action_hint.is_visible_in_tree() and screen._chapter_action_hint.text.begins_with("GARDEN SAVE ERROR"), "route failure stays actionable on original Results")
	screen.free()
	_wipe()
	IsolatedUserConfig.end()
	_finish("W5_PROGRESSION_SCREEN")
