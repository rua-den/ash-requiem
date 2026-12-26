extends SceneTree
## One full scored Combat Lab run (PLAY, not Endless, three waves to Results) played by a bot. BOT NUMBERS, NOT HUMAN
## PLAY. Run it through scripts/run_lab_bot.py, which gives every job a private user directory:
##   godot --headless --fixed-fps 60 --path . --script res://tests/tools/lab_bot/lab_bot.gd -- \
##     weapons=katana habit=varied seed=1 out=<result.json> scratch=<dir>
## Habits (only the attack side differs): varied, normal, repeat (light button), repeat_heavy. Movement, defence and
## soul absorbing are the same code for all of them. Everything goes through the player's input collector and real
## hitboxes; the bot reads enemy threats, bolts and souls but never writes combat state.
##
## mode=endless plays an Endless run instead, at the fighter's normal health, until the bot dies or limit_s of
## simulation passes: `... -- mode=endless variety=on|off weapons=bow seed=2 limit_s=600 out=... scratch=...`
## (variety=off makes every newer-kind slot a plain grunt). The same attack and defence code plays, with two
## additions that only the newer kinds reach: it dodges out of a burster's circle instead of sideways, and answers a
## lancer's thrust from as far as the lane reaches. Its result has its own fields (waves, bursts, lancer cue flashes).
## `python3 scripts/run_lab_bot.py --endless` runs the whole comparison.
## Endless also takes character=<id> (default ronin, Kane) and start_wave=N: the first wave played is N, at full
## health and with nothing carried over from earlier waves. Such a run is not a natural run and is reported apart.
## zoom=<ortho size> (Endless) holds the camera there, 5 closest to 24 farthest; without it the camera's default.
## `assassin_attacks` lists every assassin wind-up with whether its chest was on screen at the start and at the strike.

const ShadowStyleMeter := preload("res://tests/tools/lab_bot/shadow_style_meter.gd")
const StyleWiring := preload("res://game/playtest/arena_style_wiring.gd")
const RunSettlement := preload("res://game/playtest/arena_run_settlement.gd")
const ARENA := "res://game/playtest/playtest_arena.tscn"
const HABITS: Array[String] = ["varied", "normal", "repeat", "repeat_heavy"]

const RUN_LIMIT_TICKS := 60 * 60 * 10
## Defence: the share of incoming attacks the bot answers at all, the share of answers that are a dodge (the rest
## are a guard) and how long before the strike it presses (uniform, seconds).
const REACT_CHANCE := 0.6
const DODGE_SHARE := 0.5
const LEAD_MIN := 0.03
const LEAD_MAX := 0.40
const MELEE_THREAT_M := 3.5
const REACH := {&"katana": 2.0, &"gauntlets": 1.4, &"twin_blades": 2.0, &"chain_whip": 3.8, &"bow": 7.0}
## Ticks K is held for a heavy on a weapon that charges (second charge level of gauntlets and bow).
const CHARGE_HOLD := {&"gauntlets": 34, &"bow": 30}

var _weapons: Array[StringName] = [&"katana"]
var _habit := "varied"
var _seed := 1
var _out := ""
var _scratch := ""

