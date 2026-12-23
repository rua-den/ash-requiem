extends SceneTree

# Loadout persistence, picker rules and application timing.
#   godot --headless --path . --script res://tests/playtest/loadout_smoke.gd

const CONFIG := "user://loadout_smoke.cfg"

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

func _tap_key(keycode: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.physical_keycode = keycode
	key.pressed = true
	Input.parse_input_event(key)
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)

func _hold_enter() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.physical_keycode = KEY_ENTER
	key.pressed = true
	Input.parse_input_event(key)
	var repeated := key.duplicate() as InputEventKey
	repeated.echo = true
	Input.parse_input_event(repeated)
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)

func _tap_pad(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	var release := event.duplicate() as InputEventJoypadButton
	release.pressed = false
	Input.parse_input_event(release)

func _click(button: Button) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = button.get_global_rect().get_center()
	click.global_position = click.position
	click.pressed = true
	root.push_input(click, true)
	var release := click.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release, true)

func _accept_hint(picker: LoadoutPicker) -> String:
	# The Enter group is the third group in the existing hint row.
	var row: Node = picker._hint_bar.get_child(0)
	var group: Node = row.get_child(2)
	return (group.get_child(1) as Label).text

func _check_run_input(picker: LoadoutPicker, applied: Array, closed: Array) -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = false
	picker.open_for_run()
	_check(picker._mode_label.visible and picker._mode_label.text == "THE LAB", "Lab loadout shows The Lab")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	picker.open_for_run()
	_check(picker._mode_label.visible and picker._mode_label.text == "TRAINING", "Training loadout shows Training")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = true
	picker.open_for_run()
	_check(picker._mode_label.visible and picker._mode_label.text == "ENDLESS", "Endless loadout shows Endless")
	PlaytestSession.endless = false
	picker.open()
	_check(not picker._mode_label.visible, "pause loadout hides pre-run mode header")

	WeaponRegistry.save_loadout([&"katana", &"gauntlets"])
	picker.open_for_run()
	await _frames(3)
	_tap_key(KEY_S)
	await _frames(2)
	_check(root.gui_get_focus_owner() == picker._slot_buttons[1], "S focuses Slot 2")
	_check(_accept_hint(picker) == "FOCUS ENTER BATTLE", "card Enter hint describes moving to the CTA")
	var before := applied.size()
	_hold_enter()
	await _frames(2)
	_check(root.gui_get_focus_owner() == picker._confirm, "Enter from Slot 2 focuses Enter Battle")
	_check(applied.size() == before and picker.visible, "held Enter from card does not also confirm the draft")
	_check(_accept_hint(picker) == "CONFIRM", "CTA Enter hint describes confirmation")
	_tap_key(KEY_ENTER)
	await _frames(2)
	_check(applied.size() == before + 1 and not picker.visible and applied.back() == ["katana", "gauntlets"], "second Enter launches the two-weapon draft exactly once")
	_tap_key(KEY_ENTER)
	await _frames(2)
	_check(applied.size() == before + 1, "further Enter while hidden cannot launch twice")

	# A rebound Light Attack takes over the confirm; the old J no longer does anything.
	var input_path := InputSettings.config_path
	InputSettings.config_path = "user://loadout_smoke_input.cfg"
	InputSettings.apply_saved()
	_check(InputSettings.set_binding("attack", KEY_Y) == "", "Light Attack rebound to Y")
	picker.open_for_run()
	await _frames(2)
	picker._confirm.grab_focus()
	var launched := applied.size()
	_tap_key(KEY_J)
	await _frames(2)
	_check(applied.size() == launched and picker.visible, "literal J no longer confirms after rebinding")
	_tap_key(KEY_Y)
	await _frames(2)
	_check(applied.size() == launched + 1 and not picker.visible, "the rebound key confirms")
	InputSettings.reset_to_defaults()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSettings.config_path))
	InputSettings.config_path = input_path
	before = applied.size() - 1

	picker.open_for_run()
	await _frames(2)
	# Mouse click on the face selects a slot, then Enter on the actual arrow changes it.
	_click(picker._slot_buttons[1])
	await _frames(2)
	_check(root.gui_get_focus_owner() == picker._slot_buttons[1], "mouse click focuses Slot 2")
	picker._previous_buttons[1].grab_focus()
	_check(_accept_hint(picker) == "CHANGE WEAPON", "arrow Enter hint describes cycling")
	_tap_key(KEY_ENTER)
	await _frames(2)
	_check(picker.ids == [&"katana", &""] and root.gui_get_focus_owner() == picker._previous_buttons[1], "Enter on previous arrow empties only Slot 2")
	_check(applied.size() == before + 1 and _ids(WeaponRegistry.load_loadout()) == ["katana", "gauntlets"], "arrow Enter does not confirm or save")
	_click(picker._slot_buttons[1])
	await _frames(2)
	_tap_key(KEY_ENTER)
	await _frames(2)
	_check(root.gui_get_focus_owner() == picker._confirm, "Enter on empty Slot 2 focuses enabled launch")
	_click(picker._confirm)
	await _frames(2)
	_check(applied.size() == before + 2 and applied.back() == ["katana"] and not picker.visible, "mouse CTA confirms single-weapon draft exactly once")
	_check(_ids(WeaponRegistry.load_loadout()) == ["katana", ""], "single-weapon draft persisted without Slot 2")

	picker.open_for_run()
	await _frames(2)
	_click(picker._next_buttons[1])
	await _frames(2)
	_check(picker.ids[1] != &"" and picker.ids[0] == &"katana", "mouse arrow edits Slot 2")
	var closed_before := closed.size()
	_click(picker._back)
	await _frames(2)
	_check(closed.size() == closed_before + 1 and not picker.visible and _ids(WeaponRegistry.load_loadout()) == ["katana", ""], "mouse Back closes without persisting draft")
	picker.open_for_run()
	await _frames(2)
	_check(picker.ids == [&"katana", &""], "reopening after Back reloads saved slots")
	_tap_key(KEY_ESCAPE)
	await _frames(2)
	_check(closed.size() == closed_before + 2 and not picker.visible and applied.size() == before + 2, "Esc Back closes without confirming")

