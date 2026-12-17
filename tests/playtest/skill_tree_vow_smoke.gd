extends SceneTree

# Skill tree Vows end to end: the five handicaps reach the real tuning, the Cinder multiplier math and its caps,
# the pre-run picker (keyboard and gamepad), the summary / hash / results screen, and the flag-off, Training and
# tutorial paths that must never see a Vow.
#   godot --headless --path . --script res://tests/playtest/skill_tree_vow_smoke.gd
# Writes only to a throwaway user:// profile; the real user://skills.cfg is never touched.

const ARENA := "res://game/playtest/playtest_arena.tscn"
const MENU := "res://game/ui/main_menu.tscn"
const PROFILE_PATH := "user://iso_skill_vow_profile.cfg"
const GRUNT := preload("res://game/enemy/grunt.tscn")
const CASTER := preload("res://game/enemy/caster/caster.tscn")
const SEED := 4242

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _run() -> void:
	IsolatedUserConfig.begin("skill_vow")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	PlaytestSession.endless = false
	PlaytestSession.tutorial = false
	PlaytestSession.fixed_seed = SEED
	SkillProfile.config_path = PROFILE_PATH
	_wipe()
	_test_data_and_math()
	_test_flag_off_and_training()
	_test_effects()
	await _test_enemy_speed()
	await _test_picker()
	await _test_main_menu_flow()
	await _test_arena_rules()
	await _test_run_summary()
	await _test_tutorial_has_no_vows()
	_wipe()
	VowRun.picked.clear()
	SkillTreeFlags.enabled = false
	SkillRuntime.profile = null
	PlaytestSession.fixed_seed = -1
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	IsolatedUserConfig.end()
	print("SKILL_TREE_VOW_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

func _wipe() -> void:
	if FileAccess.file_exists(PROFILE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE_PATH))

func _flag_on() -> void:
	SkillTreeFlags.enabled = true
	SkillRuntime.profile = SkillProfile.new()
	PlaytestSession.mode = PlaytestSession.Mode.PLAY

func _flag_off() -> void:
	SkillTreeFlags.enabled = false
	SkillRuntime.profile = null
	VowRun.picked.clear()

# --- data and multiplier math ----------------------------------------------------------------------

func _test_data_and_math() -> void:
	var set := VowSet.shared()
	_check(SkillTreeValidator.validate_vows(set).is_empty(), "the shipped Vows pass the validator: %s" % str(SkillTreeValidator.validate_vows(set)))
	var ids: Array[String] = []
	for vow in set.vows:
		ids.append(String(vow.id))
	ids.sort()
	_check(ids == ["early_elite", "fading_souls", "hard_guard", "hastened_dead", "no_mercy"], "the five Vows of the design exist (%s)" % str(ids))
	_check(set.max_per_run == 3 and is_equal_approx(set.multiplier_cap, 1.5), "at most 3 Vows, multiplier cap x1.5")
	_check(is_equal_approx(set.multiplier([]), 1.0), "no Vows pay x1.0")
	_check(is_equal_approx(set.multiplier(set.pick([&"hastened_dead", &"fading_souls"])), 1.2), "two +0.1 Vows pay x1.2")
	_check(set.pick([&"hastened_dead", &"fading_souls", &"no_mercy", &"early_elite", &"hard_guard"]).size() == 3, "a fourth Vow is dropped")
	_check(set.pick([&"hastened_dead", &"hastened_dead", &"nope"]).size() == 1, "duplicate and unknown ids are dropped")
	# A set whose steps overshoot is clamped to the cap.
	var big := VowSet.new()
	for i in 3:
		var v := Vow.new()
		v.id = StringName("big_%d" % i)
		v.cinder_step = 0.25
		big.vows.append(v)
	_check(is_equal_approx(big.multiplier(big.pick([&"big_0", &"big_1", &"big_2"])), 1.5), "the Vow multiplier never exceeds x1.5")
	# Banking: base soul value, the Vow multiplier, the 200 cap.
	_check(CinderBanking.bank(40, true, "B", 1.0)["total"] == 120, "no Vows: income unchanged (40 base x3 Cinders per soul value)")
	_check(CinderBanking.bank(40, true, "B", 1.2)["total"] == 144, "x1.2 pays 144 on 40 base")
	_check(CinderBanking.bank(30, true, "S", 1.35)["total"] == 151, "rank and Vows multiply: 30 x 3 x 1.25 x 1.35 = 151")
	_check(CinderBanking.bank(40, false, "B", 1.2)["total"] == 72, "a loss still pays half, then the Vows")
	_check(int(CinderBanking.bank(40, true, "B", 1.2)["base"]) == 40, "the base soul value stays the BASE value")
	_check(CinderBanking.bank(40, true, "B", 9.0)["total"] == 180, "even a hand-made multiplier is clamped to x1.5 in the bank")
	_check(CinderBanking.bank(10000, true, "S", 1.5)["total"] == 200, "Vows never lift a run above the 200 Cinder cap")
	# The hash.
	var key := VowRun.loadout_hash("katana,bow")
	_check(key == "katana,bow" and VowRun.loadout_key() == "", "no Vows: the loadout hash is the base, byte for byte")

