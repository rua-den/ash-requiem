extends SmokeBase
## Weapon progression: what each boss seal and Mastery rank gives, the per-run XP cap, bought upgrades and where they
## count, the 70% refund, old profiles, and the Armory / Results screens by keyboard, pad and mouse.
##   godot --headless --path . --script res://tests/playtest/weapon_progression_smoke.gd

const Gate := preload("res://game/campaign/throne/logic/seal_gate.gd")
const Veyr := preload("res://game/campaign/veyr/logic/run.gd")
const SHIELD := preload("res://game/campaign/veyr/logic/shield.tscn")
const Watch := preload("res://game/campaign/nocthar/boss/watch.gd")
const XP_PATH := "user://iso_weapon_progression_mastery.cfg"
const OTHER_PATH := "user://iso_weapon_progression_profile.cfg"

## What the Mastery observer and the two bosses ask of a player.
class StubPlayer extends Node3D:
	signal melee_hits_confirmed(action: CombatAction, events: Array[Dictionary])
	signal issen_performed(kind: String, target: Node)
	signal died
	var weapon_loadout: WeaponLoadout
	var motor := Node3D.new()

	func _init() -> void:
		add_child(motor)

	func is_dead() -> bool:
		return false

var _tree: SkillTree

func _run() -> void:
	PlaytestSession.intro_seen = true
	IsolatedUserConfig.begin("weapon_progression")
	PlaytestLogger.log_dir = "user://iso_weapon_progression_logs"
	AshWeaponMastery.save_path = XP_PATH
	_wipe()
	_tree = SkillTree.shared()
	_rules()
	_seals_and_ranks()
	_upgrades()
	_refunds()
	_old_profiles()
	await _observer()
	await _real_refusals()
	await _armory()
	await _results()
	_wipe()
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.tutorial = false
	AshWeaponMastery.save_path = AshWeaponMastery.DEFAULT_PATH
	AshWeaponPower.invalidate()
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	IsolatedUserConfig.end()
	_finish("WEAPON_PROGRESSION_SMOKE")

