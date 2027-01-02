extends "res://tests/playtest/r2_training_skill_details_smoke.gd"
## Native-only observer. Source checkout must remain identical to the recorded product.
## Empty or headless screenshots are not visual evidence. No test hooks in the game.

const WEAPONS: Array[StringName] = [&"katana", &"gauntlets", &"twin_blades", &"chain_whip", &"bow"]
const DIMS: Array[Vector2i] = [Vector2i(1024, 576), Vector2i(1920, 1080), Vector2i(1280, 720)]
var output: String = OS.get_environment("ASH_CAPTURE_DIR")
var phase: String = OS.get_environment("ASH_PHASE")
var receipts: Array = []

func _capture_series(surface: String, state: String, host: Control) -> void:
	for dim: Vector2i in DIMS:
		root.size = dim
		await _settle(6)
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		var real := DisplayServer.get_name() == "X11" and root.size == dim and img != null and not img.is_empty() and img.get_size() == dim
		_check(real, "%s/%s native X11 %s actual viewport pixels" % [surface, state, dim])
		if not real:
			return
		var tag := "%s-%s-%dx%d" % [surface, state, dim.x, dim.y]
		_check(img.save_png(output.path_join(tag + ".png")) == OK, "write " + tag)
		var glyphs: Dictionary = {}
		var viewport_size: Vector2 = root.get_visible_rect().size
		var factor := Vector2(dim) / viewport_size
		for child: Node in host.find_children("*", "Control", true, false):
			if not (child is AshIcon) or not (child as AshIcon).is_visible_in_tree():
				continue
			var glyph: AshIcon = child as AshIcon
			if not (str(glyph.name).contains("Glyph")):
				continue
			var rect: Rect2 = glyph.get_global_rect()
			var path := str(host.get_path_to(glyph))
			glyphs[path] = {"id": str(glyph.kind), "bounds_px": [rect.position.x * factor.x, rect.position.y * factor.y,
				rect.size.x * factor.x, rect.size.y * factor.y], "focus": glyph.focus_mode, "mouse": glyph.mouse_filter}
		_check((not glyphs.is_empty()) == (phase == "after"), "%s %s shows only revision-appropriate real skill glyphs" % [tag, phase])
		receipts.append({"surface": surface, "state": state, "name": tag + ".png", "width": dim.x, "height": dim.y,
			"focus": str(root.gui_get_focus_owner().name) if root.gui_get_focus_owner() else "", "glyphs": glyphs})
		print("W5_NATIVE frame=", tag, " phase=", phase, " glyphs=", glyphs.size())

func _title() -> Node:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.tutorial = false
	PlaytestSession.endless = false
	PlaytestSession.intro_seen = true
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	await scene_changed
	await _settle(8)
	return current_scene

func _surfaces(menu: Node) -> void:
	await _click(menu.get("_armory_button"))
	var armory: AshArmory = menu.armory
	await _click(armory.progress_button)
	_check(armory.visible and armory.progress.is_visible_in_tree(), "real title -> Armory -> Skills")
	for id: StringName in WEAPONS:
		var idx: int = armory.entry_ids.find(id)
		await _click(armory.entry_buttons[idx])
		_check(armory.selected_id == id and armory.progress.weapon.id == id, "Armory selected " + str(id))
		# Skill A and B are above upgrade; don't preserve a stale scroll after changing entry.
		armory._progress_scroll.scroll_vertical = 0
		await _capture_series("armory", str(id), armory.progress)
	await _pad(JOY_BUTTON_B)
	await _pad(JOY_BUTTON_B)
	_check(not armory.visible, "pad returns to title from skills")
	await _click(menu.training_button)
	var picker: AshR2TrainingPicker = menu.training_picker
	await _click(picker.weapon_buttons[1][&""])
	for id: StringName in WEAPONS:
		await _click(picker.weapon_buttons[0][id])
		for changed: bool in [false, true]:
			if changed:
				await _click(picker._alternate_buttons[0])
			var chosen: StringName = AshR2SkillCatalog.alternate_id(id) if changed else &""
			_check(_match(picker, 0, id, chosen) and _layout(picker), "Training authored comparison + layout " + str(id))
			await _capture_series("picker", str(id) + ("-alternate" if changed else "-original"), picker)
		# Toggle with keyboard rather than resetting data. Earning a third slot is not allowed.
		await _key_ui(KEY_ENTER)
	await _pad(JOY_BUTTON_B)
	_check(not picker.visible and root.gui_get_focus_owner() == menu.training_button, "training Back returns title focus")