# --- flag off, Training ----------------------------------------------------------------------------

func _test_flag_off_and_training() -> void:
	var soul := load("res://game/souls/soul_tuning.tres") as AshSoulTuning
	var whip := WeaponRegistry.get_def(&"chain_whip")
	VowRun.set_picked([&"hastened_dead", &"fading_souls", &"hard_guard"])
	_check(VowRun.picked.size() == 3, "picked Vows are remembered")
	SkillTreeFlags.enabled = false
	_check(VowRun.vows().is_empty() and VowRun.ids().is_empty() and is_equal_approx(VowRun.multiplier(), 1.0), "flag off: Vows are inert, multiplier x1.0")
	_check(is_equal_approx(VowRun.enemy_speed_mult(), 1.0) and VowRun.first_elite_wave() == 0, "flag off: neutral enemy rules")
	_check(VowRun.loadout_hash("base") == "base", "flag off: hash untouched even with picked ids")
	_check(SkillRuntime.soul_tuning(soul) == soul and SkillRuntime.weapon_def(whip) == whip, "flag off: the shared tuning resources come back as they are")
	SkillTreeFlags.enabled = true
	SkillRuntime.profile = SkillProfile.new()
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_check(VowRun.vows().is_empty() and VowRun.loadout_key() == "", "Training: no Vows even with the flag on")
	_check(SkillRuntime.soul_tuning(soul) == soul and SkillRuntime.weapon_def(whip) == whip, "Training: the shared tuning resources come back as they are")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	_flag_off()

# --- tuning effects --------------------------------------------------------------------------------

func _test_effects() -> void:
	var soul := load("res://game/souls/soul_tuning.tres") as AshSoulTuning
	var whip := WeaponRegistry.get_def(&"chain_whip")
	var life := soul.lifetime_ticks
	var heal := soul.heal_per_value
	var heal_cap := soul.max_heal_per_absorb
	var chip := whip.guard_chip
	_flag_on()
	_check(is_equal_approx(VowRun.multiplier(), 1.0) and SkillRuntime.soul_tuning(soul).lifetime_ticks == life, "flag on, no Vows: the tuning is unchanged")
	VowRun.set_picked([&"fading_souls"])
	var faded := SkillRuntime.soul_tuning(soul)
	_check(faded != soul and faded.lifetime_ticks == roundi(life * 0.6667), "Fading Souls: souls fade 50%% faster (%d -> %d ticks)" % [life, faded.lifetime_ticks])
	_check(faded.heal_per_value == heal, "Fading Souls touches nothing else")
	VowRun.set_picked([&"no_mercy"])
	var mercy := SkillRuntime.soul_tuning(soul)
	_check(mercy.heal_per_value == 0.0 and mercy.max_heal_per_absorb == 0.0 and mercy.lifetime_ticks == life, "No Mercy: absorbing heals nothing")
	VowRun.set_picked([&"hard_guard"])
	var hard := SkillRuntime.weapon_def(whip)
	_check(hard != whip and is_equal_approx(hard.guard_chip, chip * 1.5) and chip > 0.0, "Hard Guard: guard chip +50%% (%.3f -> %.3f)" % [chip, hard.guard_chip])
	var katana := WeaponRegistry.get_def(&"katana")
	_check(SkillRuntime.weapon_def(katana).guard_chip == katana.guard_chip, "Hard Guard leaves a zero chip at zero")
	VowRun.set_picked([&"hastened_dead", &"early_elite"])
	_check(is_equal_approx(VowRun.enemy_speed_mult(), 1.15) and VowRun.first_elite_wave() == 1, "Hastened Dead x1.15 and Early Elite from wave 1")
	_check(SkillRuntime.soul_tuning(soul).lifetime_ticks == life and SkillRuntime.weapon_def(whip).guard_chip == chip, "rule-only Vows leave the tuning alone")
	_check(soul.lifetime_ticks == life and soul.heal_per_value == heal and soul.max_heal_per_absorb == heal_cap and whip.guard_chip == chip, "the shared .tres resources are never mutated")
	VowRun.set_picked([&"fading_souls", &"no_mercy", &"hard_guard"])
	var all := SkillRuntime.soul_tuning(soul)
	_check(all.lifetime_ticks == faded.lifetime_ticks and all.heal_per_value == 0.0, "Vows stack on one tuning copy")
	var key := VowRun.loadout_key()
	VowRun.set_picked([&"hard_guard", &"no_mercy", &"fading_souls"])
	_check(VowRun.loadout_key() == key and key == "vows:fading_souls,hard_guard,no_mercy", "the loadout key is order independent (%s)" % key)
	var with_vows := VowRun.loadout_hash("katana,bow")
	_check(with_vows != "katana,bow" and with_vows.length() == 64, "Vows change the loadout hash")
	VowRun.set_picked([&"fading_souls", &"no_mercy"])
	_check(VowRun.loadout_hash("katana,bow") != with_vows, "a different pick gives a different hash")
	_flag_off()

