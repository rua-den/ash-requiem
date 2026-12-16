extends SceneTree

# Arena parity trace: a seeded, scripted run of the real playtest arena for Training, Endless, the Combat Lab encounter
# (default, defeat, intro gate, skill-tree flag ON with Vows), the Tutorial entry and a restart. Every physics tick it
# records wave, kills, clock, each enemy (id, type, position, state, token), director attackers, style meter, the HUD
# text/state, spawn events and the run-end settlement dictionary. Only public arena API and public signals are used,
# so the same file runs on the baseline tree and on a candidate tree: diff the PARITY_SEGMENT lines (and, with dir=,
# the per-segment row files). Any difference is a behaviour change.
#   godot --headless --fixed-fps 60 --path . --script res://tests/tools/diagnostics/arena_parity_trace.gd -- [seeds=1,2,3,4,5,6] [dir=<folder>] [only=<scenario>]
# Run with a private APPDATA so nothing touches the real user data. Prints PARITY_SEGMENT seed=.. scenario=.. hash=.. rows=..

const ARENA := "res://game/playtest/playtest_arena.tscn"
const PROFILE_PATH := "user://iso_arena_parity_profile.cfg"
const KEY_J := 74

var _dir := ""
var _only := ""
var _seed := 0
var _arena: Node
var _player: Node3D
var _rows: PackedStringArray = PackedStringArray()
var _ctx := HashingContext.new()
var _total := HashingContext.new()
var _first_seen: Dictionary = {}  # instance id -> tick first seen
var _known: Dictionary = {}
var _tick := 0
var _scenario := ""
var _kill_age := 0
var _assist := false
var _swing := false

func _initialize() -> void:
	call_deferred("_run")

func _arg(arg_name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(arg_name + "="):
			return a.trim_prefix(arg_name + "=")
	return fallback

func _run() -> void:
	_dir = _arg("dir", "")
	_only = _arg("only", "")
	if _dir != "":
		DirAccess.make_dir_recursive_absolute(_dir)
	IsolatedUserConfig.begin("arena_parity")
	# Kane's passive slow-motion runs on the wall clock. Use Kagari, unlocking only the
	# disposable profile so this probe also works on the pre-roster baseline.
	if not CharacterRegistry.unlock(&"kagari") or not CharacterRegistry.select(&"kagari"):
		push_error("Could not select Kagari for arena parity trace")
		IsolatedUserConfig.end()
		quit(1)
		return
	SkillProfile.config_path = PROFILE_PATH
	_total.start(HashingContext.HASH_SHA256)
	for seed_text in _arg("seeds", "1,2,3,4,5,6").split(","):
		_seed = int(seed_text)
		await _scenario_training()
		await _scenario_endless()
		await _scenario_encounter("encounter", "VICTORY")
		await _scenario_encounter("encounter_defeat", "DEFEAT")
		await _scenario_intro()
		await _scenario_tutorial()
		await _scenario_restart()
		await _scenario_skill("skill_flag_on", false)
		await _scenario_skill("skill_flag_on_vows", true)
	PlaytestSession.fixed_seed = -1
	_wipe_profile()
	IsolatedUserConfig.end()
	print("PARITY_TOTAL hash=%s" % _total.finish().hex_encode())
	quit(0)

func _wipe_profile() -> void:
	if FileAccess.file_exists(PROFILE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE_PATH))

# --- setup / teardown ----------------------------------------------------------------------------------------------

func _session(mode: int, endless: bool, intro_seen: bool, tutorial: bool) -> void:
	PlaytestSession.mode = mode
	PlaytestSession.endless = endless
	PlaytestSession.intro_seen = intro_seen
	PlaytestSession.tutorial = tutorial
	PlaytestSession.fixed_seed = _seed
	SkillTreeFlags.enabled = false
	SkillRuntime.profile = null
	VowRun.picked.clear()

func _begin(label: String) -> void:
	_scenario = label
	_rows = PackedStringArray()
	_ctx = HashingContext.new()
	_ctx.start(HashingContext.HASH_SHA256)
	_first_seen = {}
	_known = {}
	_tick = 0
	_assist = false
	_swing = false
	_kill_age = 0

