extends SmokeBase
## Real main scene and Godot key events; no Windows hardware/renderer claim.

func _gui_key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
		await process_frame

func _scene(path: String, before_id: int = 0) -> Node:
	for i in 600:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.get_instance_id() != before_id and current_scene.scene_file_path == path:
			return current_scene
	return null

func _row(arena: Node) -> Dictionary:
	var out: Dictionary = {}
	for enemy: Node in arena.grunts:
		if enemy is AshLancer:  # both newer kinds extend AshGrunt: match them before it
			out["lancer"] = enemy
		elif enemy is AshBurster:
			out["burster"] = enemy
		elif enemy is AshElite:
			out["elite"] = enemy
		elif enemy is AshGrunt:
			out["grunt"] = enemy
		elif enemy is AshCaster:
			out["caster"] = enemy
	return out

func _menu_button(menu: Node, caption: String) -> Button:
	for button: Button in menu.get("_buttons"):
		if button.text == caption:
			return button
	return null

func _cycle_focus_until(target: Button, key: Key, attempts: int) -> bool:
	if target == null:
		return false
	for i in attempts:
		if root.gui_get_focus_owner() == target:
			return true
		await _gui_key(key)
	return root.gui_get_focus_owner() == target

func _scored_challenge(arena: Node, with_vow: bool) -> Node:
	var lab_hint: Label = arena.hud.controls_hint
	await _gui_key(KEY_ESCAPE)
	_check(not lab_hint.is_visible_in_tree(), "Pause hides the initial Lab controls hint")
	var challenge := _menu_button(arena.pause_menu, "3-WAVE CHALLENGE")
	var navigated := await _cycle_focus_until(challenge, KEY_S, 7)
	_check(paused and navigated, "Lab Pause keyboard exposes authored Challenge")
	if not navigated:
		return null
	await _gui_key(KEY_ENTER)
	var menu := await _scene(PlaytestSession.MENU_SCENE)
	_check(menu != null and menu.character_select.visible and PlaytestSession.mode == PlaytestSession.Mode.PLAY
		and not PlaytestSession.challenge_setup_pending and not paused,
		"Challenge leaves Lab and consumes setup handoff into the normal scored fighter picker")
	if menu == null or not menu.character_select.visible:
		return null
	var menu_id := menu.get_instance_id()
	await _gui_key(KEY_ENTER)
	await _gui_key(KEY_ENTER)
	var picker: LoadoutPicker = menu.loadout_picker
	_check(picker.visible and picker._vows.visible, "the normal scored loadout offers optional Vows")
	if not picker.visible or not picker._vows.visible:
		return null
	await _gui_key(KEY_S)
	await _gui_key(KEY_ENTER)
	_check(root.gui_get_focus_owner() == picker._confirm, "stock Enter Battle remains directly reachable")
	if with_vow:
		var vows_button := await _cycle_focus_until(picker._vows, KEY_TAB, 15)
		_check(vows_button, "Tab reaches the optional Vows action")
		if not vows_button:
			return null
		await _gui_key(KEY_ENTER)
		var vows: VowPicker = menu.vow_picker
		_check(vows.visible and not picker.visible, "optional Vows uses the existing picker")
		if not vows.visible:
			return null
		var vow_card: Button = vows._vow_buttons.get(&"early_elite")
		var reached_card := await _cycle_focus_until(vow_card, KEY_W, 7)
		_check(reached_card, "keyboard can reach Early Elite")
		if not reached_card:
			return null
		await _gui_key(KEY_ENTER)
		_check(vows.is_selected(&"early_elite"), "keyboard selects Early Elite without launching")
		if not (await _cycle_focus_until(vows._begin, KEY_S, 7)):
			_check(false, "keyboard can return to Begin with a Vow")
			return null
	await _gui_key(KEY_ENTER)
	var stock := await _scene(PlaytestSession.ARENA_SCENE, menu_id)
	_check(stock != null and stock.runner != null and not stock.training and SkillRuntime.active()
		and not paused and not PlaytestSession.endless and stock.kills == 0,
		"Launch starts a clean scored 3-wave encounter with no Lab state")
	if stock == null:
		return null
	_check(stock.hud.controls_hint.text == stock.hud.controls_hint_text(),
		"scored battle keeps normal controls without the Lab Challenge hint")
	if with_vow:
		_check(VowRun.ids() == ["early_elite"] and VowRun.multiplier() > 1.0 and VowRun.first_elite_wave() == 1,
			"the selected Vow is active and its stock banking/encounter effects are retained")
		for i in 120:
			if stock.wave == 1 and _row(stock).has("elite"):
				break
			await physics_frame
		var elite: AshElite = _row(stock).get("elite")
		_check(stock.wave == 1 and elite != null and not elite.practice_dummy,
			"Early Elite actually adds an attacking-capable elite in wave 1")
	else:
		_check(VowRun.picked.is_empty() and VowRun.ids().is_empty() and is_equal_approx(VowRun.multiplier(), 1.0),
			"direct Enter Battle keeps the normal run Vow-free")
	return stock