# --- enemy speed ------------------------------------------------------------------------------------

## Walks one enemy of `scene` per speed factor toward a stub player for 40 ticks, all in the same scene and frames.
func _travel(scene: PackedScene, mults: Array) -> Array[float]:
	var nodes: Array[Node] = []
	var enemies: Array[Node3D] = []
	for i in mults.size():
		var player := Node3D.new()
		var motor := Node3D.new()
		motor.name = "Motor"
		player.add_child(motor)
		player.position = Vector3(0.0, 0.0, 100.0 * i)
		root.add_child(player)
		var enemy := scene.instantiate() as Node3D
		root.add_child(enemy)
		enemy.global_position = Vector3(30.0, 0.0, 100.0 * i)
		enemy.call("setup", player, null, 900 + i, 400.0)
		enemy.set("speed_mult", float(mults[i]))
		nodes.append(player)
		enemies.append(enemy)
	await _frames(2)
	var starts: Array[Vector3] = []
	for enemy in enemies:
		starts.append(enemy.global_position)
	await _frames(40)
	var moved: Array[float] = []
	for i in enemies.size():
		moved.append(enemies[i].global_position.distance_to(starts[i]))
		enemies[i].queue_free()
		nodes[i].queue_free()
	await physics_frame
	return moved

func _test_enemy_speed() -> void:
	for pair in [["grunt", GRUNT], ["caster", CASTER]]:
		var moved: Array[float] = await _travel(pair[1], [1.0, 1.15])
		_check(moved[0] > 0.2 and absf(moved[1] / moved[0] - 1.15) < 0.03, "%s walks 15%% faster with speed_mult 1.15 (%.3f vs %.3f)" % [pair[0], moved[0], moved[1]])

# --- picker -----------------------------------------------------------------------------------------

func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	await _frames(2)

func _key(code: Key, pressed: bool = true) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	return ev

func _pad(button: JoyButton, pressed: bool = true) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = pressed
	return ev

func _tap(event: InputEvent) -> void:
	await _send(event)
	if event is InputEventKey:
		await _send(_key((event as InputEventKey).keycode, false))
	else:
		await _send(_pad((event as InputEventJoypadButton).button_index, false))