func _spawn_arena() -> void:
	_arena = (load(ARENA) as PackedScene).instantiate()
	root.add_child(_arena)
	current_scene = _arena
	_player = null

func _free_arena() -> void:
	if _arena != null and is_instance_valid(_arena):
		_arena.queue_free()
	current_scene = null
	_arena = null
	for i in 4:
		await physics_frame

func _end() -> void:
	var text := "\n".join(_rows)
	var digest := _ctx.finish().hex_encode()
	_total.update(digest.to_utf8_buffer())
	print("PARITY_SEGMENT seed=%d scenario=%s hash=%s rows=%d" % [_seed, _scenario, digest, _rows.size()])
	if _dir != "":
		var f := FileAccess.open("%s/s%d_%s.txt" % [_dir, _seed, _scenario], FileAccess.WRITE)
		if f != null:
			f.store_string(text + "\n")
			f.close()

func _row(text: String) -> void:
	_rows.append(text)
	_ctx.update((text + "\n").to_utf8_buffer())

func _wait_ready() -> void:
	for i in 240:
		await physics_frame
		_tick += 1
		if bool(_arena.get("ready_ok")):
			break
	_player = _arena.get("player")
	if _player != null:
		_player.set("max_health", 99999.0)
		_player.set("health", 99999.0)

# --- per tick ------------------------------------------------------------------------------------------------------

func _f(v: float) -> String:
	return "%.4f" % v

func _v(v: Vector3) -> String:
	return "%s,%s,%s" % [_f(v.x), _f(v.y), _f(v.z)]

func _enemies() -> String:
	var parts: PackedStringArray = PackedStringArray()
	var director: Node = _arena.get("director")
	for g in _arena.get("grunts"):
		if not is_instance_valid(g):
			parts.append("<freed>")
			continue
		var label: String = g.get_state_label() if g.has_method("get_state_label") else ""
		var token := 0
		if director != null and director.has_method("has_token") and director.has_token(g):
			token = 1
		parts.append("%d:%s:%s:%s:%d:%d" % [int(g.get("stable_id")), String(g.scene_file_path).get_file().get_basename(), _v((g as Node3D).global_position), label, token, 1 if bool(g.get("alive")) else 0])
	return ";".join(parts)

func _hud() -> String:
	var hud: Node = _arena.get("hud")
	if hud == null:
		return "nohud"
	var parts: PackedStringArray = PackedStringArray()
	for label_name in ["hp_label", "info_label", "state_label", "style_label", "center_label"]:
		var l := hud.get(label_name) as Label
		parts.append(l.text if l != null else "-")
	var center := hud.get("center_label") as Label
	if center != null:
		parts.append(_f(center.modulate.a) + "/" + _f(center.scale.x))
	var bar: Object = hud.get("hp_bar")
	if bar != null:
		parts.append("%s/%s" % [_f(float(bar.get("value"))), _f(float(bar.get("max_value")))])
	var slots: Object = hud.get("weapon_slots")
	if slots != null:
		parts.append("%s|%d|%s|%s" % [str(slots.get("names")), int(slots.get("active")), str(slots.get("ready_to_switch")), str(slots.get("key_text"))])
	var pips: Object = hud.get("dodge_pips")
	if pips != null:
		parts.append("%d/%d" % [int(pips.get("charges")), int(pips.get("max_charges"))])
	var badge := hud.get("ability_badge") as Control
	if badge != null:
		parts.append("%s|%s" % [str(badge.visible), str(badge.get("data"))])
	return "~".join(parts)

