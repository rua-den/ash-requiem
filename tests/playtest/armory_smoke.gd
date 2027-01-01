extends SceneTree

# Armory smoke: opens from the main menu, lists every weapon and character, builds a 3D preview and a stat sheet
# for each, rotate/zoom move the camera, back returns to the menu, cycling entries leaks no nodes.
#   godot --headless --path . --script res://tests/playtest/armory_smoke.gd

var _fails := 0
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_fails += 1
		print("ARMORY_SMOKE FAIL ", label)

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _cycle(armory: AshArmory) -> void:
	for t in [AshArmory.Tab.WEAPONS, AshArmory.Tab.CHARACTERS]:
		armory.set_tab(t)
		for id in armory.entry_ids.duplicate():
			armory.select(id)
			await _frames(2)

func _hint_words(armory: AshArmory) -> Array[String]:
	var words: Array[String] = []
	for hint: Node in armory._hint_bar.get_children():
		if not hint.is_queued_for_deletion():
			words.append((hint.get_child(-1) as Label).text)
	return words

func _run() -> void:
	IsolatedUserConfig.begin("armory")
	var menu: Node = (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _frames(3)
	var buttons: Array = menu.buttons
	var expected := 9
	_check(buttons.filter(func(b: Button) -> bool: return b.text == "CAMPAIGN").size() == 1, "menu has a distinct Campaign entry")
	_check(buttons.size() == expected, "menu has %d buttons (got %d)" % [expected, buttons.size()])
	_check(buttons.filter(func(b: Button) -> bool: return b.text == "TRAINING").is_empty(), "menu has no standalone Training entry")
	var armory_button: Button = menu.get("_armory_button")
	_check(armory_button.text == "ARMORY", "ARMORY button is present")
	armory_button.pressed.emit()
	await _frames(3)
	var armory: AshArmory = menu.armory
	_check(armory.visible, "armory visible after pressing ARMORY")
	_check(armory.tab == AshArmory.Tab.WEAPONS, "opens on the weapons tab")

	var weapon_ids := WeaponRegistry.available_ids()
	_check(weapon_ids.has(&"bow") and weapon_ids.size() >= 5, "all weapons registered incl. bow (%d)" % weapon_ids.size())
	_check(armory.entry_ids == weapon_ids, "weapon list matches the registry")
	armory.set_tab(AshArmory.Tab.CHARACTERS)
	_check(armory.entry_ids == [&"ronin", &"kagari"], "Armory lists exactly Kane and Kagari")
	_check(armory.entry_buttons.size() == 2 and armory.entry_buttons[0].text == "KANE" and armory.entry_buttons[1].text == "KAGARI", "Armory uses the two fighter names")

	_check(armory.entry_buttons[0].get_node_or_null("Thumb") != null, "list rows carry a thumbnail tile")
	_check(AshArmory.short_text("First sentence. Second sentence that is dropped.", 80) == "First sentence." and AshArmory.short_text("one two three four five", 12).ends_with("…"), "flavour text is capped to one short line")

	for t in [AshArmory.Tab.WEAPONS, AshArmory.Tab.CHARACTERS]:
		armory.set_tab(t)
		await _frames(2)
		for id in armory.entry_ids.duplicate():
			armory.select(id)
			await _frames(2)
			var tag := "%s/%s" % ["weapon" if t == AshArmory.Tab.WEAPONS else "character", id]
			_check(armory.stage.turntable.get_child_count() > 0, tag + ": 3D preview built")
			_check(armory.stage.base_distance > 0.05 and armory.stage.base_distance < 100.0, tag + ": framed (%.2f)" % armory.stage.base_distance)
			_check(armory.name_label != null and armory.name_label.text != "", tag + ": name filled")
			var ranged: bool = t == AshArmory.Tab.WEAPONS and WeaponRegistry.get_def(id).is_ranged()
			var expected_bars: int = 4 if ranged else 5
			var bars: int = 0
			for child: Node in armory.sheet.get_children():
				if child is GridContainer and child.get_child_count() >= 2 and child.get_child(1) is AshStatWidgets.RatingBar:
					bars = child.get_child_count() / 2
			_check(bars == expected_bars, tag + ": %d rating bars (got %d)" % [expected_bars, bars])
			if t == AshArmory.Tab.WEAPONS:
				var chips: Node = armory.sheet.get_node("Chips")
				var range_chip: PanelContainer = chips.get_child(3) as PanelContainer
				var value: String = (range_chip.find_child("Value", true, false) as Label).text
				var caption: String = (range_chip.find_child("Caption", true, false) as Label).text
				if ranged:
					_check(caption == "RANGED ATTACK" and value == "Projectile" and range_chip.tooltip_text.contains("flight"), tag + ": projectile flight is not labelled as a numeric melee reach")
				else:
					_check(caption == "MELEE REACH" and value.ends_with("m"), tag + ": melee reach remains numerical and explicitly labelled")
			if t == AshArmory.Tab.CHARACTERS and SkinRegistry.resolve(CharacterRegistry.get_def(id)) != null:
				_check(armory.stage.is_idle_playing(), tag + ": idle clip plays")
			_check(armory.sheet.get_child_count() >= 6, tag + ": detail rows filled")

	# Camera responds to drag / wheel, reset restores.
	armory.set_tab(AshArmory.Tab.WEAPONS)
	await _frames(2)
	var stage := armory.stage
	var before := stage.camera.global_position
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.relative = Vector2(40, 12)
	stage._gui_input(drag)
	var dragged := stage.camera.global_position
	_check(not dragged.is_equal_approx(before), "drag rotates the camera")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.factor = 1.0
	stage._gui_input(wheel)
	_check(stage.camera.global_position.length() < dragged.length() - 0.0001, "wheel up zooms in")
	stage.zoom_view(-50.0)
	_check(stage.zoom <= AshArmoryStage.MAX_ZOOM + 0.0001, "zoom is clamped")
	var key_r := InputEventKey.new()
	key_r.keycode = KEY_R
	key_r.pressed = true
	armory._input(key_r)
	_check(is_equal_approx(stage.zoom, 1.0) and is_equal_approx(stage.yaw, stage.default_yaw), "R resets the view")
	var spin_before := stage.turntable.rotation.y
	await create_timer(0.3).timeout
	_check(not is_equal_approx(stage.turntable.rotation.y, spin_before), "turntable auto-rotates")

	# Keyboard: Right switches tab, Down moves selection, Esc goes back.
	armory._input(_action_event("ui_right"))
	_check(armory.tab == AshArmory.Tab.CHARACTERS, "ui_right switches to characters")
	armory._input(_action_event("ui_left"))
	_check(armory.tab == AshArmory.Tab.WEAPONS, "ui_left switches back to weapons")

	# The right card turns to the weapon's skills: accept on its row opens it, cancel only turns it back.
	_check(_hint_words(armory).has("Skills") and armory.progress_button.visible, "weapons advertise Skills")
	armory.entry_buttons[0].grab_focus()
	armory._input(_action_event("ui_accept"))
	await _frames(2)
	_check(armory.progress.is_visible_in_tree(), "accept on a weapon opens its skills card")
	for id in armory.entry_ids.duplicate():
		armory.select(id)
		await _frames(2)
		_check(armory.progress.is_visible_in_tree() and armory.progress.name_label.text == WeaponRegistry.get_def(id).display_name, "weapon/%s: skills card follows the list" % id)
	armory._input(_action_event("ui_cancel"))
	await _frames(2)
	_check(armory.visible and not armory.progress.is_visible_in_tree(), "cancel turns the card back without leaving the Armory")
	armory.set_tab(AshArmory.Tab.CHARACTERS)
	await _frames(2)
	_check(not _hint_words(armory).has("Skills") and not armory.progress_button.visible, "fighters offer no Skills")
	armory.set_tab(AshArmory.Tab.WEAPONS)
	await _frames(2)

	# No node leaks over repeated full cycles (first pass warms caches).
	await _cycle(armory)
	await _frames(3)
	var baseline := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	await _cycle(armory)
	await _cycle(armory)
	await _frames(3)
	var after := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_check(after <= baseline + 2, "no node leak across cycles (%d -> %d)" % [baseline, after])

	armory._input(_action_event("ui_cancel"))
	await _frames(2)
	_check(not armory.visible, "Esc closes the armory")
	_check(menu._box.visible, "main menu column visible again")
	_check(root.gui_get_focus_owner() == armory_button, "focus returns to ARMORY button")
	menu.queue_free()
	await _frames(2)
	IsolatedUserConfig.end()
	print("ARMORY_SMOKE %s checks=%d fails=%d" % ["FAILED" if _fails > 0 else "OK", _checks, _fails])
	quit(1 if _fails > 0 else 0)

func _action_event(name: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = name
	event.pressed = true
	return event