func _test_picker() -> void:
	_flag_on()
	VowRun.picked.clear()
	var picker := VowPicker.new()
	root.add_child(picker)
	var confirmed: Array = []
	var closed := [0]
	picker.confirmed.connect(func(ids: Array) -> void: confirmed.append(ids))
	picker.closed.connect(func() -> void: closed[0] += 1)
	picker.open()
	await _frames(2)
	_check(picker.visible and picker.selected.is_empty() and is_equal_approx(picker.multiplier(), 1.0), "picker opens with nothing taken at x1.00")
	_check(picker.toggle(&"hastened_dead") and picker.toggle(&"fading_souls") and picker.toggle(&"hard_guard"), "three Vows can be taken")
	_check(not picker.toggle(&"no_mercy") and picker.selected.size() == 3, "a fourth Vow is refused")
	_check(is_equal_approx(picker.multiplier(), 1.3), "picker shows the multiplier of the pick (x%.2f)" % picker.multiplier())
	_check(picker.toggle(&"hard_guard") and not picker.is_selected(&"hard_guard") and picker.selected.size() == 2, "toggling again drops a Vow")
	_check(not picker.toggle(&"made_up"), "an unknown Vow is refused")
	picker.toggle(&"hard_guard")
	picker.toggle(&"hard_guard")  # back to two: hastened_dead + fading_souls
	_check(picker._total.text.contains("x1.20") and picker._begin.text.contains("2 VOWS"), "labels follow the pick (%s / %s)" % [picker._total.text, picker._begin.text])
	picker.queue_free()
	await _frames(2)

	# Keyboard and gamepad through the real input path.
	picker = VowPicker.new()
	root.add_child(picker)
	confirmed.clear()
	picker.confirmed.connect(func(ids: Array) -> void: confirmed.append(ids))
	picker.closed.connect(func() -> void: closed[0] += 1)
	picker.open()
	await _frames(2)
	var focus := picker.get_viewport().gui_get_focus_owner()
	_check(focus == picker._begin, "the begin button has focus when the picker opens")
	await _tap(_key(KEY_DOWN))
	_check(picker.get_viewport().gui_get_focus_owner() == picker._back, "keyboard down moves focus (begin -> back)")
	await _tap(_key(KEY_DOWN))
	_check(picker.get_viewport().gui_get_focus_owner() == picker._vow_buttons[VowSet.shared().vows[0].id], "keyboard down wraps to the first Vow")
	await _tap(_key(KEY_ENTER))
	_check(picker.is_selected(VowSet.shared().vows[0].id), "Enter takes the focused Vow")
	await _tap(_pad(JOY_BUTTON_DPAD_DOWN))
	_check(picker.get_viewport().gui_get_focus_owner() == picker._vow_buttons[VowSet.shared().vows[1].id], "gamepad d-pad down moves focus")
	await _tap(_pad(JOY_BUTTON_A))
	_check(picker.is_selected(VowSet.shared().vows[1].id) and picker.selected.size() == 2, "gamepad A takes the focused Vow")
	await _tap(_key(KEY_ENTER))
	_check(picker.selected.size() == 1, "accepting a taken Vow drops it")
	for i in 4:
		await _tap(_pad(JOY_BUTTON_DPAD_DOWN))
	_check(picker.get_viewport().gui_get_focus_owner() == picker._begin, "focus reaches the begin button")
	await _tap(_pad(JOY_BUTTON_A))
	_check(confirmed.size() == 1 and confirmed[0] == ["hastened_dead"] and VowRun.picked == [&"hastened_dead"], "begin stores the pick in VowRun (%s)" % str(VowRun.picked))
	_check(not picker.visible, "the picker hides on begin")
	picker.open()
	await _frames(2)
	_check(picker.is_selected(&"hastened_dead") and picker.selected.size() == 1, "reopening preselects the last pick")
	await _tap(_pad(JOY_BUTTON_B))
	_check(closed[0] == 1 and not picker.visible, "gamepad B goes back")
	picker.open()
	await _frames(2)
	await _tap(_key(KEY_ESCAPE))
	_check(closed[0] == 2 and VowRun.picked == [&"hastened_dead"], "Escape goes back and keeps the stored pick")
	picker.queue_free()
	await _frames(2)
	_flag_off()

# --- main menu flow ----------------------------------------------------------------------------------