var _arena: Node
var _player: Node3D
var _meter: ShadowStyleMeter
var _attack_rng := RandomNumberGenerator.new()
var _defence_rng := RandomNumberGenerator.new()
var _tick := 0
var _held: Dictionary = {}
## Scheduled key changes of the running attack step: {at, code, pressed}.
var _queue: Array[Dictionary] = []
var _busy_until := 0
var _segment := 0
var _threats: Dictionary = {}
var _guard_until := -1
var _absorb_until := -1
var _taken_by_attack: Dictionary = {}
var _outcomes: Dictionary = {}
var _defence := {"threats": 0, "dodges": 0, "guards": 0, "ignored": 0}
var _actions: Dictionary = {}
var _presses: Dictionary = {}
var _endless := false
var _variety_on := true
var _limit_s := 600.0
var _character := &"ronin"
var _start_wave := 1
var _zoom := 0.0
var _effects: int = -1
var _assassin_state: Dictionary = {}
var _assassin_open: Dictionary = {}
var _assassin_attacks: Array[Dictionary] = []
var _killed_by := ""
var _seen_enemies: Dictionary = {}
var _deaths: Dictionary = {}
var _spawned: Dictionary = {}
var _lancer_cue: Dictionary = {}
var _cue_flashes := {"total": 0, "beyond_issen_range": 0}
var _last_progress := 0
var _stalls: Array[Dictionary] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		if pair.size() != 2:
			continue
		match pair[0]:
			"weapons":
				_weapons.assign(Array(pair[1].split(",")).map(func(id: String) -> StringName: return StringName(id)))
			"habit": _habit = pair[1]
			"seed": _seed = int(pair[1])
			"out": _out = pair[1]
			"scratch": _scratch = pair[1]
			"mode": _endless = pair[1] == "endless"
			"variety": _variety_on = pair[1] != "off"
			"limit_s": _limit_s = float(pair[1])
			"character": _character = StringName(pair[1])
			"start_wave": _start_wave = maxi(int(pair[1]), 1)
			"zoom": _zoom = float(pair[1])
			"effects": _effects = int(pair[1])
	call_deferred("_run")


func _fail(message: String) -> void:
	printerr("LAB_BOT ERROR " + message)
	quit(2)


## Every file the game could write goes into the scratch folder. The runner also gives the process a private HOME.
func _isolate() -> void:
	IsolatedUserConfig.begin("lab_bot")
	InputSettings.config_path = _scratch.path_join("input.cfg")
	CharacterRegistry.config_path = _scratch.path_join("character.cfg")
	WeaponRegistry.config_path = _scratch.path_join("loadout.cfg")
	SkillProfile.config_path = _scratch.path_join("skills.cfg")
	RunRecords.config_path = _scratch.path_join("records.cfg")
	PlaytestLogger.log_dir = _scratch.path_join("playtest_logs")
	SkillRuntime.profile = null
	GameSettings.reload()


func _run() -> void:
	if _out.is_empty() or _scratch.is_empty() or not HABITS.has(_habit):
		_fail("need out=, scratch= and habit in %s" % str(HABITS))
		return
	_isolate()
	if _effects >= 0:
		GameSettings.set_effects_level(_effects)
	if not CharacterRegistry.select(_character) or CharacterRegistry.resolve_id(_character) != _character:
		_fail("cannot play %s" % _character)
		return
	_attack_rng.seed = hash("attack %d" % _seed)
	_defence_rng.seed = hash("defence %d" % _seed)
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = _endless
	PlaytestSession.tutorial = false
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = _seed
	seed(_seed)
	_arena = (load(ARENA) as PackedScene).instantiate()
	# Swap in the measuring meter before _ready, in all three places that hold it.
	_meter = ShadowStyleMeter.new()
	_arena.set("style_meter", _meter)
	_arena.set("_style_wiring", StyleWiring.new(_meter, _arena.get("stats"), _arena.get("mastery")))
	_arena.set("_settlement", RunSettlement.new(_arena.get("stats"), _meter, _arena.get("mastery")))
	root.add_child(_arena)
	current_scene = _arena
	for i in 600:
		await physics_frame
		if bool(_arena.get("ready_ok")):
			break
	if not bool(_arena.get("ready_ok")):
		_fail("arena not ready")
		return
	_player = _arena.get("player") as Node3D
	if not bool(_player.call("set_loadout", WeaponRegistry.build_loadout(_weapons))):
		_fail("cannot equip %s" % str(_weapons))
		return
	_player.connect("damaged", _on_damaged)
	if _endless:
		if not _variety_on:
			_arena.set("_variety", null)  # before the first wave: every slot is the formula's grunt
		_arena.set("wave", _start_wave - 1)  # before the first wave too: the director counts on from here
		if _zoom > 0.0:
			(_arena.get("camera_rig") as AshCombatCamera).set_zoom_target(_zoom)
		await _play_endless()
	else:
		await _play()