func _ids(loadout: WeaponLoadout) -> Array:
	var out: Array = []
	for def in loadout.slots:
		out.append(String(def.id) if def != null else "")
	return out

func _run() -> void:
	WeaponRegistry.config_path = CONFIG
	DirAccess.remove_absolute(CONFIG)
	var katana := WeaponRegistry.get_def(&"katana")
	var alt := katana.duplicate() as WeaponDef
	alt.id = &"katana_alt"
	alt.display_name = "Alt Katana"
	WeaponRegistry.overrides[&"katana_alt"] = alt

	# Registry basics.
	_check(WeaponRegistry.owned_ids().has(&"katana") and WeaponRegistry.owned_ids().has(&"twin_blades"), "owned_ids lists every weapon")
	_check(WeaponRegistry.available_ids().has(&"katana") and WeaponRegistry.available_ids().has(&"katana_alt"), "available_ids covers existing resources")
	_check(not WeaponRegistry.is_available(&"nonexistent"), "unknown id unavailable")

	# Default loadout tolerates missing weapons.
	var def_loadout := WeaponRegistry.load_loadout()
	_check(def_loadout.slots.size() == 2 and def_loadout.slots[0] != null and def_loadout.slots[0].id == &"katana", "default loadout starts with katana: %s" % str(_ids(def_loadout)))
	_check(def_loadout.slots[1] != null and def_loadout.is_valid(), "default loadout fills slot 2 from available weapons")

	# Save / load round trip and validation.
	_check(not WeaponRegistry.save_loadout([&"katana", &"katana"]), "duplicate slot rejected")
	_check(not WeaponRegistry.save_loadout([&"katana", &"nonexistent"]), "unavailable weapon rejected")
	_check(WeaponRegistry.is_valid_loadout_ids([&"katana"]) and WeaponRegistry.save_loadout([&"katana"]), "single-slot loadout is allowed")
	var single := WeaponRegistry.load_loadout()
	_check(_ids(single) == ["katana", ""] and single.active == 0, "single-slot reload preserves composition and active slot")
	_check(WeaponRegistry.save_loadout([&"katana_alt", &"katana"]), "valid loadout saved")
	_check(not WeaponRegistry.is_valid_loadout_ids([&"katana", &"gauntlets", &"bow"]), "three-slot ids rejected")
	var bounded := WeaponRegistry.build_loadout([&"katana", &"gauntlets", &"bow"])
	_check(bounded.slots.size() == 2 and bounded.ids() == [&"katana", &"gauntlets"], "build_loadout is capped at two slots")
	var loaded := WeaponRegistry.load_loadout()
	_check(_ids(loaded) == ["katana_alt", "katana"] and loaded.active == 0 and loaded.is_valid(), "round trip keeps slot order: %s" % str(_ids(loaded)))
	var corrupt := ConfigFile.new()
	corrupt.set_value("loadout", "slots", ["katana_alt", "katana_alt"])
	corrupt.save(CONFIG)
	_check(WeaponRegistry.load_loadout().is_valid(), "corrupt duplicate config repaired on load")
	WeaponRegistry.save_loadout([&"katana_alt", &"katana"])

	# Picker rules.
	var picker := LoadoutPicker.new()
	root.add_child(picker)
	var applied: Array = []
	picker.applied.connect(func(ids: Array) -> void: applied.append(ids))
	picker.open()
	_check(picker.ids[0] == &"katana_alt" and picker.ids[1] == &"katana", "picker opens on the saved loadout")
	_check(not picker.choose(0, &"katana"), "picker rejects the same weapon in both slots")
	_check(not picker.choose(1, &"nonexistent"), "picker rejects unavailable weapons")
	picker.cycle(1)
	_check(picker.ids[1] != picker.ids[0] and picker.is_choice_valid(), "cycling never duplicates the other slot")
	# The visible arrows change only their own slot, and never save the draft.
	picker.ids = [&"katana", &"gauntlets"] as Array[StringName]
	picker._refresh()
	await process_frame
	var primary := picker._slot_buttons[0].get_global_rect()
	var secondary := picker._slot_buttons[1].get_global_rect()
	_check(primary.end.y < secondary.position.y and primary.position.x == secondary.position.x
		and primary.size == secondary.size, "the vertically stacked cards match Up/Down slot navigation")
	var viewport_bounds := root.get_visible_rect()
	_check(viewport_bounds.encloses(primary) and viewport_bounds.encloses(secondary)
		and viewport_bounds.encloses(picker._confirm.get_global_rect()), "both weapon cards and CTA fit the viewport")
	_check(picker._cards[picker._active_slot].get_theme_stylebox("panel").border_color == AshUiTheme.GOLD
		and picker._cards[1 - picker._active_slot].get_theme_stylebox("panel").border_color != AshUiTheme.GOLD,
		"active slot has the distinct gold outline")
	for id: StringName in WeaponRegistry.ALL:
		var portrait := picker._weapon_art(id)
		_check(portrait is AtlasTexture and portrait.get_width() > 0 and portrait.get_height() > 0,
			"%s has a nonempty weapon portrait" % id)
	_check(picker._slot_buttons[0].icon is AtlasTexture and picker._slot_buttons[1].icon is AtlasTexture
		and picker._slot_buttons[0].text.is_empty() and picker._slot_buttons[1].text.is_empty(),
		"occupied slot buttons contain cropped weapon images rather than text")
	picker._slot_buttons[0].grab_focus()
	picker._next_buttons[0].pressed.emit()
	_check(picker.ids == [&"twin_blades", &"gauntlets"] and picker._active_slot == 0, "slot 1 next arrow skips the weapon in slot 2 and changes only slot 1")
	_tap_key(KEY_LEFT)
	await _frames(2)
	_check(picker.ids == [&"katana", &"gauntlets"], "left key browses the focused slot backward")
	_tap_key(KEY_DOWN)
	await _frames(2)
	_check(picker._active_slot == 1 and picker._weapon_labels[1].text == WeaponRegistry.get_def(&"gauntlets").display_name, "moving down selects slot 2 and retains its weapon name")
	picker._previous_buttons[1].pressed.emit()
	_check(picker.ids == [&"katana", &""] and picker._slot_buttons[1].icon == null
		and picker._slot_buttons[1].text == "+" and picker._weapon_labels[1].text == "Empty" and not picker._confirm.disabled, "slot 2 can cycle to empty, without changing slot 1 or disabling launch")
	_check(not picker.choose(0, &""), "slot 1 never permits an empty weapon")
	_tap_pad(JOY_BUTTON_DPAD_RIGHT)
	await _frames(2)
	_check(picker.ids == [&"katana", &"gauntlets"], "D-pad right browses the focused slot; it doesn't move the other slot")
	await _frames(1)
	_check(_ids(WeaponRegistry.load_loadout()) == ["katana_alt", "katana"], "arrow edits are a draft and do not persist without the CTA")
	picker.ids = [&"katana", &"katana_alt"] as Array[StringName]
	_check(picker.confirm() and applied.size() == 1 and applied[0] == ["katana", "katana_alt"], "confirm saves and emits applied")
	_check(_ids(WeaponRegistry.load_loadout()) == ["katana", "katana_alt"], "picker result persisted")

	# Run-mode Enter Battle is the strict save/emit boundary.
	var run_picker := LoadoutPicker.new()
	root.add_child(run_picker)
	var run_applied: Array = []
	var run_closed: Array = []
	run_picker.applied.connect(func(run_ids: Array) -> void: run_applied.append(run_ids))
	run_picker.closed.connect(func() -> void: run_closed.append(true))
	WeaponRegistry.save_loadout([&"katana", &"katana_alt"])
	run_picker.open_for_run()
	run_picker.ids = [&"bow", &"katana"] as Array[StringName]
	var before_review := _ids(WeaponRegistry.load_loadout())
	_check(not run_picker.confirm(), "public confirm remains scoped away from run mode")
	run_picker._confirm.pressed.emit()
	_check(run_applied.size() == 1 and run_closed.is_empty() and _ids(WeaponRegistry.load_loadout()) == ["bow", "katana"] and _ids(WeaponRegistry.load_loadout()) != before_review, "Enter Battle saves and applies in one press")

	picker.hide()
	await _check_run_input(run_picker, run_applied, run_closed)
	# Pause menu applies at once when the player is idle, on Resume when it is not.
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	var player: Node3D = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(player)
	player.set_loadout(WeaponRegistry.load_loadout())
	await _frames(5)
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.tutorial = false
	var pause: Node = (load("res://game/ui/pause_menu.gd") as GDScript).new()
	root.add_child(pause)
	pause.player = player
	await _frames(2)
	WeaponRegistry.save_loadout([&"katana_alt", &"katana"])
	pause._on_loadout_applied(["katana_alt", "katana"])
	_check(player.weapon_loadout.slots[0].id == &"katana_alt", "idle player gets the loadout immediately")
	player.action_runner.force_start(&"light_opener")
	WeaponRegistry.save_loadout([&"katana", &"katana_alt"])
	pause._on_loadout_applied(["katana", "katana_alt"])
	_check(player.weapon_loadout.slots[0].id == &"katana_alt", "busy player keeps the old loadout while paused")
	pause.resume()
	_check(player.weapon_loadout.slots[0].id == &"katana" and player.action_runner.current_action == null, "Resume applies the pending loadout")
	_check(pause.loadout_picker != null and pause.loadout_picker is LoadoutPicker, "pause menu owns a loadout picker")

	# Restart (a fresh arena) picks the saved loadout up.
	WeaponRegistry.save_loadout([&"katana_alt", &"katana"])
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true  # the intro card gates the encounter
	var arena: Node = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	await _frames(20)
	var arena_player: Node = arena.get("player")
	_check(arena_player != null and arena_player.weapon_loadout != null and _ids(arena_player.weapon_loadout) == ["katana_alt", "katana"], "new arena applies the saved loadout")
	_check(arena.get("pause_menu").get("loadout_picker") == null and arena.get("pause_menu").get("_loadout_button") == null, "PLAY pause has no loadout picker")

	# Controls list carries the rebinding row.
	_check(InputSettings.tracked_actions().has("weapon_switch") and InputMap.has_action("weapon_switch"), "weapon_switch is a rebindable action")

	DirAccess.remove_absolute(CONFIG)
	print("LOADOUT_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