func _sample() -> void:
	var meter: StyleMeter = _arena.get("style_meter")
	var snap := meter.snapshot()
	var director: Node = _arena.get("director")
	var att := int(director.attacker_count()) if director != null and director.has_method("attacker_count") else -1
	var dw := int(director.get_wave()) if director != null and director.has_method("get_wave") else -1
	var motor := _player.get_node("Motor") as Node3D if _player != null else null
	var tut: Node = _arena.get("tutorial")
	var step := String(tut.current_id()) if tut != null else ""
	# new enemies this tick: spawn events carry id, type and the position at first sight
	for g in _arena.get("grunts"):
		var spawn_key := "%d:%d" % [g.get_instance_id(), int(g.get("stable_id"))] if is_instance_valid(g) else ""
		if is_instance_valid(g) and not _known.has(spawn_key):
			_known[spawn_key] = true
			_first_seen[spawn_key] = _tick
			_row("SPAWN t=%d id=%d type=%s pos=%s" % [_tick, int(g.get("stable_id")), String(g.scene_file_path).get_file(), _v((g as Node3D).global_position)])
	_row("t=%d w=%d k=%d e=%s dead=%d fin=%d intro=%d falls=%d/%d att=%d dw=%d step=%s pp=%s sty=%s/%s/%d/%d/%s gr=[%s] hud=%s" % [
		_tick, int(_arena.get("wave")), int(_arena.get("kills")), _f(float(_arena.get("elapsed"))),
		1 if bool(_arena.get("dead")) else 0, 1 if bool(_arena.get("finished")) else 0,
		1 if _arena.is_intro_open() else 0, int(_arena.get("player_falls")), int(_arena.get("enemy_falls")),
		att, dw, step, _v(motor.global_position) if motor != null else "-",
		_f(float(snap["points"])), snap["rank"], int(snap["combo"]), int(snap["best_combo"]), str(snap["totals"]),
		_enemies(), _hud()])

func _drive() -> void:
	if _player == null:
		return
	var motor := _player.get_node("Motor") as Node3D
	var nearest: Node3D = null
	var best := INF
	for g in _arena.get("grunts"):
		if is_instance_valid(g) and not g.is_dead():
			var d := (g as Node3D).global_position.distance_to(motor.global_position)
			if d < best:
				best = d
				nearest = g
	if _swing and nearest != null:
		var to := nearest.global_position - motor.global_position
		to.y = 0.0
		if to.length() > 0.05:
			_player.motor.facing = to.normalized()
		if _tick % 20 == 0:
			for pressed in [true, false]:
				var event := InputEventKey.new()
				event.physical_keycode = KEY_J as Key
				event.keycode = KEY_J as Key
				event.pressed = pressed
				_player.collector.accept_input_event(event)
	if _assist and _kill_age > 0:
		for g in (_arena.get("grunts") as Array).duplicate():
			if is_instance_valid(g) and not g.is_dead() and _tick - int(_first_seen.get("%d:%d" % [g.get_instance_id(), int(g.get("stable_id"))], _tick)) >= _kill_age and g.has_method("_die"):
				g.call("_die")
				break

func _step(actions: Dictionary = {}) -> void:
	await physics_frame
	_tick += 1
	if _arena == null or not is_instance_valid(_arena):
		return
	if actions.has(_tick):
		_act(String(actions[_tick]))
	_drive()
	_sample()

