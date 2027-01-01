extends "res://tests/playtest/support/issen_arena_harness.gd"
## Real key edges, accepted skill/answer/Ultimate instances and authored refusals in both JSONL sinks.
## The power flags, full Demon Energy and frontal attack are explicit deterministic fixtures; no log event is injected.

const TAG := "skill_telemetry"
const EVENTS: Array[String] = ["skill", "skill_answer", "ultimate", "skill_denied", "ultimate_denied"]
var _power := {"skill_b": false, "a_plus": false, "b_plus": true, "cooldown_mult": 1.0, "damage_mult": 1.0}
var _denials: Array = []
var _used: Array = []
var _ultimate_denials := 0
var _ultimate_starts := 0
var _expected: Array[Dictionary] = []

func _push_key(code: Key, down: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	event.echo = echo
	root.push_input(event, true)

func _press_key(code: Key) -> void:
	_push_key(code, true)
	await _frames(1)
	_push_key(code, false)
	await _frames(3)

func _hold_key(code: Key) -> void:
	_push_key(code, true)
	await _frames(5)
	_push_key(code, true, true)
	await _frames(20)
	_push_key(code, false)
	await _frames(3)

func _action() -> StringName:
	return _player.action_runner.current_action_id

func _settle() -> void:
	for _i: int in 200:
		if _action() == &"" and _player.motor.is_on_floor():
			return
		await physics_frame
	_check(false, "player settled within bounded ticks")

func _switch(to: StringName) -> void:
	await _press_key(KEY_TAB)
	await _frames(20)
	_check(_player.active_weapon().id == to, "actual key switches to " + String(to))

func _rows(path: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		var value: Variant = JSON.parse_string(line)
		if value is Dictionary:
			result.append(value)
		else:
			_check(false, "valid JSONL row")
	return result

func _assert_log(path: String, label: String) -> void:
	var actual: Array[Dictionary] = []
	var footer: Dictionary = {}
	var mapped_actions: Dictionary = {}
	for row: Dictionary in _rows(path):
		if row.get("event") in EVENTS:
			_check(row.has("t") and row.has("tick"), label + " authored event carries clock")
			var payload := row.duplicate()
			payload.erase("t")
			payload.erase("tick")
			actual.append(payload)
		elif row.get("event") == "session_end":
			footer = row.get("summary", {})
		elif row.get("event") == "key" and bool(row.get("down")):
			var action := String(row.get("action", ""))
			mapped_actions[action] = int(mapped_actions.get(action, 0)) + 1
			_check(row.has("key") == (label == "raw"), label + " physical key field policy")
	_check(actual == JSON.parse_string(JSON.stringify(_expected)), "%s exact ordered telemetry rows (no duplicates): %s expected %s" % [label, actual, _expected])
	_check(mapped_actions.get("skill_1") == 2 and mapped_actions.get("skill_2") == 3 and mapped_actions.get("ultimate") == 2,
		label + " mapped physical presses count one per edge, not hold/echo")
	var rejected: Dictionary = footer.get("inputs_rejected", {})
	_check(rejected.get("skill_locked") == 1 and rejected.get("skill_cooldown") == 1 and rejected.get("ultimate_not_full") == 1,
		label + " footer counts exact authored denials")
	var started: Dictionary = footer.get("actions_started", {})
	_check(started.get("skill") == 2 and started.get("skill_answer") == 1 and started.get("ultimate") == 1,
		label + " footer counts existing weapon events once")
	print("SKILL_TELEMETRY ", label, " ", JSON.stringify(actual))

func _exercise() -> void:
	_player.skills.power_source = func(_id: StringName) -> Dictionary: return _power.duplicate()
	_player.skill_denied.connect(func(index: int, reason: String) -> void: _denials.append([index, reason]))
	_player.skill_used.connect(func(index: int, skill: AshSkillDef) -> void: _used.append([index, skill.id]))
	_player.ultimate_denied.connect(func() -> void: _ultimate_denials += 1)
	_player.ultimate_started.connect(func() -> void: _ultimate_starts += 1)
	var ids: Array[StringName] = [&"katana", &"gauntlets"]
	_check(_player.set_loadout(WeaponRegistry.build_loadout(ids)), "two real weapon slots")
	for enemy: Node in (_arena.get("grunts") as Array).duplicate():
		_arena.despawn_enemy(enemy)
	_place_player(Vector3.ZERO)
	await _frames(10)

	_check(not _player.demon_energy.is_full() and _player.demon_energy.value == 0.0, "starts with empty Demon Energy")
	await _hold_key(KEY_V)
	_check(_ultimate_denials == 1 and _ultimate_starts == 0 and _action() == &"", "empty-meter held press denied exactly once")
	_expected.append({"event": "ultimate_denied", "reason": "not_full"})

	await _switch(&"gauntlets")
	await _press_key(KEY_P)
	_check(_denials == [[1, "locked"]] and _used.is_empty() and _player.skills.cooldown_left_ticks(1) == 0, "actual locked B edge, no cost")
	_expected.append({"event": "skill_denied", "weapon": "gauntlets", "slot": 1, "reason": "locked"})

	await _switch(&"katana")
	_power["skill_b"] = true
	await _press_key(KEY_SPACE)
	await _frames(8)
	_check(not _player.motor.is_on_floor(), "actual jump before discarded skill edge")
	await _press_key(KEY_P)
	await _frames(90)
	_check(_used.is_empty() and _denials == [[1, "locked"]] and _player.skills.cooldown_left_ticks(1) == 0,
		"ready airborne press expires without cast, cost or fabricated denial")

	# A frontal attack reaches the real receive path while Riposte is armed; the authored follow action hits an actual receiver.
	var origin: Vector3 = _player.motor.global_position
	var attacker := _arena.spawn_enemy(&"elite", Vector3(origin.x, 0.0, origin.z - 1.8)) as Node3D
	attacker.set_physics_process(false)
	var receiver := attacker.get_node("HitReceiver") as HitReceiver
	var hp := receiver.health
	await _frames(3)
	await _press_key(KEY_SEMICOLON)
	_check(_action() == &"katana_skill_riposte" and _used == [[0, &"katana_riposte"]], "one accepted Riposte cast")
	_expected.append({"event": "skill", "id": "katana_riposte", "instance": _player.action_runner.instance_id, "plus": false})
	await _frames(9)
	var player_hp: float = _player.health
	_check(_player.skills.parrying(), "Riposte stance reached naturally")
	var outcome: String = _player.receive_enemy_attack({"damage": 20.0, "attacker_position": attacker.global_position, "unblockable": false})
	_check(outcome == "guard" and _player.health == player_hp, "real frontal guard accepts answer without injury")
	await _frames(2)
	_check(_action() == &"katana_skill_riposte_answer", "authored answer action starts")
	_expected.append({"event": "skill_answer", "id": "katana_riposte", "instance": _player.action_runner.instance_id})
	await _settle()
	_check(is_equal_approx(hp - receiver.health, 45.0), "real Riposte answer removes 45 HP")

	var instance: int = _player.action_runner.instance_id
	_check(_player.skills.cooldown_left_ticks(0) > 0, "Riposte is still cooling down")
	await _hold_key(KEY_SEMICOLON)
	_check(_denials == [[1, "locked"], [0, "cooldown"]] and _used.size() == 1 and _player.action_runner.instance_id == instance,
		"held/echoed cooldown edge refused once without new instance")
	_expected.append({"event": "skill_denied", "weapon": "katana", "slot": 0, "reason": "cooldown"})

	await _press_key(KEY_P)
	_check(_action() == &"katana_skill_point_heavy" and _used == [[0, &"katana_riposte"], [1, &"katana_single_point"]],
		"actual unlocked Single Point+ cast")
	_expected.append({"event": "skill", "id": "katana_single_point", "instance": _player.action_runner.instance_id, "plus": true})
	await _settle()
	_player.demon_energy.add(1000.0) # explicit full-meter fixture, not a fabricated cast or strike
	_check(_player.demon_energy.is_full(), "full-meter fixture")
	await _press_key(KEY_V)
	_check(_action() == &"ultimate_heavy_spin" and _ultimate_starts == 1 and _ultimate_denials == 1 and _player.demon_energy.value == 0.0,
		"actual Ultimate starts once and spends the full meter")
	_expected.append({"event": "ultimate", "instance": _player.action_runner.instance_id})
	await _settle()

func _groups(run: VeyrChapter.Run, ids: Array[String]) -> void:
	for id: String in ids:
		var ok := run.activate(id)
		_check(ok, "seed authored Veyr group " + id)
		if not ok:
			return
		for actor: Dictionary in run.actors(id):
			_check(run.register_spawn(actor.id, run.active_attempt) and run.record_death(actor.id, run.active_attempt).accepted,
				"seed authored Veyr actor")

func _seed_rematch() -> void:
	var run := VeyrChapter.Run.new(VeyrChapter.save_path)
	_check(run.start_new() and run.complete_opening(), "seed Veyr opening")
	_groups(run, ["01a", "01b", "02a", "02b", "A1", "A2", "A3", "A4", "04a", "04b"])
	_check(run.operate_court_winch(), "seed Veyr winch")
	_groups(run, ["04c"])
	_check(run.change_map(2), "seed Veyr second map")
	_groups(run, ["05a", "05b"])
	_check(run.stop_machine(), "seed Veyr machine")
	_groups(run, ["05c", "05d", "05e"])
	_check(run.open_red_door(), "seed Veyr red door")
	_groups(run, ["06"])
	_check(run.mark_outro_seen() and BossRematch.beaten().has(VeyrChapter.ID), "seed earned rematch entitlement")
	var profile := SkillProfile.new()
	profile.cinders = 100
	_check(profile.save() == OK, "seed real progression save")
	_check(WeaponRegistry.save_loadout([&"katana", &"gauntlets"]), "seed saved loadout")

func _hash_files(folder: String) -> Dictionary:
	var out := {}
	for filename: String in DirAccess.get_files_at(folder):
		out[filename] = FileAccess.get_sha256(folder.path_join(filename))
	return out

func _check_rematch(checkout: String) -> void:
	var old_path := VeyrChapter.save_path
	VeyrChapter.save_path = "user://iso_skill_telemetry_veyr.cfg"
	_seed_rematch()
	var saved := _hash_files("user://")
	var raw_before := _hash_files(PlaytestLogger.log_dir)
	var repo_before := _hash_files(checkout.path_join(PlaytestLogger.REPO_LOG_DIR))
	BossRematch.start(self, VeyrChapter.ID)
	for _i: int in 700:
		if is_instance_valid(current_scene) and current_scene.scene_file_path == VeyrChapter.MAP_TWO_SCENE:
			break
		await process_frame
	_check(is_instance_valid(current_scene) and current_scene.scene_file_path == VeyrChapter.MAP_TWO_SCENE, "rematch opens real boss scene")
	if is_instance_valid(current_scene) and current_scene.scene_file_path == VeyrChapter.MAP_TWO_SCENE:
		var arena: Node = current_scene
		var logger: PlaytestLogger = arena.get("logger")
		var player: Node = arena.get("player")
		_check(BossRematch.active() and not logger.is_inside_tree() and logger.log_path.is_empty() and logger.repo_log_path.is_empty(),
			"real rematch logger remains detached")
		await _frames(20)
		var before := _ultimate_denials
		player.ultimate_denied.connect(func() -> void: _ultimate_denials += 1)
		player.demon_energy.reset()
		await _press_key(KEY_V)
		_check(_ultimate_denials == before + 1, "actual rematch empty-meter refusal reaches existing signal")
		arena.call("_to_menu")
		for _i: int in 700:
			if is_instance_valid(current_scene) and current_scene.scene_file_path == PlaytestSession.MENU_SCENE:
				break
			await process_frame
		_check(is_instance_valid(current_scene) and current_scene.scene_file_path == PlaytestSession.MENU_SCENE, "rematch exit returns to title")
	_check(_hash_files(PlaytestLogger.log_dir) == raw_before and _hash_files(checkout.path_join(PlaytestLogger.REPO_LOG_DIR)) == repo_before,
		"rematch makes no new raw/repo file and changes no previous row")
	_check(not saved.is_empty() and _hash_files("user://") == saved, "rematch preserves seeded save hashes")
	DirAccess.remove_absolute(VeyrChapter.save_path)
	VeyrChapter.save_path = old_path
	CampaignBook.reset()
	BossRematch.leave()

func _erase(path: String) -> void:
	for child: String in DirAccess.get_directories_at(path):
		_erase(path.path_join(child))
	for filename: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(filename))
	DirAccess.remove_absolute(path)

func _run() -> void:
	var tag := "%s_%d_%d" % [TAG, OS.get_process_id(), Time.get_ticks_usec()]
	var fixture := ProjectSettings.globalize_path("user://".path_join(tag))
	var checkout := fixture.path_join("checkout")
	IsolatedUserConfig.begin(tag)
	InputSettings.reset_to_defaults()
	DirAccess.make_dir_recursive_absolute(checkout.path_join(".git"))
	var head := FileAccess.open(checkout.path_join(".git/HEAD"), FileAccess.WRITE)
	head.store_line("ref: refs/heads/main")
	head.close()
	PlaytestLogger.log_dir = fixture.path_join("raw")
	PlaytestLogger.repo_checkout_fixture = checkout
	await _open_arena(&"katana", 61)
	var logger: PlaytestLogger = _arena.get("logger")
	var raw_path := logger.log_path
	var repo_path := checkout.path_join(logger.repo_log_path)
	_check(FileAccess.file_exists(raw_path) and FileAccess.file_exists(repo_path), "actual arena opened both JSONL sinks")
	await _exercise()
	await _close_arena()
	_assert_log(raw_path, "raw")
	_assert_log(repo_path, "repo")
	await _check_rematch(checkout)
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestLogger.repo_checkout_fixture = ""
	_erase(fixture)
	IsolatedUserConfig.end()
	_finish("SKILL_TELEMETRY_SMOKE")