func _play() -> void:
	var rank_ticks: Array[int] = [0, 0, 0, 0, 0, 0]
	var hitless_rank_ticks: Array[int] = [0, 0, 0, 0, 0, 0]
	var wave_starts: Array[int] = []
	var hitless_peak := 0
	var last_action := ""
	while _tick < RUN_LIMIT_TICKS and not bool(_arena.get("finished")):
		_think()
		await physics_frame
		_tick += 1
		rank_ticks[_meter.rank_index] += 1
		hitless_rank_ticks[_meter.hitless.rank_index] += 1
		hitless_peak = maxi(hitless_peak, _meter.hitless.rank_index)
		if int(_arena.get("wave")) > wave_starts.size():
			wave_starts.append(_tick)
		var label := String(_player.call("get_state_label"))
		if label != last_action:
			last_action = label
			if label.begins_with("attack:") or label in ["dodge", "guard", "issen", "slam"]:
				_actions[label] = int(_actions.get(label, 0)) + 1
	var finished := bool(_arena.get("finished"))
	_release_all()
	for i in 30:
		await physics_frame
	var summary: Dictionary = (_arena.get("_last_summary") as Dictionary).duplicate(true)
	var waves: Array[float] = []
	for i in wave_starts.size():
		var end: int = wave_starts[i + 1] if i + 1 < wave_starts.size() else _tick
		waves.append(snappedf((end - wave_starts[i]) / 60.0, 0.1))
	var minutes := maxf(_tick / 3600.0, 0.001)
	var names := _meter.config.rank_names
	var share := {}
	var hitless_share := {}
	for i in names.size():
		share[names[i]] = snappedf(float(rank_ticks[i]) / maxi(_tick, 1), 0.001)
		hitless_share[names[i]] = snappedf(float(hitless_rank_ticks[i]) / maxi(_tick, 1), 0.001)
	var economy: Dictionary = summary.get("economy", {})
	var stats: AshRunStats = _arena.get("stats")
	var result := {
		"source": "BOT (tests/tools/lab_bot), not human play",
		"seed": _seed, "weapons": _weapons.map(func(id: StringName) -> String: return String(id)), "habit": _habit,
		"outcome": String(summary.get("outcome", "TIMEOUT")) if finished else "TIMEOUT",
		"ticks": _tick, "effects": GameSettings.effects_level(),
		"sim_s": snappedf(_tick / 60.0, 0.1), "wave_s": waves, "waves_reached": wave_starts.size(),
		"kills": int(_arena.get("kills")), "hits_taken": stats.hits_taken, "damage_taken": stats.damage_taken,
		"damage_by_attack": _taken_by_attack, "defence": _defence, "attack_outcomes": _outcomes,
		"issen": stats.issen, "player_falls": int(_arena.get("player_falls")),
		"health_end": float(_player.get("health")), "max_health": float(_player.get("max_health")),
		"rank_share": share, "peak_rank": stats.best_rank, "final_rank": _meter.rank_name(),
		"points_final": snappedf(_meter.points, 0.1), "max_combo": stats.max_combo,
		"gained": snappedf(_meter.totals["gained"], 0.1), "lost": snappedf(_meter.totals["lost"], 0.1),
		"decayed": snappedf(_meter.totals["decayed"], 0.1),
		"gained_per_min": snappedf(_meter.totals["gained"] / minutes, 0.1),
		"scoring_events": _meter.scoring_events, "looped_events": _meter.looped_events,
		"gained_by_event": _meter.gained_by_event, "gained_by_move": _meter.gained_by_move,
		"hitless": {"rank_share": hitless_share, "peak_rank": names[hitless_peak],
			"final_rank": _meter.hitless.rank_name(), "points_final": snappedf(_meter.hitless.points, 0.1),
			"gained_per_min": snappedf(_meter.hitless.totals["gained"] / minutes, 0.1)},
		"cinders": int((economy.get("cinders", {}) as Dictionary).get("total", -1)),
		"cinder_detail": economy.get("cinders", {}), "mastery": economy.get("mastery", {}),
		"souls_absorbed": int((_arena.get("mastery") as MasteryTracker).souls_absorbed),
		"actions": _actions, "presses": _presses,
		"isolation": _isolation(),
	}
	if not _write(result):
		return
	_arena.queue_free()
	for i in 6:
		await process_frame
	print("LAB_BOT_DONE %s %s seed=%d %s sim=%.1f" % [",".join(_weapons), _habit, _seed, result.outcome, _tick / 60.0])
	quit(0)


