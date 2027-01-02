extends "res://tests/playtest/support/r2_training_harness.gd"
## Authored identities observed at the actual HUD, Armory and Training UI boundaries.
## A name, action ID, slot index or weapon icon is not an identity for the equipped skill.

const SKILLS := {
	&"katana": [&"katana_riposte", &"katana_single_point", &"katana_epitaph_cut", 1],
	&"gauntlets": [&"gauntlets_armor_break", &"gauntlets_quake", &"gauntlets_anvil_gate", 1],
	&"twin_blades": [&"twin_blades_pass", &"twin_blades_ash_frost_ring", &"twin_blades_cross_weave", 0],
	&"chain_whip": [&"chain_whip_hook_pull", &"chain_whip_cyclone", &"chain_whip_reave_line", 1],
	&"bow": [&"bow_scatter", &"bow_piercing", &"bow_twin_rail", 0],
}

func _protected() -> Dictionary:
	var snapshot: Dictionary = {}
	for path: String in [InputSettings.config_path, WeaponRegistry.config_path, CharacterRegistry.config_path,
			SkillProfile.config_path, AshWeaponMastery.save_path, RunRecords.config_path, "user://veyr_r03.cfg"]:
		snapshot[path] = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else null
	return snapshot

func _readable_icon(parent: Node, node_name: String, expected: StringName) -> void:
	var icon := parent.find_child(node_name, true, false) as AshIcon
	_check(icon != null and icon.is_visible_in_tree() and icon.kind == expected, "%s visibly represents %s" % [node_name, expected])
	if icon != null:
		_check(icon.focus_mode == Control.FOCUS_NONE and icon.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"%s cannot become an extra focus/click target" % node_name)
		_check(minf(icon.size.x, icon.size.y) >= 15.0, "%s has a readable drawing area" % node_name)

func _unknown() -> void:
	var probe := AshIcon.make(&"")
	if not probe.has_method("set_skill"):
		_check(false, "unknown/empty skill IDs need an explicit neutral glyph, never a weapon or a stale prior skill")
	else:
		probe.call("set_skill", &"bow_scatter")
		var original: StringName = probe.kind
		probe.call("set_skill", &"not_an_authored_skill")
		var unknown: StringName = probe.kind
		probe.call("set_skill", &"")
		_check(original == &"bow_scatter" and unknown == probe.kind and unknown != &"" and unknown != original,
			"missing and invalid skills share a neutral nonempty fallback after a valid skill")
	probe.free()

func _click(button: Button) -> void:
	var at: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	var hover := InputEventMouseMotion.new()
	hover.position = at
	root.push_input(hover, true)
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = at
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		root.push_input(click, true)
		await process_frame
	await _frames(2)

func _menu_surfaces() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	await _frames(6)
	var menu: Node = current_scene
	await _click(menu.get("_armory_button"))
	await _frames(3)
	var armory: AshArmory = menu.armory
	await _click(armory.progress_button)
	await _frames(2)
	for id: StringName in SKILLS:
		armory.select(id)
		await _frames(2)
		for i: int in 2:
			var slot: String = "a" if i == 0 else "b"
			var card: Dictionary = armory.progress.skill_cards[slot]
			var skill: AshSkillDef = AshSkillSet.for_weapon(WeaponRegistry.get_def(id)).list()[i]
			_readable_icon(card.panel, "SkillGlyph", SKILLS[id][i])
			_check(armory.progress.is_visible_in_tree() and (card.title as Label).text.contains(skill.display_name)
				and (card.body as Label).text == skill.description and not (card.cooldown as Label).text.is_empty(),
				"Armory retains authored identity, description and cooldown for %s" % skill.id)
	armory.close()
	await _click(menu.training_button)
	await _frames(3)
	var picker: AshR2TrainingPicker = menu.training_picker
	picker.choose_weapon(1, &"")
	for id: StringName in SKILLS:
		picker.choose_weapon(0, id)
		var row: Array = SKILLS[id]
		var alt_slot: int = row[3]
		picker.weapon_buttons[0][id].grab_focus()
		for switched: bool in [false, true, false]:
			picker.choose_alternate(id, row[2] if switched else &"")
			await _frames(2)
			for i: int in 2:
				var expected: StringName = row[2] if switched and i == alt_slot else row[i]
				var letter: String = "A" if i == 0 else "B"
				_readable_icon(picker, "Slot1Glyph" + letter, expected)
				_readable_icon(picker.detail_panel, "Current" + letter + "Glyph", expected)
			_readable_icon(picker.detail_panel, "ReplacementGlyph", row[alt_slot] if switched else row[2])
			_check(root.gui_get_focus_owner() == picker.weapon_buttons[0][id],
				"inspecting %s does not move focus" % id)
	picker.weapon_buttons[1][&""].grab_focus()
	await _frames(2)
	for name_: String in ["Slot2GlyphA", "Slot2GlyphB", "CurrentAGlyph", "CurrentBGlyph", "ReplacementGlyph"]:
		var icon := picker.find_child(name_, true, false) as AshIcon
		_check(icon != null and not icon.is_visible_in_tree(), "empty optional slot clears stale %s" % name_)
	picker.close()
	menu.queue_free()
	await _frames(2)

