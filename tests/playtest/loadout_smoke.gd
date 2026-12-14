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
	# Inventory controls require an explicit replacement choice when both slots are full.
	picker.ids = [&"katana", &"katana_alt"] as Array[StringName]
	picker._slot_buttons[0].pressed.emit()
	_check(picker.ids == [&"katana", &"katana_alt"], "full slot button does not silently cycle")
	var third_button := picker._inventory_box.get_child(3) as Button # title + katana + twin_blades (alt is also listed)
	for child in picker._inventory_box.get_children():
		if child is Button and String((child as Button).text).begins_with("TWIN BLADES"):
			third_button = child as Button
	third_button.pressed.emit()
	await _frames(1)
	_check(picker._pending_id == &"twin_blades" and picker.ids == [&"katana", &"katana_alt"], "third weapon opens an explicit replace prompt without mutation")
	var prompt_focus := root.get_viewport().gui_get_focus_owner() as Button
	_check(prompt_focus != null and prompt_focus.text == "SLOT 1", "replacement prompt retains keyboard focus")
	for child in picker._replace_box.get_children():
		if child is Button and (child as Button).text == "CANCEL":
			(child as Button).pressed.emit()
	await _frames(1)
	_check(picker._pending_id == &"" and picker.ids == [&"katana", &"katana_alt"], "replace prompt cancel keeps both slots")
	var cancel_focus := root.get_viewport().gui_get_focus_owner() as Button
	_check(cancel_focus == picker._confirm, "cancel replacement restores focus to review")
	picker._remove_buttons[0].pressed.emit()
	await _frames(1)
	_check(picker.ids == [&"katana_alt", &""], "removing slot 1 promotes slot 2")
	_check(picker._remove_buttons[0].disabled, "last remaining slot cannot be removed")
	picker.ids = [&"katana", &"katana_alt"] as Array[StringName]
	_check(picker.confirm() and applied.size() == 1 and applied[0] == ["katana", "katana_alt"], "confirm saves and emits applied")
	_check(_ids(WeaponRegistry.load_loadout()) == ["katana", "katana_alt"], "picker result persisted")

	# Run-mode review is a strict save/emit boundary and never closes on success.
	var run_picker := LoadoutPicker.new()
	root.add_child(run_picker)
	var run_applied: Array = []
	var run_closed := 0
	run_picker.applied.connect(func(run_ids: Array) -> void: run_applied.append(run_ids))
	run_picker.closed.connect(func() -> void: run_closed += 1)
	WeaponRegistry.save_loadout([&"katana", &"katana_alt"])
	run_picker.open_for_run()
	run_picker.ids = [&"bow", &"katana"] as Array[StringName]
	var before_review := _ids(WeaponRegistry.load_loadout())
	_check(not run_picker.confirm(), "public confirm cannot bypass run review")
	run_picker._confirm.pressed.emit()
	_check(run_picker._reviewing and not run_picker._confirm.disabled and run_applied.is_empty() and run_closed == 0 and _ids(WeaponRegistry.load_loadout()) == before_review, "run review button does not save, apply or close")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	run_picker._input(escape)
	_check(not run_picker._reviewing and run_closed == 0, "escape from review returns to edit")
	run_picker._confirm.pressed.emit()
	run_picker._confirm.pressed.emit()
	_check(run_applied.size() == 1 and run_closed == 0 and _ids(WeaponRegistry.load_loadout()) == ["bow", "katana"], "enter battle saves and applies without closed")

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

	# Controls list carries the rebinding row.
	_check(InputSettings.tracked_actions().has("weapon_switch") and InputMap.has_action("weapon_switch"), "weapon_switch is a rebindable action")

	DirAccess.remove_absolute(CONFIG)
	print("LOADOUT_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