func _wipe() -> void:
	for path: String in [XP_PATH, XP_PATH + ".corrupt", OTHER_PATH, OTHER_PATH + ".bak", VeyrChapter.save_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

func _xp(weapon_id: StringName, amount: int) -> void:
	var table := {String(weapon_id): amount}
	var cfg := ConfigFile.new()
	cfg.set_value("mastery", "version", 1)
	cfg.set_value("mastery", "xp", table)
	cfg.save(XP_PATH)
	AshWeaponPower.invalidate()

## Stands in for the chapter saves, which only their own chapters can write.
func _seals(ids: Array[String]) -> void:
	AshWeaponPower.invalidate()
	AshWeaponPower._seals = ids
	AshWeaponPower._seals_read = true

func _state(weapon_id: StringName) -> Dictionary:
	return AshWeaponPower.state(weapon_id)

func _rules() -> void:
	var rules := AshStoryArsenal.RULES
	_check(Array(rules.rank_thresholds) == [60, 180, 450] and rules.run_xp_cap == 120, "Mastery 60 / 180 / 450, 120 XP a run")
	_check(Array(rules.upgrade_costs) == [120, 240] and rules.upgrade_costs.size() == rules.upgrade_damage_mults.size()
		and rules.upgrade_costs.size() == rules.upgrade_cooldown_mults.size(), "two upgrade levels, 120 and 240")
	_check(rules.respec_refund_permille == 700, "a refund returns 70%")
	var taught := {"Garden.Seal.II": &"katana", "Bragor.Seal.IV": &"gauntlets", "Gharoth.Seal.VI": &"chain_whip", "Azrakar.Seal.VIII": &"bow"}
	_check(rules.seal_techniques.size() == taught.size(), "four seals teach a skill")
	for seal: String in taught:
		_check(seal in Gate.IDS and rules.seal_techniques.get(seal, &"") == taught[seal] and not rules.seal_weapons.has(seal), "%s teaches %s and gives no weapon" % [seal, taught[seal]])

func _seals_and_ranks() -> void:
	var none: Array[String] = []
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	_seals(none)
	for id in WeaponRegistry.available_ids():
		_check(not _state(id)["skill_b"], "%s: no seal, no Mastery, no Skill B in the campaign" % id)
	for seal: String in AshStoryArsenal.RULES.seal_techniques:
		_seals([seal] as Array[String])
		for id in WeaponRegistry.available_ids():
			_check(_state(id)["skill_b"] == (id == AshStoryArsenal.RULES.seal_techniques[seal]), "%s opens Skill B of its weapon only (%s)" % [seal, id])
	_seals(Gate.IDS.duplicate())
	_check(not _state(&"twin_blades")["skill_b"], "no seal teaches Twin Blades")

	_seals(none)
	var expected := [[0, false, false, 1.0], [59, false, false, 1.0], [60, true, false, 1.0], [180, true, true, 1.0], [450, true, true, 0.8]]
	for row: Array in expected:
		_xp(&"katana", row[0])
		var s := _state(&"katana")
		_check(s["a_plus"] == row[1] and s["b_plus"] == row[2] and is_equal_approx(s["cooldown_mult"], row[3]) and is_equal_approx(s["damage_mult"], 1.0),
			"Vesper at %d XP: %s" % [row[0], str(s)])
	var twin := [[59, false, false, false], [60, true, false, false], [180, true, true, false], [450, true, true, true]]
	for row: Array in twin:
		_xp(&"twin_blades", row[0])
		_seals(none)
		var s := _state(&"twin_blades")
		_check(s["skill_b"] == row[1] and s["a_plus"] == row[2] and s["b_plus"] == row[3] and is_equal_approx(s["cooldown_mult"], 1.0),
			"Twin Blades at %d XP: %s" % [row[0], str(s)])

	_xp(&"katana", 180)
	for mode: int in [PlaytestSession.Mode.PLAY, PlaytestSession.Mode.TRAINING, PlaytestSession.Mode.LAB]:
		PlaytestSession.mode = mode
		for id in WeaponRegistry.available_ids():
			_check(_state(id)["skill_b"], "%s: both skills open in mode %d" % [id, mode])
		_check(_state(&"katana")["a_plus"] and _state(&"katana")["b_plus"], "Mastery counts in mode %d" % mode)
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.tutorial = true
	_check(_state(&"katana") == {"skill_b": true, "a_plus": false, "b_plus": false, "cooldown_mult": 1.0, "damage_mult": 1.0}, "the tutorial gets the plain weapon")
	PlaytestSession.tutorial = false

	# A real chapter save: Seal I teaches no skill, and reading it writes nothing.
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	var veyr_path := VeyrChapter.save_path
	VeyrChapter.save_path = "user://iso_weapon_progression_veyr.cfg"
	AshWeaponPower.invalidate()
	var earned := AshWeaponPower.earned_seals()
	_check(earned.is_empty() and not FileAccess.file_exists(VeyrChapter.save_path), "no chapter save: no seal, and none is written")
	VeyrChapter.save_path = veyr_path
	# A campaign arena asks for its loadout first; what was read before is read again.
	_seals(["Garden.Seal.II"] as Array[String])
	AshStoryArsenal.loadout()
	_check(not AshWeaponPower.earned_seals().has("Garden.Seal.II"), "a chapter start reads the seals again")
	_xp(&"katana", 0)
	AshWeaponPower.xp_of(&"katana")
	var store := AshWeaponMastery.load_saved()
	store.add(&"katana", 60)
	_check(store.save() == OK and _state(&"katana")["a_plus"], "saved Mastery counts at once")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	_xp(&"katana", 0)

func _upgrades() -> void:
	var profile := SkillProfile.new()
	profile.cinders = 119
	_check(profile.upgrade(&"katana") == "not enough Cinders" and profile.cinders == 119 and profile.weapon_level(&"katana") == 0, "119 Cinders buys nothing")
	profile.cinders = 400
	_check(profile.upgrade(&"no_such_weapon") == "unknown weapon" and profile.cinders == 400, "no upgrade for an unknown weapon")
	SkillRuntime.profile = profile
	_check(profile.upgrade(&"katana") == "" and profile.cinders == 280 and profile.weapon_level(&"katana") == 1, "level I costs 120")
	var s := _state(&"katana")
	_check(is_equal_approx(s["damage_mult"], 1.1) and is_equal_approx(s["cooldown_mult"], 1.0), "level I: +10% damage")
	_check(profile.upgrade(&"katana") == "" and profile.cinders == 40 and profile.weapon_level(&"katana") == 2, "level II costs 240")
	s = _state(&"katana")
	_check(is_equal_approx(s["damage_mult"], 1.1) and is_equal_approx(s["cooldown_mult"], 0.85), "level II: 15% shorter cooldowns")
	profile.cinders = 1000
	_check(profile.upgrade(&"katana") == "fully upgraded" and profile.cinders == 1000, "there is no third level")
	_check(is_equal_approx(_state(&"gauntlets")["damage_mult"], 1.0), "an upgrade belongs to one weapon")
	_xp(&"katana", 450)
	_check(is_equal_approx(_state(&"katana")["cooldown_mult"], 0.8 * 0.85), "Mastery and upgrade cooldowns multiply")
	_xp(&"katana", 0)

	# A bought upgrade counts in every mode, the campaign included; only the tutorial takes the plain weapon.
	for mode: int in [PlaytestSession.Mode.PLAY, PlaytestSession.Mode.TRAINING, PlaytestSession.Mode.LAB, PlaytestSession.Mode.CAMPAIGN]:
		PlaytestSession.mode = mode
		s = _state(&"katana")
		_check(is_equal_approx(s["damage_mult"], 1.1) and is_equal_approx(s["cooldown_mult"], 0.85), "the upgrade counts in mode %d: %s" % [mode, s])
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.tutorial = true
	s = _state(&"katana")
	_check(is_equal_approx(s["damage_mult"], 1.0) and is_equal_approx(s["cooldown_mult"], 1.0), "no upgrade in the tutorial")
	PlaytestSession.tutorial = false
	SkillRuntime.profile = null

	profile.unlocked = {"edge_honed_edge": ""}
	profile.mastery_xp = {"edge": 100}
	profile.cinders = 30
	_check(profile.save(OTHER_PATH) == OK, "the profile saves")
	var loaded := SkillProfile.load_profile(OTHER_PATH, _tree)
	_check(loaded.weapon_levels == {"katana": 2} and loaded.cinders == 30 and loaded.unlocked == profile.unlocked, "upgrades round-trip")
	loaded.respec(_tree)
	_check(loaded.weapon_level(&"katana") == 2 and loaded.cinders == 37, "respec leaves upgrades alone and refunds only the node (+7)")

func _refunds() -> void:
	var profile := SkillProfile.new()
	profile.cinders = 1000
	for step: Array in [[&"edge_honed_edge", &""], [&"edge_opener_haste", &"a"], [&"edge_steady_draw", &"b"], [&"edge_twin_cadence", &"a"]]:
		_check(profile.unlock(step[0], step[1], _tree) == "", "buy %s" % step[0])
	_check(profile.cinders == 1000 - 85, "10 + 20 + 20 + 35 spent")
	_check(profile.respec_value(_tree) == 7 + 14 + 14 + 24, "70% floored per node (35 returns 24, not 24.5)")
	_check(profile.refund(&"edge_twin_cadence", _tree) == "" and profile.cinders == 915 + 24, "a single refund pays the same share")
	_check(profile.unlock(&"edge_twin_cadence", &"a", _tree) == "" and profile.cinders == 904, "and buying back costs the full price")

	_check(profile.save_preset(&"ronin", 0), "preset of four nodes")
	var before := profile.cinders
	_check(profile.load_preset(&"ronin", 0, _tree).is_empty() and profile.cinders == before, "loading the build you have costs nothing")
	_check(profile.set_fork(&"edge_opener_haste", &"b", _tree) == "", "switch a fork")
	_check(profile.load_preset(&"ronin", 0, _tree).is_empty() and profile.cinders == before and profile.fork_of(&"edge_opener_haste") == &"a", "a kept node changes fork for free")
	_check(profile.unlock(&"edge_launcher_reach", &"a", _tree) == "" and profile.cinders == before - 35, "one node more than the preset")
	_check(profile.load_preset(&"ronin", 0, _tree).is_empty() and profile.cinders == before - 35 + 24 and not profile.is_unlocked(&"edge_launcher_reach")
		and profile.unlocked.size() == 4, "only the removed node is charged the 30%")
	# A preset that drops a node also drops what stood on it, and buys what it adds.
	profile.presets = {"ronin": {"1": {"edge_honed_edge": "", "edge_steady_draw": "a"}}}
	before = profile.cinders
	_check(profile.load_preset(&"ronin", 1, _tree).is_empty() and profile.unlocked == {"edge_honed_edge": "", "edge_steady_draw": "a"}
		and profile.cinders == before + 14 + 24, "removed nodes refunded at 70%%, the kept two free: %s %d" % [str(profile.unlocked), profile.cinders - before])

func _write(text: String) -> void:
	var file := FileAccess.open(OTHER_PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _old_profiles() -> void:
	var old := "[skills]\nversion=1\ncinders=77\nunlocked={ \"edge_honed_edge\": \"\" }\nmastery_xp={ \"edge\": 120 }\npresets={}\n"
	_write(old)
	var profile := SkillProfile.load_profile(OTHER_PATH, _tree)
	_check(profile.cinders == 77 and profile.unlocked == {"edge_honed_edge": ""} and profile.mastery_xp == {"edge": 120} and profile.weapon_levels == {},
		"a profile from before upgrades keeps everything")
	_check(profile.save(OTHER_PATH) == OK and not FileAccess.file_exists(OTHER_PATH + ".bak") and SkillProfile.load_profile(OTHER_PATH, _tree).cinders == 77,
		"and saves without a backup")
	_check(SkillProfile.VERSION == 1, "the profile version is unchanged")
	var damaged := old + "weapon_levels={ \"katana\": 1, \"bow\": -1, \"gauntlets\": \"2\", 3: 1, \"chain_whip\": 9 }\n"
	_write(damaged)
	profile = SkillProfile.load_profile(OTHER_PATH, _tree)
	_check(profile.cinders == 77 and profile.weapon_levels == {"katana": 1, "chain_whip": 9} and profile.weapon_level(&"chain_whip") == 2,
		"bad upgrade rows are dropped alone; a higher level reads as the highest sold: %s" % str(profile.weapon_levels))
	_check(profile.save(OTHER_PATH) == OK and FileAccess.get_file_as_string(OTHER_PATH + ".bak") == damaged, "the damaged file is kept")
	DirAccess.remove_absolute(OTHER_PATH + ".bak")
	_write(old + "weapon_levels=5\n")
	profile = SkillProfile.load_profile(OTHER_PATH, _tree)
	_check(profile.cinders == 77 and profile.weapon_levels == {}, "a wrong-typed table costs nothing else")

func _hit(before: float, after: float) -> Dictionary:
	return {"health_before": before, "health_after": after}

func _hits(player: StubPlayer, events: Array[Dictionary]) -> void:
	player.melee_hits_confirmed.emit(null, events)

func _observer() -> void:
	_xp(&"katana", 0)
	var arena := Node.new()
	root.add_child(arena)
	var player := StubPlayer.new()
	player.weapon_loadout = WeaponRegistry.build_loadout([&"katana", &"bow"])
	arena.add_child(player)
	var observer := AshMasteryObserver.new()
	observer.name = "WeaponMastery"
	arena.add_child(observer)
	observer.bind(arena, player)
	_hits(player, [_hit(50, 50), _hit(0, 0)])
	_check(observer.pending_xp(&"katana") == 0, "a hit that takes no health pays nothing")
	var swing: Array[Dictionary] = []
	for i in 50:
		swing.append(_hit(100, 90))
	_hits(player, swing)
	_hits(player, swing)
	_check(observer.pending_xp(&"katana") == 100, "one XP a wounding hit")
	observer.flush()
	_hits(player, swing)
	_check(observer.pending_xp(&"katana") == 20, "the run's 120 XP cap holds across a flush")
	_hits(player, swing)
	_check(observer.pending_xp(&"katana") == 20, "and pays nothing past it")
	player.weapon_loadout.active = 1
	_hits(player, swing)
	_check(observer.pending_xp(&"bow") == 50, "the cap is per weapon")
	observer.flush()
	_check(AshWeaponMastery.load_saved().xp_of(&"katana") == 120 and AshWeaponMastery.load_saved().xp_of(&"bow") == 50, "both are saved")
	var rows := observer.committed_rows()
	_check(rows[&"katana"].rank_after == 1 and rows[&"katana"].rank_before == 0 and rows[&"bow"].rank_after == 0 and observer.committed_rows() == rows, "rank changes belong to this run and remain readable")
	arena.queue_free()
	await process_frame
	await process_frame
	# The next run has its own cap.
	var again := AshMasteryObserver.new()
	var second := StubPlayer.new()
	second.weapon_loadout = WeaponRegistry.build_loadout([&"katana"])
	root.add_child(second)
	root.add_child(again)
	again.bind(root, second)
	_hits(second, swing)
	_check(again.pending_xp(&"katana") == 50, "a new run earns again")
	again.queue_free()
	second.queue_free()
	await process_frame
	await process_frame

## The two refusals the campaign has, through the real receivers: Veyr's raised shield and Nocthar's projections.
func _real_refusals() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var player := StubPlayer.new()
	player.weapon_loadout = WeaponRegistry.build_loadout([&"katana"])
	holder.add_child(player)
	var observer := AshMasteryObserver.new()
	holder.add_child(observer)
	observer.bind(holder, player)

	var shield: AshGrunt = SHIELD.instantiate()
	holder.add_child(shield)
	shield.setup(player, null, 801, 40.0)
	shield.set_physics_process(false)
	player.motor.global_position = shield.global_position - shield.global_transform.basis.z * 1.5
	var blocked := shield.receiver.apply_damage({"damage": 10.0, "style_event": "light_opener_hit"})
	_check(not blocked.is_empty() and blocked.get("shield_blocked", false), "the raised shield takes the hit")
	_hits(player, [blocked])
	_check(observer.pending_xp(&"katana") == 0, "a blocked hit earns no XP")

	var watch: Node3D = Watch.new()
	holder.add_child(watch)
	player.motor.global_position = watch.global_position + Vector3(0, 0, 4)
	watch.call("setup", player, 7)
	watch.call("begin", false)
	var real: int = watch.get("real_slot")
	var forms: Array = watch.get("forms")
	var wrong: HitReceiver = forms[(real + 1) % 3].socket
	var refused := wrong.apply_damage({"damage": 10.0, "attack_instance": 1, "latched_direction": Vector3.FORWARD, "style_event": "light_opener_hit"})
	_check(refused.is_empty(), "a projection accepts nothing, so there is no event to pay")
	var landed: Dictionary = (forms[real].socket as HitReceiver).apply_damage({"damage": 10.0, "attack_instance": 2, "latched_direction": Vector3.FORWARD, "style_event": "light_opener_hit"})
	_hits(player, [landed])
	_check(observer.pending_xp(&"katana") == 1, "the real keeper pays: %s" % str(landed))
	holder.queue_free()
	await process_frame
	await process_frame

func _frame(count: int = 2) -> void:
	for i in count:
		await physics_frame
		await process_frame

func _press(event: InputEvent) -> void:
	for down: bool in [true, false]:
		var copy := event.duplicate() as InputEvent
		copy.set("pressed", down)
		Input.parse_input_event(copy)
		await _frame()
	await _frame()

func _keyboard(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	await _press(event)

func _pad(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	await _press(event)

func _click(button: Button) -> void:
	var at: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	var hover := InputEventMouseMotion.new()
	hover.position = at
	root.push_input(hover, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = down
		root.push_input(event, true)
		await _frame()

func _fake_skills() -> AshSkillSet:
	var skills := AshSkillSet.new()
	skills.a = AshSkillDef.new()
	skills.a.display_name = "Phản Kiếm"
	skills.a.description = "Hold for half a second; a blockable hit from the front is cut back."
	skills.a.cooldown_ticks = 480
	skills.b = AshSkillDef.new()
	skills.b.display_name = "Nhất Điểm"
	skills.b.description = "A three metre lunging thrust in a narrow line."
	skills.b.cooldown_ticks = 600
	return skills

## Every visible label and button of the panel lies inside the window, whole.
func _inside(control: Control) -> bool:
	var window := root.get_visible_rect()
	for node: Node in control.find_children("*", "Control", true, false):
		var child := node as Control
		if child.is_visible_in_tree() and (child is Label or child is Button) and not window.encloses(child.get_global_rect()):
			print("outside: ", child.get_path(), " ", child.get_global_rect())
			return false
	return true

func _armory() -> void:
	_xp(&"katana", 75)
	var seeded := SkillProfile.new()
	seeded.cinders = 130
	_check(seeded.save() == OK, "seeded 130 Cinders")
	root.size = Vector2i(1280, 720)
	var menu := (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	await _frame(6)
	(menu.get("_armory_button") as Button).pressed.emit()
	await _frame(4)
	var armory: AshArmory = menu.armory
	var progress := armory.progress
	_check(armory.entry_buttons[0].has_focus() and not progress.is_visible_in_tree(), "the Armory opens on the weapon card")
	_check(armory.progress_button.visible, "the weapons tab offers skills and upgrade")

	await _keyboard(KEY_ENTER)
	_check(progress.is_visible_in_tree() and progress.upgrade_button.has_focus() and not progress.is_armed(), "Enter on a weapon opens its skills with the buy button focused")
	_check(progress.rank_label.text == "MASTERY  RANK 1 / 3" and progress.xp_label.text == "75 / 180 XP" and is_equal_approx(progress.xp_bar.value, 75.0),
		"rank and bar: %s %s" % [progress.rank_label.text, progress.xp_label.text])
	_check((progress.skill_cards["a"]["title"] as Label).text.begins_with("A  ·  "), "skill A is listed, with or without its data")
	_check((progress.skill_cards["b"]["note"] as Label).text.contains("Campaign: locked, beat the chapter II boss."), "Skill B says how the campaign teaches it: " + (progress.skill_cards["b"]["note"] as Label).text)
	progress.skills_for = func(_def: WeaponDef) -> AshSkillSet: return _fake_skills()
	progress.refresh()
	await _frame()
	_check((progress.skill_cards["a"]["title"] as Label).text == "A  ·  Phản Kiếm+" and (progress.skill_cards["a"]["cooldown"] as Label).text == "8 s", "names and cooldown come from the skill data")
	_check((progress.skill_cards["a"]["note"] as Label).text == "Plus: +25% damage and posture", "the earned plus version is spelled out: " + (progress.skill_cards["a"]["note"] as Label).text)
	_check(progress.next_label.text == "Next, rank 2: Nhất Điểm+", progress.next_label.text)
	_check(_inside(progress), "the panel fits 1280x720")
	_check(progress.cinder_label.text.ends_with("Upgrades count in every mode but the tutorial."), progress.cinder_label.text)

	await _keyboard(KEY_ENTER)
	_check(progress.is_armed() and progress.profile.cinders == 130 and progress.upgrade_button.text.begins_with("CONFIRM"), "the first press asks")
	await _keyboard(KEY_ESCAPE)
	_check(not progress.is_armed() and progress.is_visible_in_tree() and armory.visible, "Esc takes the question back")
	await _keyboard(KEY_ENTER)
	await _keyboard(KEY_ENTER)
	var stored := SkillProfile.load_profile()
	_check(stored.cinders == 10 and stored.weapon_level(&"katana") == 1, "the second press buys and saves")
	_check(SkillRuntime.profile == progress.profile, "the run that follows sees the purchase")
	_check(progress.upgrade_button.disabled and progress.upgrade_button.text == "NEEDS 230 MORE CINDERS", progress.upgrade_button.text)
	await _keyboard(KEY_ESCAPE)
	_check(not progress.is_visible_in_tree() and armory.visible and armory.entry_buttons[0].has_focus(), "Esc turns the card back and returns to the list")

	# Pad: A opens, D-pad changes weapon with the skills still up, A reaches the button, B steps back twice.
	await _pad(JOY_BUTTON_A)
	_check(progress.is_visible_in_tree() and armory.entry_buttons[0].has_focus(), "pad A opens the skills; nothing to buy keeps the list")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(progress.is_visible_in_tree() and progress.name_label.text == WeaponRegistry.get_def(armory.entry_ids[1]).display_name, "the panel follows the list")
	progress.profile.cinders = 500
	progress.refresh()
	await _pad(JOY_BUTTON_A)
	_check(progress.upgrade_button.has_focus(), "pad A reaches the buy button")
	await _pad(JOY_BUTTON_DPAD_UP)
	_check(armory.entry_buttons[1].has_focus(), "D-pad up returns to the weapon")
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	_check(progress.is_armed(), "pad A asks")
	await _pad(JOY_BUTTON_A)
	_check(progress.profile.weapon_level(armory.entry_ids[1]) == 1 and progress.profile.cinders == 380, "pad A buys")
	await _pad(JOY_BUTTON_B)
	_check(armory.visible and not progress.is_visible_in_tree(), "pad B turns the card back")

	# Mouse: the header button, two clicks to buy.
	await _click(armory.progress_button)
	_check(progress.is_visible_in_tree(), "the header button opens the skills")
	await _click(progress.upgrade_button)
	await _click(progress.upgrade_button)
	_check(progress.profile.weapon_level(armory.entry_ids[1]) == 2 and progress.upgrade_button.text == "FULLY UPGRADED", "two clicks buy level II: " + progress.upgrade_button.text)
	_check(_inside(progress), "the fully upgraded panel fits 1280x720")
	await _click(armory.tab_buttons[AshArmory.Tab.CHARACTERS])
	_check(not progress.is_visible_in_tree() and not armory.progress_button.visible, "fighters have no skills panel")
	await _pad(JOY_BUTTON_B)
	_check(not armory.visible, "B leaves the Armory")
	menu.queue_free()
	current_scene = null
	await _frame(4)

func _results() -> void:
	_xp(&"katana", 55)
	var arena := Node.new()
	root.add_child(arena)
	var player := StubPlayer.new()
	player.weapon_loadout = WeaponRegistry.build_loadout([&"katana"])
	arena.add_child(player)
	var observer := AshMasteryObserver.new()
	observer.name = "WeaponMastery"
	arena.add_child(observer)
	observer.bind(arena, player)
	var swing: Array[Dictionary] = []
	for i in 10:
		swing.append(_hit(100, 90))
	_hits(player, swing)
	var results := AshResultsScreen.new()
	arena.add_child(results)
	observer.flush()
	results.show_results({"progression_receipt": {"has_delta": true, "weapon_mastery": observer.committed_rows()}, "outcome": "VICTORY", "rank": "A", "time": 90.0, "max_combo": 12, "economy": {"cinders": {"total": 40, "base": 4, "per_value": 3}, "mastery": {}}})
	await _frame(8)
	_check(AshWeaponMastery.load_saved().xp_of(&"katana") == 65, "the won run's XP is saved as the Results show")
	_check(results.review_button.visible and not results.progression.visible, "the committed rank offers a separate review, not a bottom overlay")
	while not results.accepting_input():
		await process_frame
	await _click(results.review_button)
	var words := ""
	for label: Label in results.progression.body.find_children("*", "Label", true, false):
		words += label.text + "|"
	_check(results.progression.visible and "Vesper" in words and "Rank 0 → 1" in words and "55 → 65 XP" in words, "earned rank, reward and exact XP remain available: " + words)
	# A dense defeat receipt has its own bounded surface and no mastery over the route buttons.
	var two := {"has_delta": true, "weapon_mastery": {&"katana": {"rank_before": 1, "rank_after": 2, "xp_before": 175, "xp_after": 185, "xp_delta": 10},
		&"twin_blades": {"rank_before": 0, "rank_after": 1, "xp_before": 58, "xp_after": 61, "xp_delta": 3}}, "score_cinders": 40}
	results.show_results({"outcome": "DEFEAT", "rank": "C", "time": 30.0, "wave": 3, "progression_receipt": two})
	while not results.accepting_input():
		await process_frame
	await _click(results.review_button)
	await _frame(3)
	var window := root.get_visible_rect()
	var ranks := results.progression.scroll.get_global_rect()
	_check(results.progression.visible and window.encloses(ranks) and not ranks.intersects(results.progression.back.get_global_rect()), "two ranks fit above navigation: %s" % ranks)
	_check(not results.menu_button.is_visible_in_tree() and not results.restart_button.is_visible_in_tree(), "underlying Results cannot overlap or receive focus")
	results.show_results({"outcome": "DEFEAT", "rank": "C", "time": 30.0})
	await _frame(2)
	_check(not results.progression.visible and not results.review_button.visible, "different summary without gains has no progression step")
	arena.queue_free()
	paused = false
	await _frame(4)