func _leave_for_menu(arena: Node) -> Node:
	await _gui_key(KEY_ESCAPE)
	var exit_button := _menu_button(arena.pause_menu, "MAIN MENU")
	if not (await _cycle_focus_until(exit_button, KEY_S, 9)):
		return null
	await _gui_key(KEY_ENTER)
	return await _scene(PlaytestSession.MENU_SCENE)

func _enter_lab(menu: Node) -> Node:
	await process_frame
	await process_frame
	var menu_id := menu.get_instance_id()
	var entry: Button = menu.play_button
	if root.gui_get_focus_owner() == menu.tutorial_button:
		await _gui_key(KEY_S)
	_check(root.gui_get_focus_owner() == entry, "F5 keyboard focus reaches sole Enter Lab")
	await _gui_key(KEY_ENTER)
	_check(menu.character_select.visible and PlaytestSession.is_lab(), "Enter opens Lab fighter select")
	await _gui_key(KEY_ENTER)
	await _gui_key(KEY_ENTER)
	_check(menu.loadout_picker.visible and not menu.loadout_picker._vows.visible
		and VowRun.ids().is_empty(), "Lab loadout keeps the keyboard flow without Vows")
	if not menu.loadout_picker.visible:
		return null
	await _gui_key(KEY_S)
	await _gui_key(KEY_ENTER)
	_check(root.gui_get_focus_owner() == menu.loadout_picker._confirm, "navigation reaches Enter Battle")
	await _gui_key(KEY_ENTER)
	return await _scene(PlaytestSession.ARENA_SCENE, menu_id)