func _isolation() -> Dictionary:
	return {"user_data_dir": OS.get_user_data_dir(), "blocked_real_writes": UserConfig.blocked_count,
		"wrote_skills": FileAccess.file_exists(SkillProfile.config_path),
		"wrote_records": FileAccess.file_exists(RunRecords.config_path),
		"real_skills_exists": FileAccess.file_exists(SkillProfile.DEFAULT_PATH),
		"real_records_exists": FileAccess.file_exists(RunRecords.DEFAULT_PATH),
		"repo_log": (_arena.get("logger") as PlaytestLogger).repo_log_path}


func _write(result: Dictionary) -> bool:
	var file := FileAccess.open(_out, FileAccess.WRITE)
	if file == null:
		_fail("cannot write %s" % _out)
		return false
	file.store_string(JSON.stringify(result, "\t"))
	file.close()
	return true


func _on_damaged(result: Dictionary) -> void:
	var outcome := String(result.get("outcome", ""))
	_outcomes[outcome] = int(_outcomes.get(outcome, 0)) + 1
	var damage := float(result.get("damage", 0.0))
	if damage > 0.0:
		var attack := String(result.get("attack", ""))
		_killed_by = attack
		var row: Dictionary = _taken_by_attack.get(attack, {"count": 0, "damage": 0.0})
		row.count += 1
		row.damage += damage
		_taken_by_attack[attack] = row


# ---------------------------------------------------------------- input

func _send(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)


func _hold(code: int, on: bool) -> void:
	if bool(_held.get(code, false)) == on:
		return
	_held[code] = on
	_send(code, on)
	if on:
		var name := OS.get_keycode_string(code as Key)
		_presses[name] = int(_presses.get(name, 0)) + 1


func _release_all() -> void:
	_queue.clear()
	for code: int in _held.keys():
		_hold(code, false)


## Press `code` `delay` ticks from now and let go `length` ticks later.
func _press(code: int, delay: int = 0, length: int = 2) -> void:
	_queue.append({"at": _tick + delay, "code": code, "pressed": true})
	_queue.append({"at": _tick + delay + length, "code": code, "pressed": false})


func _run_queue() -> void:
	var later: Array[Dictionary] = []
	for row in _queue:
		if int(row.at) <= _tick:
			_hold(int(row.code), bool(row.pressed))
		else:
			later.append(row)
	_queue = later


## WASD toward a world direction (ZERO releases), through the player's camera basis.
func _steer(world: Vector3) -> void:
	var x := 0.0
	var y := 0.0
	if world.length_squared() > 0.0001:
		var dir := world.normalized()
		x = dir.dot(_player.camera_right)
		y = dir.dot(_player.camera_back)
	_hold(KEY_D, x > 0.38)
	_hold(KEY_A, x < -0.38)
	_hold(KEY_S, y > 0.38)
	_hold(KEY_W, y < -0.38)


# ---------------------------------------------------------------- behaviour

func _flat(at: Vector3) -> Vector3:
	var off: Vector3 = at - _player.motor.global_position
	return Vector3(off.x, 0.0, off.z)


func _nearest() -> Node3D:
	var best: Node3D = null
	for enemy: Node3D in _arena.get("grunts"):
		if enemy.has_method("is_dead") and enemy.is_dead():
			continue
		if best == null or _flat(enemy.global_position).length_squared() < _flat(best.global_position).length_squared():
			best = enemy
	return best


func _think() -> void:
	_run_queue()
	if _player.is_dead():
		return
	if _defend():
		return
	if _tick < _guard_until:
		_steer(Vector3.ZERO)
		return
	_hold(KEY_L, false)
	if _absorb():
		return
	var target := _nearest()
	if target == null:
		_steer(Vector3.ZERO)
		return
	var off := _flat(target.global_position)
	var weapon: StringName = _player.active_weapon().id
	var reach := float(REACH.get(weapon, 2.0))
	var mid_step := _tick < _busy_until
	if off.length() > reach:
		_steer(off)
		if mid_step:
			return  # a started step finishes; no new attack out of reach
		return
	# In reach: a short lean toward a target that is well off the facing, otherwise stand.
	var facing: Vector3 = _player.motor.facing
	_steer(off if facing.dot(off.normalized()) < 0.5 else Vector3.ZERO)
	if not mid_step:
		_next_step(weapon, off)