func _check_hud(weapon: StringName, alternate: bool) -> void:
	var cards: Control = _arena.hud.skill_slots
	var row: Array = SKILLS[weapon]
	var state: Array = _player.skills.hud_state()
	_check(state.size() == 2 and cards.get("data").size() == 2, "real HUD holds exactly A and B")
	for i: int in 2:
		var expected: StringName = row[2] if alternate and i == int(row[3]) else row[i]
		var skill: AshSkillDef = _player.skills.skill(i)
		var state_slot: Dictionary = state[i]
		_check(skill.id == expected and state_slot.get("id", &"") == expected and state_slot.name == skill.display_name,
			"actual equipped %s identity and name reach HUD" % expected)
		_readable_icon(cards, "SkillGlyphA" if i == 0 else "SkillGlyphB", expected)
		_check(cards.get("keys")[i] == InputSettings.get_binding_text("skill_%d" % (i + 1))
			and cards.call("status_text", i) == "READY", "binding and READY retained for %s" % expected)

func _story_after_training() -> void:
	# Last Training run had Epitaph Cut equipped on Vesper B. Load the actual
	# authored Veyr scene through its stock F6/in-memory entry; no chapter write.
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	await scene_changed
	await _frames(12)
	var arena: Node = current_scene
	var player: Node = arena.get("player")
	var cards: Control = arena.hud.skill_slots
	_check(PlaytestSession.is_campaign() and not AshR2TrainingSession.active_for(arena)
		and player.weapon_loadout.ids() == [&"katana"], "clean Story uses only Vesper after alternate Training")
	_readable_icon(cards, "SkillGlyphA", &"katana_riposte")
	_readable_icon(cards, "SkillGlyphB", &"katana_single_point")
	_check(cards.call("status_text", 0) == "READY" and cards.call("status_text", 1) == "LOCKED",
		"Story's original A stays ready and the B icon stays explicitly locked")
	arena.queue_free()
	await _frames(2)
	CampaignBook.reset()

func _run() -> void:
	IsolatedUserConfig.begin("w5_skill_icon_consistency")
	InputSettings.reset_to_defaults()
	# The stock prototype harness sets Normal on entry; seed that identical config before hashing.
	GameSettings.set_difficulty(&"normal")
	_check(InputSettings.set_binding("skill_1", KEY_N).is_empty(), "remap skill A on isolated profile")
	WeaponRegistry.save_loadout([&"katana", &"gauntlets"])
	var before_menu: Dictionary = _protected()
	_unknown()
	await _menu_surfaces()
	_check(before_menu == _protected(), "Armory and Training inspection never alter protected save hashes")
	var ids: Array = SKILLS.keys()
	for i: int in ids.size():
		var first: StringName = ids[i]
		var second: StringName = ids[(i + 1) % ids.size()]
		var loadout: Array[StringName] = [first, second]
		var choices: Dictionary = {}
		choices[second] = SKILLS[second][2]
		await _open_prototype(loadout, choices, 61, true)
		_check_hud(first, false)
		_tap(KEY_TAB)
		await _frames(4)
		_check(_player.active_weapon().id == second, "real weapon switch reaches %s" % second)
		_check_hud(second, true)
		_tap(KEY_N)
		await _frames(3)
		_check(str(_arena.hud.skill_slots.status_text(0)).ends_with("s"), "accepted real remapped A displays cooldown seconds")
		await _close_arena()
	_check(before_menu == _protected(), "Training sessions and actual weapon swaps leave protected save hashes unchanged")
	await _story_after_training()
	_check(before_menu == _protected(), "read-only campaign entry preserves protected saves")
	IsolatedUserConfig.end()
	_finish("W5_SKILL_ICON_CONSISTENCY")