func _check_lab_hint(arena: Node) -> void:
	var hint: Label = arena.hud.controls_hint
	var lines := hint.text.split("\n")
	_check(hint.is_visible_in_tree() and hint.modulate.a > 0.0 and lines.size() == 2
		and lines[0] == arena.hud.controls_hint_text()
		and lines[1].contains("Esc") and lines[1].contains("3-Wave Challenge"),
		"Lab opens with unchanged controls plus one Esc / 3-Wave Challenge line")
	var original_size := root.size
	for resolution: Vector2i in GameSettings.RESOLUTIONS.slice(0, 2):
		root.size = resolution
		await process_frame
		await process_frame
		var font := hint.get_theme_font("font")
		var font_size := hint.get_theme_font_size("font_size")
		var width := 0.0
		for line in lines:
			width = maxf(width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
		_check(root.size == resolution and hint.size.x >= width and hint.get_visible_line_count() == lines.size()
			and root.get_visible_rect().encloses(hint.get_global_rect()),
			"Lab controls and Challenge hint fit the viewport at %s" % GameSettings.resolution_text(resolution))
	root.size = original_size
	await process_frame

func _run() -> void:
	IsolatedUserConfig.begin("lab_range")
	PlaytestSession.fixed_seed = 19
	PlaytestSession.intro_seen = true
	change_scene_to_file(PlaytestSession.MENU_SCENE)
	var menu := await _scene(PlaytestSession.MENU_SCENE)
	_check(menu != null, "main scene loads")
	if menu == null:
		_quit_clean()
		return
	_check(menu.buttons.filter(func(b: Button) -> bool: return b.text == "TRAINING").is_empty(),
		"no duplicate Training button")
	var arena := await _enter_lab(menu)
	_check(arena != null and arena.ready_ok and arena.training and arena.runner == null
		and PlaytestSession.is_lab() and not SkillRuntime.active(), "actual sandbox starts without waves or banking")
	if arena == null:
		_quit_clean()
		return
	await _check_lab_hint(arena)
	var row := _row(arena)
	_check(row.size() == 5 and arena.grunts.size() == 5, "the authored grunt, elite, caster, lancer and burster are present at entry")
	if row.size() != 5:
		_quit_clean()
		return
	var grunt: AshGrunt = row.grunt
	var elite: AshElite = row.elite
	var caster: AshCaster = row.caster
	_check(is_equal_approx(grunt.position.z, caster.position.z) and is_equal_approx(caster.position.z, elite.position.z)
		and grunt.position.x < caster.position.x and caster.position.x < elite.position.x, "three separate stations form one row")
	for enemy: Node in row.values():
		var receiver: HitReceiver = enemy.receiver
		_check(receiver.health > 0.0 and is_equal_approx(receiver.health, receiver.max_health), "%s spawns at native full HP" % enemy.get_class())
	_check(grunt.practice_dummy and elite.practice_dummy and caster.practice_stationary,
		"both melee types are passive; caster retains a fixed firing station")
	# Independent of facing/attack range, use the enemy's real receiver to cover finite HP and hit reactions.
	# A swing/whiff or refused damage must not take discoverability away from a new player.
	var state_feed := {"state": "attack:chain_whip_light_1"}
	arena.hud.set_stats(state_feed)
	var full_hint: String = arena.hud.controls_hint.text
	_check(full_hint.begins_with(arena.hud.controls_hint_text()) and full_hint.contains("3-Wave Challenge")
		and arena.hud.state_label.text == "ATTACK:CHAIN_WHIP_LIGHT_1" and state_feed.state == "attack:chain_whip_light_1",
		"showing attack state alone preserves the initial Lab guide and intentional dev readout")
	var rejected := grunt.receiver.apply_damage({"damage": -1.0, "style_event": "light_1"})
	_check(rejected.is_empty() and arena.hud.controls_hint.text == full_hint, "refused contact does not compact the Lab guide")
	var hint_left: float = arena.hud._controls_hint_time
	var original_hp := grunt.receiver.health
	grunt.receiver.apply_damage({"damage": 3.0, "style_event": "light_1"})
	await _frames(4)
	_check(grunt.receiver.health < original_hp and grunt.receiver.health > 0.0 and grunt.receiver.hit_count > 0,
		"passive dummy still takes normal damage")
	_check(arena.hud.controls_hint.text == "Esc / Pad Start → 3-Wave Challenge" and arena.hud.controls_hint.modulate.a > 0.0
		and arena.hud._controls_hint_time <= hint_left, "the first accepted damaging contact leaves only Challenge; both pause inputs; original timer never restarts")
	_check(arena.hud._hint.text == AshUiTheme.spaced("%s controls" % arena.hud.help_keys_text())
		and arena.hud.controls_text().contains("camera zoom"), "the full live-bound controls guide stays discoverable after the strip compacts")
	arena.hud.set_stats({"state": "idle"})
	_check(arena.hud.controls_hint.text == "Esc / Pad Start → 3-Wave Challenge", "idle does not bring the full-width guide back")
	var attack_time: int = 540
	for i in attack_time:
		await physics_frame
		if caster.bolts_fired >= 2:
			break
	_check(caster.bolts_fired >= 2, "actual ranged projectiles fire on successive cast cycles")
	_check(grunt.attacks_started == 0 and elite.attacks_started == 0
		and not grunt.get_threat().threatening and not elite.get_threat().threatening,
		"neither melee archetype retaliates during multiple ranged casts")
	_check(row.lancer.practice_dummy and row.burster.practice_dummy and row.lancer.attacks_started == 0
		and row.burster.attacks_started == 0 and row.lancer.position.is_equal_approx(Vector3(-7.5, 0, 1))
		and row.burster.position.is_equal_approx(Vector3(7.5, 0, 1)),
		"lancer and burster wait at their side stations while the player keeps to the middle")
	var old_id := grunt.stable_id
	var live_caster_id := caster.stable_id
	arena.hud.dismiss_controls_hint()
	grunt.receiver.apply_damage({"damage": 9999.0, "style_event": "light_1"})
	await _frames(150)
	_check(arena.hud.controls_hint.modulate.a == 0.0 and is_zero_approx(arena.hud._controls_hint_time),
		"later hits do not resurrect a previously dismissed guide")
	var renewed := _row(arena)
	var fresh: AshGrunt = renewed.get("grunt")
	_check(renewed.size() == 5 and arena.grunts.size() == 5 and fresh != null and fresh.stable_id != old_id
		and fresh.practice_dummy and is_equal_approx(fresh.receiver.health, fresh.receiver.max_health)
		and (renewed.caster as AshCaster).stable_id == live_caster_id, "only the slain slot replenishes, at full HP and still passive")
	_check(not arena.results.visible and not FileAccess.file_exists(RunRecords.config_path),
		"practice kills do not make a result or persistent record")
	var arena_id := arena.get_instance_id()
	await _gui_key(KEY_R)
	_check(current_scene == arena, "R does not reset the Lab")
	await _gui_key(KEY_ESCAPE)
	var again := _menu_button(arena.pause_menu, "RESTART LAB")
	_check(paused and again != null, "pause offers Restart Lab")
	if again != null:
		again.grab_focus()
		await _gui_key(KEY_ENTER)
	var reset := await _scene(PlaytestSession.ARENA_SCENE, arena_id)
	_check(reset != null and reset.kills == 0 and _row(reset).size() == 5, "Restart Lab resets all stations")
	if reset == null:
		_quit_clean()
		return
	await _gui_key(KEY_ESCAPE)
	var pause: Node = reset.pause_menu
	var exit_button := _menu_button(pause, "MAIN MENU")
	_check(paused and exit_button != null, "pause still offers Main Menu")
	if exit_button == null:
		_quit_clean()
		return
	exit_button.grab_focus()
	await _gui_key(KEY_ENTER)
	menu = await _scene(PlaytestSession.MENU_SCENE)
	_check(menu != null and not paused, "escape via Main Menu unwinds Lab state")
	if menu == null:
		_quit_clean()
		return
	arena = await _enter_lab(menu)
	_check(arena != null and _row(arena).size() == 5, "menu re-entry restores the same five full stations")
	if arena == null:
		_quit_clean()
		return
	var stock := await _scored_challenge(arena, false)
	if stock == null:
		_quit_clean()
		return
	menu = await _leave_for_menu(stock)
	_check(menu != null and not menu.character_select.visible, "normal menu exit does not reopen the consumed Challenge handoff")
	if menu == null:
		_quit_clean()
		return
	arena = await _enter_lab(menu)
	if arena == null:
		_quit_clean()
		return
	var with_vow := await _scored_challenge(arena, true)
	if with_vow == null:
		_quit_clean()
		return
	menu = await _leave_for_menu(with_vow)
	_check(menu != null, "scored Vow run can leave for the main menu")
	if menu != null:
		arena = await _enter_lab(menu)
		_check(arena != null and arena.runner == null and VowRun.ids().is_empty()
			and VowRun.picked.is_empty() and not SkillRuntime.active(), "fresh Lab cannot inherit challenge Vows or banking")
		if arena != null:
			menu = await _leave_for_menu(arena)
			if menu != null:
				await _challenge_from_menu(menu)
	_quit_clean()

## The scored run starts straight from the title screen, with no Lab visit first.
func _challenge_from_menu(menu: Node) -> void:
	await process_frame
	await process_frame
	var menu_id := menu.get_instance_id()
	var entry: Button = null
	for button: Button in menu.buttons:
		if button.text == "3-WAVE CHALLENGE":
			entry = button
	var reached := await _cycle_focus_until(entry, KEY_S, 9)
	_check(reached, "keyboard reaches 3-Wave Challenge on the main menu")
	if not reached:
		return
	await _gui_key(KEY_ENTER)
	_check(menu.character_select.visible and PlaytestSession.mode != PlaytestSession.Mode.LAB,
		"main menu Challenge opens the fighter select")
	await _gui_key(KEY_ENTER)
	await _gui_key(KEY_ENTER)
	_check(menu.loadout_picker.visible and menu.loadout_picker._vows.visible, "main menu Challenge offers the scored loadout")
	if not menu.loadout_picker.visible:
		return
	await _gui_key(KEY_S)
	await _gui_key(KEY_ENTER)
	await _gui_key(KEY_ENTER)
	var run := await _scene(PlaytestSession.ARENA_SCENE, menu_id)
	_check(run != null and run.runner != null and not run.training and PlaytestSession.mode == PlaytestSession.Mode.PLAY
		and not PlaytestSession.endless and not PlaytestSession.is_training() and SkillRuntime.active(),
		"main menu Challenge starts the scored three-wave run")

func _quit_clean() -> void:
	paused = false
	PlaytestSession.fixed_seed = -1
	PlaytestSession.challenge_setup_pending = false
	VowRun.set_picked([])
	IsolatedUserConfig.end()
	_finish("LAB_RANGE_SMOKE")