func _test_main_menu_flow() -> void:
	SkillTreeFlags.enabled = false
	var off := (load(MENU) as PackedScene).instantiate()
	root.add_child(off)
	await _frames(2)
	_check(off.vow_picker == null, "flag off: the main menu has no Vow picker, the start flow is unchanged")
	off.queue_free()
	await _frames(2)
	_flag_on()
	var menu := (load(MENU) as PackedScene).instantiate()
	root.add_child(menu)
	await _frames(2)
	_check(menu.vow_picker != null and not menu.vow_picker.visible, "flag on: the menu owns a hidden Vow picker")
	menu._pending_mode = PlaytestSession.Mode.PLAY
	menu.character_select.open(PlaytestSession.Mode.PLAY)
	CharacterRegistry.select(&"ronin")
	menu._on_character_confirmed(&"ronin")
	await _frames(2)
	_check(menu.loadout_picker.visible and not menu.character_select.visible, "fighter Continue opens the compact loadout picker")
	var vows: Button = menu.loadout_picker.get("_vows") as Button
	_check(vows.visible, "PLAY loadout offers optional Vows")
	var before_vow_ids := WeaponRegistry.load_loadout().ids()
	menu.loadout_picker.ids = [&"bow", &"katana"] as Array[StringName]
	menu.loadout_picker.call("_refresh")
	vows.pressed.emit()
	await _frames(1)
	_check(menu.vow_picker.visible and not menu.loadout_picker.visible, "optional Vows opens on demand")
	menu.vow_picker._close()
	await _frames(2)
	_check(not menu.vow_picker.visible and menu.loadout_picker.visible, "Back from Vows returns to loadout")
	_check(WeaponRegistry.load_loadout().ids() == before_vow_ids and menu.loadout_picker.ids == [&"bow", &"katana"], "Vows Back preserves draft without saving it")
	menu.loadout_picker._confirm.pressed.emit()
	await _frames(4)
	_check(not menu.vow_picker.visible and not menu.loadout_picker.visible, "direct Enter Battle starts without a Vow gate")
	_check(menu.vow_picker.confirmed.get_connections().size() > 0, "confirming the picker starts the run")
	menu.queue_free()
	await _frames(2)
	# A single equipped weapon must survive the optional Vow boundary unchanged.
	var single_menu := (load(MENU) as PackedScene).instantiate()
	root.add_child(single_menu)
	await _frames(2)
	single_menu._pending_mode = PlaytestSession.Mode.PLAY
	single_menu.character_select.open(PlaytestSession.Mode.PLAY)
	CharacterRegistry.select(&"ronin")
	single_menu._on_character_confirmed(&"ronin")
	await _frames(2)
	single_menu.loadout_picker.ids = [&"bow", &""] as Array[StringName]
	single_menu.loadout_picker.call("_refresh")
	(single_menu.loadout_picker.get("_vows") as Button).pressed.emit()
	await _frames(1)
	_check(single_menu.vow_picker.visible and single_menu.loadout_picker.ids == [&"bow", &""], "one-weapon draft opens optional Vows")
	single_menu.vow_picker.confirm()
	await _frames(4)
	_check(WeaponRegistry.load_loadout().ids() == [&"bow"], "one-weapon Vow begin saves only the equipped weapon")
	_check(not single_menu.vow_picker.visible, "one-weapon Vow begin launches the run")
	single_menu.queue_free()
	await _frames(2)
	_flag_off()

# --- arena -------------------------------------------------------------------------------------------