## The only part that differs between habits.
func _next_step(weapon: StringName, off: Vector3) -> void:
	match _habit:
		"repeat":
			_press(KEY_J)
			_busy_until = _tick + 9
		"repeat_heavy":
			_press(KEY_K)
			_busy_until = _tick + 9
		"normal":
			# A light chain of three or four, then now and then a heavy or a dodge, else a short breather.
			var presses := 3 + _attack_rng.randi_range(0, 1)
			for i in presses:
				_press(KEY_J, i * 14)
			var end := presses * 14 + 6
			var roll := _attack_rng.randf()
			if roll < 0.25:
				end += _heavy(weapon, end) + 20
			elif roll < 0.35:
				_press(KEY_F, end + 8)
				end += 36
			else:
				end += 14
			_busy_until = _tick + end
		"varied":
			_varied(weapon, off)


func _heavy(weapon: StringName, delay: int) -> int:
	var hold := int(CHARGE_HOLD.get(weapon, 2))
	_press(KEY_K, delay, hold)
	return hold + 2


## Segments in a fixed rotation: light chain, heavy, launcher with air follow-up, dash attack, light-heavy route and,
## with a second weapon, a switch.
func _varied(weapon: StringName, off: Vector3) -> void:
	var segments := 6 if _weapons.size() > 1 else 5
	var end := 0
	match _segment % segments:
		0:
			for i in 3:
				_press(KEY_J, i * 13)
			end = 48
		1:
			end = _heavy(weapon, 0) + 34
		2:
			_press(KEY_O, 0, 28)  # held: launcher, then the follow jump
			_press(KEY_J, 42)
			_press(KEY_J, 54)
			_press(KEY_J, 66)
			_press(KEY_I, 80)
			end = 122
		3:
			_steer(off)
			_press(KEY_F)
			_press(KEY_J, 4)
			end = 40
		4:
			_press(KEY_J, 0)
			_press(KEY_J, 13)
			end = 26 + _heavy(weapon, 26) + 30
		5:
			_press(KEY_TAB)
			end = 12
	_segment += 1
	_busy_until = _tick + end


# ---------------------------------------------------------------- defence

## One decision per incoming attack (enemy strike or bolt), from its own seeded stream.
func _defend() -> bool:
	var seen: Dictionary = {}
	for enemy: Node3D in _arena.get("grunts"):
		if not enemy.has_method("get_threat"):
			continue
		var threat: Dictionary = enemy.call("get_threat")
		if not bool(threat.get("threatening", false)) or bool(threat.get("ranged", false)):
			continue
		if _flat(enemy.global_position).length() > _threat_range(enemy):
			continue
		var key := "e%d" % int(enemy.get("stable_id"))
		seen[key] = true
		if _answer(key, float(threat.seconds_to_strike), _flat(enemy.global_position), bool(threat.get("unblockable", false)), enemy is AshBurster):
			return true
	for child in _arena.get_children():
		if not child is AshCasterBolt:
			continue
		var bolt := child as AshCasterBolt
		var off := _flat(bolt.global_position)
		var speed := bolt.velocity.length()
		if speed <= 0.0 or bolt.velocity.normalized().dot(-off.normalized()) < 0.9:
			continue
		var key := "b%d" % bolt.get_instance_id()
		seen[key] = true
		if _answer(key, maxf(off.length() - bolt.hit_radius, 0.0) / speed, off, false):
			return true
	for key: String in _threats.keys():
		if not seen.has(key):
			_threats.erase(key)
	return false