func _training_hud(first: StringName, second: StringName) -> void:
	var menu: Node = await _title()
	await _click(menu.training_button)
	var picker: AshR2TrainingPicker = menu.training_picker
	await _click(picker.weapon_buttons[1][&""])
	await _click(picker.weapon_buttons[0][first])
	await _click(picker.weapon_buttons[1][second])
	await _click(picker._alternate_buttons[1])
	await _click(picker.confirm_button)
	for tick: int in 300:
		if is_instance_valid(current_scene) and current_scene.scene_file_path == PlaytestSession.ARENA_SCENE and current_scene.get("ready_ok"):
			break
		await process_frame
	var arena := current_scene
	_check(arena != null and AshR2TrainingSession.active_for(arena), "actual confirmed prototype")
	if arena == null or not AshR2TrainingSession.active_for(arena):
		return
	await _settle(12)
	var player: Node = arena.get("player")
	var hud: Node = arena.get("hud")
	var cards: Control = hud.get("skill_slots")
	_check(player.active_weapon().id == first and cards.data.size() == 2 and player.skills.skill(0).id == AshSkillSet.for_weapon(player.active_weapon()).a.id,
		"original A/B in active " + str(first))
	await _capture_series("hud", str(first) + "-original", cards)
	# Feed actual combat input in the focused game viewport, not set_loadout/display stubs.
	await _key_ui(KEY_TAB)
	await _settle(8)
	var chosen: StringName = AshR2SkillCatalog.alternate_id(second)
	var slot: int = AshR2SkillCatalog.alternate_slot(second)
	_check(player.active_weapon().id == second and player.skills.skill(slot).id == chosen and cards.data[slot].name == player.skills.skill(slot).display_name,
		"accepted weapon swap presents actual training alternate " + str(chosen))
	await _capture_series("hud", str(second) + "-alternate", cards)
	if second == &"bow":
		await _key_ui(KEY_N)
		_check(cards.status_text(0).ends_with("s"), "accepted remapped bow A starts real cooldown")
		await _capture_series("hud", "bow-cooldown", cards)

func _story() -> void:
	# The actual Veyr scene F6 entry creates its in-memory chapter, without writing to disk.
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	await scene_changed
	await _settle(16)
	var arena := current_scene
	var hud: Node = arena.get("hud")
	var cards: Control = hud.get("skill_slots")
	_check(PlaytestSession.is_campaign() and arena.player.active_weapon().id == &"katana"
		and cards.status_text(1) == "LOCKED", "clean Veyr actual Vesper locked B, no alternate leaked")
	await _capture_series("story", "veyr-original-locked", cards)

func _glyph_witness() -> void:
	if phase != "after":
		return
	var chart := SubViewport.new()
	chart.size = Vector2i(96, 96)
	chart.disable_3d = true
	chart.transparent_bg = true
	chart.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(chart)
	var ids: Array[StringName] = []
	for weapon: StringName in WEAPONS:
		var def := WeaponRegistry.get_def(weapon)
		for skill: AshSkillDef in AshSkillSet.for_weapon(def).list():
			ids.append(skill.id)
		ids.append(AshR2SkillCatalog.alternate_id(weapon))
	ids.append(&"intentional_unknown")
	for i: int in ids.size():
		var glyph := AshIcon.make(&"", 24, Color.WHITE)
		glyph.call("set_skill", ids[i])
		glyph.position = Vector2((i % 4) * 24, floori(i / 4.0) * 24)
		glyph.size = Vector2(24,24)
		chart.add_child(glyph)
	await _settle(4)
	await RenderingServer.frame_post_draw
	var pic := chart.get_texture().get_image()
	_check(pic != null and pic.get_size() == Vector2i(96,96) and pic.save_png(output.path_join("neutral-glyphs-24u.png")) == OK,
		"isolated original 24-unit native raster proof")
	var file := FileAccess.open(output.path_join("neutral-glyphs-order.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(ids))
	file.close()
	chart.queue_free()

func _run() -> void:
	_check(phase in ["before","after"] and not output.is_empty(), "explicit phase and artifact folder")
	IsolatedUserConfig.begin("w5_icon_native")
	InputSettings.reset_to_defaults()
	_check(InputSettings.set_binding("skill_1", KEY_N).is_empty(), "actual isolated N bind")
	GameSettings.set_display({"window_mode": GameSettings.MODE_WINDOWED, "resolution": "1280x720"})
	WeaponRegistry.save_loadout([&"katana", &"gauntlets"])
	PlaytestSession.fixed_seed = 61
	seed(61)
	var menu: Node = await _title()
	var paths: Array[String] = [InputSettings.config_path, WeaponRegistry.config_path, CharacterRegistry.config_path,
		SkillProfile.config_path, AshWeaponMastery.save_path, RunRecords.config_path, VeyrChapter.save_path]
	var before: Dictionary = _snapshot(paths)
	await _surfaces(menu)
	for index: int in WEAPONS.size():
		await _training_hud(WEAPONS[index], WEAPONS[(index + 1) % WEAPONS.size()])
	await _story()
	await _glyph_witness()
	var matches: bool = before == _snapshot(paths)
	_check(matches, "all input, campaign, loadout, character, skill, mastery and record bytes untouched")
	var file := FileAccess.open(output.path_join("frames.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"sha": OS.get_environment("PRODUCT_SHA"), "phase": phase, "platform": OS.get_name(),
		"display": DisplayServer.get_name(), "renderer": RenderingServer.get_video_adapter_name(), "godot": Engine.get_version_info().string,
		"protected_saves_unchanged": matches, "frames": receipts}, "  "))
	file.close()
	IsolatedUserConfig.end()
	_finish("W5_NATIVE_ICON_REVIEW")