func _new_arena() -> Node:
	var arena := (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	return arena

func _free_arena(arena: Node) -> void:
	arena.queue_free()
	current_scene = null
	await _frames(3)

func _wait_ready(arena: Node) -> void:
	for i in 240:
		await physics_frame
		if bool(arena.get("ready_ok")):
			break
	var player: Node = arena.get("player")
	player.set("max_health", 99999.0)
	player.set("health", 99999.0)

func _wait_enemies(arena: Node) -> void:
	for i in 900:
		if not (arena.get("grunts") as Array).is_empty():
			return
		await physics_frame

func _has_elite(arena: Node) -> bool:
	for g in arena.get("grunts") as Array:
		if g is AshElite:
			return true
	return false

func _test_arena_rules() -> void:
	_flag_on()
	VowRun.set_picked([&"hastened_dead", &"early_elite"])
	var arena := _new_arena()
	await _wait_ready(arena)
	await _wait_enemies(arena)
	await _frames(5)
	var grunts: Array = arena.get("grunts")
	var fast := not grunts.is_empty()
	for g in grunts:
		fast = fast and is_equal_approx(float(g.get("speed_mult")), 1.15)
	_check(fast, "every spawned enemy carries the Hastened Dead speed")
	_check(int(arena.get("wave")) == 1 and _has_elite(arena), "Early Elite: an elite is in wave 1")
	await _free_arena(arena)
	VowRun.set_picked([&"hastened_dead"])
	arena = _new_arena()
	await _wait_ready(arena)
	await _wait_enemies(arena)
	await _frames(5)
	_check(int(arena.get("wave")) == 1 and not _has_elite(arena), "without Early Elite wave 1 has no elite")
	await _free_arena(arena)
	_flag_off()
	VowRun.picked = [&"hastened_dead", &"early_elite"]
	arena = _new_arena()
	await _wait_ready(arena)
	await _wait_enemies(arena)
	await _frames(5)
	var plain := true
	for g in arena.get("grunts") as Array:
		plain = plain and is_equal_approx(float(g.get("speed_mult")), 1.0)
	_check(plain and not _has_elite(arena), "flag off: picked Vows change neither speed nor the elite schedule")
	await _free_arena(arena)
	_flag_off()

func _finish_run(vows: Array, training: bool) -> Dictionary:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING if training else PlaytestSession.Mode.PLAY
	SkillRuntime.profile = null
	VowRun.picked.clear()
	for id in vows:
		VowRun.picked.append(id)
	var arena := _new_arena()
	await _wait_ready(arena)
	(arena.get("mastery") as MasteryTracker).absorbed_base_value = 30
	(arena.get("stats") as AshRunStats).best_rank = "S"
	(arena.get("stats") as AshRunStats).best_rank_index = 99
	arena.call("_finish", "VICTORY")
	await arena.get_tree().process_frame  # Results are presented a frame after the finish
	await arena.get_tree().process_frame
	var summary: Dictionary = (arena.get("_last_summary") as Dictionary).duplicate(true)
	var results := arena.get("results") as AshResultsScreen
	var text := ""
	for node in results.economy_box.find_children("*", "Label", true, false):
		text += (node as Label).text + "|"
	summary["_text"] = text
	await _free_arena(arena)
	return summary

func _test_run_summary() -> void:
	var picks: Array = [&"hastened_dead", &"no_mercy", &"hard_guard"]
	_flag_off()
	_wipe()
	var off := await _finish_run(picks, false)
	_check(not off.has("vows") and not off.has("vow_multiplier") and not off.has("loadout_hash") and not off.has("economy"), "flag off: the summary carries no Vow fields at all")
	_check(String(off["_text"]) == "" and not FileAccess.file_exists(PROFILE_PATH), "flag off: results show nothing, nothing is saved")
	_flag_on()
	var training := await _finish_run(picks, true)
	_check(not training.has("vows") and not training.has("economy"), "Training: no Vows in the summary even with the flag on")
	_flag_on()
	var none := await _finish_run([], false)
	_check(not none.has("vows") and not none.has("loadout_hash") and int(((none["economy"] as Dictionary)["cinders"] as Dictionary)["total"]) == 112, "flag on, no Vows: no Vow fields, 30 base x3 x1.25 = 112 Cinders")
	_check(not String(none["_text"]).contains("VOWS"), "no Vows: results show no Vow line")
	_wipe()
	_flag_on()
	var on := await _finish_run(picks, false)
	var bank: Dictionary = (on["economy"] as Dictionary)["cinders"]
	_check(on.get("vows") == ["hard_guard", "hastened_dead", "no_mercy"], "the summary lists the Vows (%s)" % str(on.get("vows")))
	_check(is_equal_approx(float(on.get("vow_multiplier", 0.0)), 1.35), "the summary stores the multiplier")
	_check(String(on.get("loadout_hash", "")).length() == 64, "the summary stores the loadout hash")
	_check(int(bank["base"]) == 30 and int(bank["vow_permille"]) == 1350 and int(bank["total"]) == 151, "Cinders come from the base value x style x Vows (%s)" % str(bank))
	var text := String(on["_text"])
	_check(text.contains("VOWS") and text.contains("x1.35") and text.contains("Hastened Dead") and text.contains("No Mercy") and text.contains("Hard Guard"), "results show the Vows and the multiplier (%s)" % text)
	_check(SkillProfile.load_profile(PROFILE_PATH).cinders == 151, "the profile banked the Vow-boosted Cinders")
	var again := await _finish_run(picks, false)
	_check(again.get("loadout_hash") == on.get("loadout_hash"), "the same Vows and loadout give the same hash")
	var other := await _finish_run([&"fading_souls"], false)
	_check(other.get("loadout_hash") != on.get("loadout_hash"), "other Vows give another hash")
	_wipe()
	_flag_off()

func _test_tutorial_has_no_vows() -> void:
	_flag_on()
	VowRun.set_picked([&"hastened_dead", &"early_elite", &"hard_guard"])
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.tutorial = true
	_check(VowRun.vows().is_empty() and is_equal_approx(VowRun.enemy_speed_mult(), 1.0) and VowRun.first_elite_wave() == 0, "tutorial: Vows are inert")
	var arena := _new_arena()
	await _wait_ready(arena)
	var enemy: Node = arena.call("spawn_enemy", &"grunt")
	_check(enemy != null and is_equal_approx(float(enemy.get("speed_mult")), 1.0), "tutorial: practice targets keep their authored speed")
	_check(not _has_elite(arena) and int(arena.get("wave")) == 0, "tutorial: no waves, no early elite")
	await _free_arena(arena)
	PlaytestSession.tutorial = false
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	_flag_off()