## True on the tick the bot acts.
func _answer(key: String, seconds: float, off: Vector3, unblockable: bool, blast: bool = false) -> bool:
	var plan: Dictionary = _threats.get(key, {})
	# A countdown that jumps up is the next strike of a string: a new decision.
	if plan.is_empty() or seconds > float(plan.seconds) + 0.1:
		var react := _defence_rng.randf() < REACT_CHANCE
		var dodge := _defence_rng.randf() < DODGE_SHARE
		var lead := _defence_rng.randf_range(LEAD_MIN, LEAD_MAX)
		var side := 1.0 if _defence_rng.randf() < 0.5 else -1.0
		plan = {"react": react, "dodge": dodge, "lead": lead, "side": side, "done": false, "seconds": seconds}
		_threats[key] = plan
		_defence.threats += 1
		if not react:
			_defence.ignored += 1
	plan.seconds = seconds
	if not bool(plan.react) or bool(plan.done) or seconds > float(plan.lead):
		return false
	plan.done = true
	_release_all()
	_absorb_until = -1
	_busy_until = _tick + 20
	if bool(plan.dodge) or unblockable:
		_steer(-off if blast else Vector3(-off.z, 0.0, off.x) * float(plan.side))
		_press(KEY_F)
		_run_queue()
		_defence.dodges += 1
	else:
		_steer(off)
		_hold(KEY_L, true)
		_guard_until = _tick + int(seconds * 60.0) + 10
		_busy_until = _guard_until
		_defence.guards += 1
	return true


# ---------------------------------------------------------------- souls

## Same rule for every habit: with a soul down and no enemy closer than 3 m, stop and absorb.
func _absorb() -> bool:
	var souls: AshSoulDirector = _arena.get("souls")
	if souls.rules.absorbing:
		_steer(Vector3.ZERO)
		return true
	if _tick < _absorb_until:
		_steer(Vector3.ZERO)
		return true
	if _tick < _busy_until or not souls.rules.souls.any(func(soul: Dictionary) -> bool: return int(soul["arrive_tick"]) < 0):
		return false
	var target := _nearest()
	if target != null and _flat(target.global_position).length() < 3.0:
		return false
	if not String(_player.call("get_state_label")) in ["idle", "move"]:
		return false
	_release_all()
	_press(KEY_C, 4)
	_absorb_until = _tick + 12
	return true


## Only a lancer strikes from further off than the bot's melee range.
func _threat_range(enemy: Node3D) -> float:
	return (enemy as AshLancer)._t().lane_reach if enemy is AshLancer else MELEE_THREAT_M


# ---------------------------------------------------------------- endless

func _kind(enemy: Node) -> String:
	return (enemy.get_script() as Script).resource_path.get_file().get_basename()


## New spawns (pooled bodies come back with a new stable id) and the lancer cue flashes the player is shown.
func _watch_enemies() -> void:
	for enemy: Node3D in _arena.get("grunts"):
		var id := int(enemy.get("stable_id"))
		if not _seen_enemies.has(id):
			_seen_enemies[id] = true
			var kind := _kind(enemy)
			_spawned[kind] = int(_spawned.get(kind, 0)) + 1
			if not enemy.has_meta(&"bot_watched"):
				enemy.set_meta(&"bot_watched", true)
				if enemy.has_signal("died"):
					enemy.connect("died", _on_enemy_died)
		if enemy is AshLancer:
			var lit := bool((enemy as AshLancer).get_threat()["in_cue"])
			if lit and not bool(_lancer_cue.get(id, false)):
				_cue_flashes.total += 1
				if _flat(enemy.global_position).length() > float(_player.call("_issen_range")):
					_cue_flashes.beyond_issen_range += 1
			_lancer_cue[id] = lit
		if enemy is AshAssassin:
			_watch_assassin(enemy as AshAssassin, id)


## One row per wind-up. `edge` is how far from the screen centre the chest is (1.0 = on the edge, above it = off).
func _watch_assassin(enemy: AshAssassin, id: int) -> void:
	var was := int(_assassin_state.get(id, -1))
	var now := int(enemy.state)
	_assassin_state[id] = now
	if now == was:
		return
	var camera := (_arena.get("camera_rig") as AshCombatCamera).camera
	var size := camera.get_viewport().get_visible_rect().size
	var chest := enemy.global_position + Vector3.UP * AshAssassin.CHEST
	var at := camera.unproject_position(chest) / size * 2.0 - Vector2.ONE
	var on := (_arena.get("camera_rig") as AshCombatCamera).is_in_logical_viewport(chest)
	var edge := snappedf(maxf(absf(at.x), absf(at.y)), 0.001)
	if now == AshGrunt.State.WINDUP:
		var row := {"wave": int(_arena.get("wave")), "start_on": on, "start_edge": edge,
			"start_m": snappedf(_flat(enemy.global_position).length(), 0.01), "zoom": snappedf(camera.size, 0.1),
			"viewport": "%dx%d" % [int(size.x), int(size.y)]}
		_assassin_open[id] = row
		_assassin_attacks.append(row)
	elif now == AshGrunt.State.ACTIVE and was == AshGrunt.State.WINDUP and _assassin_open.has(id):
		var row: Dictionary = _assassin_open[id]
		row.strike_on = on
		row.strike_edge = edge