## Scripted events on a fixed tick: player teleports, falls, public signals, tutorial hooks.
func _act(name: String) -> void:
	var motor := _player.get_node("Motor") as CharacterBody3D if _player != null else null
	match name:
		"tp_east":
			motor.global_position = Vector3(6.0, 0.1, 3.0)
		"tp_west":
			motor.global_position = Vector3(-7.0, 0.1, -2.0)
		"tp_centre":
			motor.global_position = Vector3(0.2, 0.1, 0.2)
		"player_fall":
			motor.global_position = Vector3(1.0, -6.0, 1.0)
		"enemy_fall":
			for g in _arena.get("grunts"):
				if is_instance_valid(g):
					(g as Node3D).global_position.y = -5.0
					break
		"style":
			_player.damaged.emit({"outcome": "hit", "damage": 7.0})
			_player.damaged.emit({"outcome": "dodge", "damage": 0.0})
			_player.damaged.emit({"outcome": "perfect_guard", "damage": 0.0})
			_player.issen_performed.emit("true", null)
			_player.issen_performed.emit("deflect", null)
			_player.issen_chain.emit(2, "true", null)
			var loadout: Variant = _player.get("weapon_loadout")
			if loadout is WeaponLoadout and (loadout as WeaponLoadout).slots.size() > 0:
				_player.weapon_switched.emit(0, (loadout as WeaponLoadout).slots[0], false)
			var live: Array = _arena.get("grunts")
			if not live.is_empty() and is_instance_valid(live[0]):
				for move in ["light_opener_hit", "launcher_hit", "air_light_1_hit", "issen_true_hit", "burn_tick"]:
					live[0].hit_taken.emit(live[0], {"style_event": move})
		"spawn_api":
			var a: Node = _arena.spawn_enemy(&"grunt", Vector3(3.0, 0.0, 3.0))
			var b: Node = _arena.spawn_enemy(&"elite", Vector3(-3.0, 0.0, 3.0))
			var c: Node = _arena.spawn_enemy(&"caster", Vector3(0.0, 0.0, -4.0))
			var d: Node = _arena.spawn_enemy(&"grunt")  # ring position from the seeded rng
			_row("API spawn %s" % [[a != null, b != null, c != null, d != null]])
		"despawn_api":
			var live2: Array = _arena.get("grunts")
			if not live2.is_empty():
				_arena.despawn_enemy(live2[live2.size() - 1])
		"recover":
			_arena.recover_player()
		"skip_step":
			var tut: Node = _arena.get("tutorial")
			if tut != null:
				tut.skip_step()
		"tut_spawn":
			var tut2: Node = _arena.get("tutorial")
			if tut2 != null:
				_arena.spawn_enemy(&"grunt", Vector3(2.0, 0.0, -2.0))
		"die":
			_player.died.emit()
		"intro_dismiss":
			var card: Variant = _arena.get("intro_card")
			if card != null and is_instance_valid(card):
				card.dismiss()

func _summary_row(label: String) -> void:
	var s: Variant = _arena.get("_last_summary")
	_row("SUMMARY %s %s" % [label, JSON.stringify(s, "", true, true)])
	var results: AshResultsScreen = _arena.get("results")
	if results != null:
		var text := "vis=%s title=%s" % [str(results.visible), results.title_label.text if results.title_label != null else "-"]
		for key in results.rows:
			text += " %s=%s" % [key, (results.rows[key] as Label).text]
		if results.economy_box != null:
			text += " econ=%s|" % str(results.economy_box.visible)
			for node in results.economy_box.find_children("*", "Label", true, false):
				text += (node as Label).text + "|"
		_row("RESULTS " + text)
	var stats: AshRunStats = _arena.get("stats")
	_row("STATS %s" % JSON.stringify(stats.summary(float(_arena.get("elapsed")), "PROBE"), "", true, true))

# --- scenarios -----------------------------------------------------------------------------------------------------

func _go(label: String, ticks: int, actions: Dictionary, assist_age: int, swing: bool) -> void:
	_begin(label)
	_assist = assist_age > 0
	_kill_age = assist_age
	_swing = swing

func _scenario_training() -> void:
	if _only != "" and _only != "training":
		return
	_session(PlaytestSession.Mode.TRAINING, false, true, false)
	_go("training", 0, {}, 0, true)
	_spawn_arena()
	await _wait_ready()
	_assist = true
	_kill_age = 150
	var actions := {150: "style", 300: "tp_east", 330: "spawn_api", 420: "despawn_api", 520: "player_fall", 560: "tp_west", 700: "enemy_fall", 900: "style"}
	for i in 1300:
		await _step(actions)
	_summary_row("training")
	await _free_arena()
	_end()
	PlaytestSession.mode = PlaytestSession.Mode.PLAY

func _scenario_endless() -> void:
	if _only != "" and _only != "endless":
		return
	_session(PlaytestSession.Mode.PLAY, true, true, false)
	_go("endless", 0, {}, 0, true)
	_spawn_arena()
	await _wait_ready()
	_assist = true
	_kill_age = 110
	var actions := {100: "style", 400: "tp_east", 800: "tp_centre", 1000: "player_fall", 1200: "tp_west", 1500: "enemy_fall", 1800: "recover", 2000: "style", 2100: "tp_east", 2600: "tp_west"}
	for i in 3600:
		await _step(actions)
	_summary_row("endless")
	await _free_arena()
	_end()
	PlaytestSession.endless = false