func _on_enemy_died(enemy: Node) -> void:
	var kind := _kind(enemy)
	if enemy.has_meta(AshBurster.SELF_BURST):
		kind += "_self_burst"
	_deaths[kind] = int(_deaths.get(kind, 0)) + 1
	_last_progress = _tick


func _alive_report() -> Array[String]:
	var out: Array[String] = []
	for enemy: Node3D in _arena.get("grunts"):
		var label := String(enemy.call("get_state_label")) if enemy.has_method("get_state_label") else ""
		out.append("%s %s %.1fm y=%.1f" % [_kind(enemy), label, _flat(enemy.global_position).length(), enemy.global_position.y])
	return out


func _play_endless() -> void:
	var limit := int(_limit_s * 60.0)
	var waves: Array[Dictionary] = []
	var stats: AshRunStats = _arena.get("stats")
	var kills := 0
	var damage := 0.0
	var stalled := false
	while _tick < limit and not bool(_arena.get("finished")):
		_think()
		await physics_frame
		_tick += 1
		_watch_enemies()
		var wave := int(_arena.get("wave"))
		if wave >= _start_wave and (waves.is_empty() or wave > int(waves.back().wave)):
			waves.append({"wave": wave, "start": _tick, "damage_before": stats.damage_taken})
			_last_progress = _tick
			stalled = false
		if int(_arena.get("kills")) != kills or stats.damage_taken != damage:
			kills = int(_arena.get("kills"))
			damage = stats.damage_taken
			_last_progress = _tick
		if not stalled and _tick - _last_progress > 60 * 30:
			stalled = true
			_stalls.append({"wave": wave, "at_s": snappedf(_tick / 60.0, 0.1), "alive": _alive_report()})
	_release_all()
	var died := bool(_arena.get("dead"))
	for i in waves.size():
		var row := waves[i]
		var last := i + 1 >= waves.size()
		row.seconds = snappedf(((_tick if last else int(waves[i + 1].start)) - int(row.start)) / 60.0, 0.1)
		row.damage = snappedf((stats.damage_taken if last else float(waves[i + 1].damage_before)) - float(row.damage_before), 0.1)
		row.erase("start")
		row.erase("damage_before")
	var result := {
		"source": "BOT (tests/tools/lab_bot), not human play",
		"mode": "endless", "variety": _variety_on, "seed": _seed, "habit": _habit,
		"weapons": _weapons.map(func(id: StringName) -> String: return String(id)),
		"outcome": "DIED" if died else "TIME_LIMIT", "sim_s": snappedf(_tick / 60.0, 0.1),
		"wave_reached": int(waves.back().wave) if not waves.is_empty() else 0, "waves": waves,
		"character": String(_character), "start_wave": _start_wave, "killed_by": _killed_by if died else "", "kills": int(_arena.get("kills")),
		"hits_taken": stats.hits_taken, "damage_taken": stats.damage_taken, "damage_by_attack": _taken_by_attack,
		"assassin_attacks": _assassin_attacks,
		"attack_outcomes": _outcomes, "defence": _defence, "issen": stats.issen,
		"spawned": _spawned, "deaths": _deaths, "lancer_cues": _cue_flashes, "stalls": _stalls,
		"alive_at_end": _alive_report(), "max_health": float(_player.get("max_health")),
		"isolation": _isolation(),
	}
	if not _write(result):
		return
	_arena.queue_free()
	for i in 6:
		await process_frame
	print("LAB_BOT_DONE endless variety=%s %s seed=%d %s wave=%d sim=%.1f" % ["on" if _variety_on else "off", ",".join(_weapons), _seed, result.outcome, result.wave_reached, _tick / 60.0])
	quit(0)