func _scenario_encounter(label: String, outcome: String) -> void:
	if _only != "" and _only != label:
		return
	_session(PlaytestSession.Mode.PLAY, false, true, false)
	_go(label, 0, {}, 0, false)
	_spawn_arena()
	await _wait_ready()
	_assist = true
	_kill_age = 100
	var actions := {60: "style", 600: "style"}
	if outcome == "DEFEAT":
		actions = {60: "style", 900: "die"}
	for i in 3600:
		await _step(actions)
		if bool(_arena.get("finished")):
			break
	for i in 30:
		await _step()
	_summary_row(label)
	await _free_arena()
	_end()

func _scenario_intro() -> void:
	if _only != "" and _only != "intro":
		return
	_session(PlaytestSession.Mode.PLAY, false, false, false)
	_go("intro", 0, {}, 0, false)
	_spawn_arena()
	await _wait_ready()
	_assist = true
	_kill_age = 100
	var actions := {200: "intro_dismiss"}
	for i in 700:
		await _step(actions)
	_row("INTRO seen=%s" % str(PlaytestSession.intro_seen))
	await _free_arena()
	_end()

func _scenario_tutorial() -> void:
	if _only != "" and _only != "tutorial":
		return
	_session(PlaytestSession.Mode.PLAY, false, true, true)
	_go("tutorial", 0, {}, 0, false)
	_spawn_arena()
	PlaytestSession.tutorial = false  # the menu clears it on entry; the arena reads it once in _ready
	await _wait_ready()
	_assist = false
	var actions := {}
	for k in range(1, 10):
		actions[k * 130] = "skip_step"
	actions[75] = "tut_spawn"
	for i in 1400:
		await _step(actions)
	_row("TUT step=%s idx=%d" % [String((_arena.get("tutorial") as Node).current_id()), int((_arena.get("tutorial") as Node).get("index"))])
	await _free_arena()
	_end()

func _scenario_restart() -> void:
	if _only != "" and _only != "restart":
		return
	_session(PlaytestSession.Mode.PLAY, true, true, false)
	_go("restart", 0, {}, 0, true)
	_spawn_arena()
	await _wait_ready()
	_assist = true
	_kill_age = 110
	for i in 420:
		await _step({100: "style"})
	_row("RESTART call")
	var old: Node = _arena
	_arena.restart()
	for i in 10:
		await physics_frame
	_arena = current_scene
	_row("RESTART new=%s fresh=%s" % [str(_arena != old and _arena != null), str(is_instance_valid(old))])
	_first_seen = {}
	_known = {}
	_tick = 0
	await _wait_ready()
	for i in 500:
		await _step({100: "style", 200: "tp_east"})
	await _free_arena()
	_end()
	PlaytestSession.endless = false

func _scenario_skill(label: String, vows: bool) -> void:
	if _only != "" and _only != label:
		return
	_session(PlaytestSession.Mode.PLAY, false, true, false)
	_wipe_profile()
	SkillTreeFlags.enabled = true
	if vows:
		VowRun.set_picked([&"hastened_dead", &"early_elite", &"fading_souls"])
	_go(label, 0, {}, 0, false)
	_spawn_arena()
	await _wait_ready()
	_assist = true
	_kill_age = 100
	var actions := {60: "style", 400: "style"}
	for i in 3600:
		await _step(actions)
		if bool(_arena.get("finished")):
			break
	for i in 30:
		await _step()
	_summary_row(label)
	var f := FileAccess.open(PROFILE_PATH, FileAccess.READ)
	_row("PROFILE %s" % (f.get_as_text().sha256_text() if f != null else "none"))
	var mastery: Object = _arena.get("mastery")
	_row("MASTERY absorbed=%s" % str(mastery.get("absorbed_base_value")))
	await _free_arena()
	_end()
	SkillTreeFlags.enabled = false
	SkillRuntime.profile = null
	VowRun.picked.clear()
	_wipe_profile()
