extends SceneTree

# Skill tree BALANCE harness: one deterministic run of the real arena (real player, grunts, elite, souls, style meter) with a
# scripted attacker bot, for one skill profile, one weapon and one scenario. Prints one machine-readable line:
#   BALANCE_RESULT {json}
# scripts/skill_tree_balance.py runs the whole matrix in child processes and builds the ratio table.
#
#   godot --headless --fixed-fps 60 --path . --script res://tests/tools/balance/skill_tree_balance.gd -- \
#       profile=EMPTY|MID|MID4|MAX_A|MAX_B weapon=katana|twin_blades|gauntlets|chain_whip|bow \
#       scenario=grunts10|elite6|passive10|dummy|windows variant=0..N
#
# The flag is switched on HERE (never in shipped code): SkillTreeFlags.enabled and SkillRuntime.profile are set before the arena
# is built, so every gameplay hook (character, weapon, souls, style, aerial, chain issen) reads the profile like in a real run.
# Scenarios: grunts10 = 10 grunts, elite6 = 1 elite + 6 grunts, passive10 = 10 grunts that never attack (pure offence speed);
# dummy = one grunt with 1e6 health that never attacks, hit for DUMMY_TICKS (clean damage-per-second of the build); all with the same bot, seed and spawn ring for every profile. One fight is chaotic (a 1-tick change reorders the whole
# brawl), so the runner averages `variant` 0..N-1: each variant rotates the spawn ring and shifts the bot's attack cycle.
# windows = single grunt, guard / dodge pressed 0..WINDOW_MAX ticks before the strike; counts the ticks that give a perfect guard,
# a guard, a dodge or an Issen (the success windows) plus the resolved defensive numbers.

const ARENA_SCENE := "res://game/playtest/playtest_arena.tscn"
const SEED := 20260101
const MAX_TICKS := 5400
const SETTLE_TICKS := 300
## The bot swings only when the nearest enemy is this close (metres).
const ATTACK_DIST := 2.3
const ABSORB_FREE_DIST := 2.6
const DODGE_DIST := 3.4
const WINDOW_MAX := 34
const DUMMY_TICKS := 1500

## One repeating attack cycle (bot clock ticks), built by _cycle(): a masher taps light every LIGHT_GAP ticks (the input buffer
## chains them as early as the moveset allows, so faster startup / recovery shows up), launcher + air follow-ups, slam, one held heavy.
const CYCLE_LEN := 330
const LIGHT_GAP := 6

static func _cycle() -> Dictionary:
	var out: Dictionary = {}
	var taps: Array[int] = []
	for t in range(0, 112, LIGHT_GAP):
		taps.append(t)
	for t in range(140, 200, LIGHT_GAP):
		taps.append(t)
	for t in range(300, 330, LIGHT_GAP):
		taps.append(t)
	for t in taps:
		out[t] = [["attack", true], ["attack", false]]
	out[120] = [["launcher", true]]
	out[136] = [["launcher", false]]
	out[210] = [["slam", true], ["slam", false]]
	out[230] = [["heavy_attack", true]]
	out[290] = [["heavy_attack", false]]
	return out

var _variant := 0
var _cycle_map: Dictionary = _cycle()
var _scenario := ""
var _arena: Node
var _player: Node3D
var _motor: Node3D
var _held: Dictionary = {}
var _keys: Dictionary = {}

# --- measurement
var _tick := 0
var _hits_landed := 0
var _damage_dealt := 0.0
var _damage_taken := 0.0
var _hits_taken := 0
var _guards := 0
var _perfect_guards := 0
var _dodges := 0
var _issens := 0
var _souls_absorbed := 0
var _heal_credited := 0.0
var _heal_effective := 0.0
var _style_peak := 0.0
var _combo_best := 0
var _rank_peak := 0
var _bound_enemies: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run")

func _arg(key: String, fallback: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(key + "="):
			return arg.trim_prefix(key + "=")
	return fallback

# ------------------------------------------------------------------ profiles

static func build_profile(name: String) -> SkillProfile:
	var tree := SkillTree.shared()
	match name:
		"EMPTY":
			return SkillProfile.new()
		"MID", "MID4":
			var top := 3 if name == "MID" else 4
			var profile := SkillProfile.new()
			for node in tree.nodes:
				if node.tier <= top:
					profile.unlocked[String(node.id)] = "a" if node.has_fork() else ""
			for style in [SkillNode.Style.EDGE, SkillNode.Style.VIGIL, SkillNode.Style.PYRE]:
				profile.add_mastery_xp(style, (1 << 20) if top >= 4 else 0, tree)
			return profile
		"MAX_A":
			return SkillRuntime.max_profile(&"a", tree)
		"MAX_B":
			return SkillRuntime.max_profile(&"b", tree)
	push_error("unknown profile %s" % name)
	return SkillProfile.new()

static func profile_cost(profile: SkillProfile) -> int:
	var total := 0
	for node in SkillTree.shared().nodes:
		if profile.is_unlocked(node.id):
			total += node.cost
	return total

# ------------------------------------------------------------------ run

func _run() -> void:
	var profile_name := _arg("profile", "EMPTY")
	var weapon_id := StringName(_arg("weapon", "katana"))
	var scenario := _arg("scenario", "grunts10")
	_variant = int(_arg("variant", "0"))
	_scenario = scenario
	IsolatedUserConfig.begin("skill_tree_balance")
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = SEED
	SkillTreeFlags.enabled = true
	var profile := build_profile(profile_name)
	SkillRuntime.profile = profile
	await _build_arena(weapon_id)
	var result: Dictionary
	if scenario == "windows":
		result = await _windows()
	else:
		result = await _fight(scenario)
	result["profile"] = profile_name
	result["weapon"] = String(weapon_id)
	result["scenario"] = scenario
	result["variant"] = _variant
	result["cinders"] = profile_cost(profile)
	print("BALANCE_RESULT ", JSON.stringify(result))
	IsolatedUserConfig.end()
	quit(0)

func _build_arena(weapon_id: StringName) -> void:
	_arena = (load(ARENA_SCENE) as PackedScene).instantiate()
	root.add_child(_arena)
	# No encounter, no wave timer: this harness spawns everything itself.
	_arena.set("runner", null)
	_arena.set("_wave_timer", 1.0e9)
	_player = _arena.get("player")
	_motor = _player.get_node("Motor") as Node3D
	var loadout := WeaponLoadout.new()
	loadout.slots = [WeaponRegistry.get_def(weapon_id)]
	_player.set_loadout(loadout)
	for action in ["attack", "heavy_attack", "launcher", "slam", "guard", "dodge", "absorb_souls", "move_up", "move_down", "move_left", "move_right"]:
		_keys[action] = _key_code(action)
	await physics_frame
	await physics_frame
	(_arena.get("director") as Node).call("set_wave", 3)
	if _scenario == "passive10" or _scenario == "dummy":
		(_arena.get("director") as Node).set("max_attackers", 0)  # nobody is ever granted an attack token
	_player.damaged.connect(_on_player_damaged)
	var souls := _arena.get("souls") as AshSoulDirector
	souls.absorbed.connect(_on_absorbed)
	_player.issen_performed.connect(func(_k: Variant, _t: Variant) -> void: _issens += 1)

# ------------------------------------------------------------------ input

func _key_code(action: String) -> int:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			var k := e as InputEventKey
			return int(k.physical_keycode if k.physical_keycode != 0 else k.keycode)
	return 0

func _press(action: String, pressed: bool) -> void:
	if _held.get(action, false) == pressed:
		return
	_held[action] = pressed
	_raw(int(_keys[action]), pressed)

func _tap(action: String) -> void:
	_press(action, true)
	_press(action, false)

func _release_all() -> void:
	for action: String in _keys:
		_press(action, false)

## Eight-way stick toward a world direction, through the player's camera basis.
func _steer(world: Vector3) -> void:
	var flat := Vector3(world.x, 0.0, world.z)
	if flat.length_squared() < 0.0001:
		for action in ["move_left", "move_right", "move_up", "move_down"]:
			_press(action, false)
		return
	flat = flat.normalized()
	var x := flat.dot(_player.camera_right as Vector3)
	var y := flat.dot(_player.camera_back as Vector3)
	_press("move_right", x > 0.38)
	_press("move_left", x < -0.38)
	_press("move_down", y > 0.38)
	_press("move_up", y < -0.38)

func _raw(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = pressed
	_player.collector.accept_input_event(ev)

# ------------------------------------------------------------------ enemies

func _enemies() -> Array:
	var out: Array = []
	for g in _arena.get("grunts"):
		if is_instance_valid(g) and bool(g.get("alive")):
			out.append(g)
	return out

func _bind_enemy(enemy: Node) -> void:
	if _bound_enemies.has(enemy.get_instance_id()):
		return
	_bound_enemies[enemy.get_instance_id()] = true
	enemy.connect("hit_taken", func(_e: Variant, event: Dictionary) -> void:
		var move := String(event.get("style_event", ""))
		if EnemyStatus.is_status_damage(move):
			return
		_hits_landed += 1
		_damage_dealt += float(event.get("damage", 0.0)))

## Fixed spawn ring (radius 4.5 / 7.0 alternating) so every profile fights the same layout.
func _spawn(index: int, count: int, elite: bool) -> Node3D:
	var scene: PackedScene = _arena.get("_elite_scene") if elite else _arena.get("_grunt_scene")
	_arena.call("_spawn_grunt", scene)
	var grunts: Array = _arena.get("grunts")
	var enemy := grunts[grunts.size() - 1] as Node3D
	var angle := TAU * float(index) / float(count) + 0.3 + 0.41 * float(_variant)
	var radius := 4.5 if index % 2 == 0 else 7.0
	enemy.global_position = Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
	_bind_enemy(enemy)
	return enemy

# ------------------------------------------------------------------ fight

func _fight(scenario: String) -> Dictionary:
	var total := 0
	if scenario == "elite6":
		_spawn(0, 7, true)
		for i in 6:
			_spawn(i + 1, 7, false)
		total = 7
	elif scenario == "dummy":
		var dummy := _spawn(0, 8, false)
		dummy.global_position = Vector3(2.0, 0.0, 0.0)
		var receiver := dummy.get_node("HitReceiver") as HitReceiver
		receiver.max_health = 1.0e6
		receiver.reset_health()
		total = 1
	else:
		for i in 10:
			_spawn(i, 10, false)
		total = 10
	var start_hp := float(_player.get("health"))
	var clear_tick := -1
	var cycle_clock := 47 * _variant
	var absorb_cooldown := 0
	var dodge_cooldown := 0
	var settle := 0
	var died := false
	while _tick < MAX_TICKS:
		await physics_frame
		_tick += 1
		_sample()
		if bool(_player.call("is_dead")):
			died = true
			break
		if scenario == "dummy" and _tick >= DUMMY_TICKS:
			break
		var alive := _enemies()
		if alive.is_empty() and clear_tick < 0:
			clear_tick = _tick
		if clear_tick >= 0:
			settle += 1
			if settle > SETTLE_TICKS:
				break
		var nearest: Node3D = null
		var nearest_d := INF
		for e in alive:
			var d := (e as Node3D).global_position - _motor.global_position
			d.y = 0.0
			if d.length() < nearest_d:
				nearest_d = d.length()
				nearest = e
		if nearest != null:
			_steer(nearest.global_position - _motor.global_position)
			if nearest_d < ATTACK_DIST:
				for entry: Array in _cycle_map.get(cycle_clock % CYCLE_LEN, []):
					_press(String(entry[0]), bool(entry[1]))
				cycle_clock += 1
		else:
			_steer(Vector3.ZERO)
			_press("heavy_attack", false)
		# Defence: one dodge per telegraph, pressed when a close enemy enters its Issen cue (as a decent player would).
		dodge_cooldown = maxi(dodge_cooldown - 1, 0)
		if dodge_cooldown == 0 and _scenario != "passive10":
			for e in alive:
				if (e as Node3D).global_position.distance_to(_motor.global_position) > DODGE_DIST or not e.has_method("get_threat"):
					continue
				var threat: Dictionary = e.get_threat()
				if bool(threat.get("threatening", false)) and bool(threat.get("in_cue", false)):
					_tap("dodge")
					dodge_cooldown = 45
					break
		# Absorb souls whenever nobody is on top of the bot.
		absorb_cooldown = maxi(absorb_cooldown - 1, 0)
		var souls := _arena.get("souls") as AshSoulDirector
		if absorb_cooldown == 0 and not souls.rules.souls.is_empty() and not souls.rules.absorbing and nearest_d > ABSORB_FREE_DIST:
			_tap("absorb_souls")
			absorb_cooldown = 18
	_release_all()
	var snap: Dictionary = (_arena.get("style_meter") as StyleMeter).snapshot()
	return {
		"enemies": total, "kills": int(_arena.get("kills")), "cleared": clear_tick >= 0, "died": died,
		"ticks_to_clear": clear_tick if clear_tick >= 0 else MAX_TICKS, "ticks_run": _tick,
		"hits_landed": _hits_landed, "damage_dealt": snappedf(_damage_dealt, 0.1),
		"damage_taken": snappedf(_damage_taken, 0.1), "hits_taken": _hits_taken,
		"guards": _guards, "perfect_guards": _perfect_guards, "dodges": _dodges, "issens": _issens,
		"souls_absorbed": _souls_absorbed, "heal_credited": snappedf(_heal_credited, 0.1), "heal_effective": snappedf(_heal_effective, 0.1),
		"style_peak": snappedf(_style_peak, 0.1), "style_final": snappedf(float(snap["points"]), 0.1),
		"combo_best": maxi(_combo_best, int(snap["best_combo"])), "rank_peak": _rank_peak,
		"hp_start": start_hp, "hp_end": snappedf(float(_player.get("health")), 0.1), "max_hp": float(_player.get("max_health")),
	}

func _sample() -> void:
	var meter := _arena.get("style_meter") as StyleMeter
	_style_peak = maxf(_style_peak, meter.points)
	_combo_best = maxi(_combo_best, meter.best_combo)
	_rank_peak = maxi(_rank_peak, meter.rank_index)

func _on_player_damaged(result: Dictionary) -> void:
	match String(result.get("outcome", "")):
		"hit":
			_hits_taken += 1
			_damage_taken += float(result.get("damage", 0.0))
		"guard":
			_guards += 1
			_damage_taken += float(result.get("damage", 0.0))
		"perfect_guard":
			_perfect_guards += 1
		"dodge":
			_dodges += 1

func _on_absorbed(souls: int, heal: float) -> void:
	_souls_absorbed += souls
	_heal_credited += heal
	var max_hp := float(_player.get("max_health"))
	var hp := float(_player.get("health"))
	# The reward is already applied when this fires; effective heal is what the bar actually gained (capped at max).
	_heal_effective += minf(heal, maxf(max_hp - (hp - heal), 0.0))

# ------------------------------------------------------------------ success windows

var _outcomes: Array[String] = []
var _issen: Array[String] = []

func _windows() -> Dictionary:
	var grunt: Node3D = _spawn(0, 1, false)
	_player.damaged.connect(func(r: Dictionary) -> void: _outcomes.append(String(r.get("outcome", ""))))
	_player.issen_performed.connect(func(k: Variant, _t: Variant) -> void: _issen.append(String(k)))
	var guard_counts := {"perfect_guard": 0, "guard": 0, "hit": 0, "other": 0}
	var dodge_counts := {"dodge": 0, "issen": 0, "hit": 0, "other": 0}
	var guard_perfect_leads: Array[int] = []
	var issen_leads: Array[int] = []
	for lead in range(0, WINDOW_MAX + 1):
		var g := await _trial(grunt, &"guard", lead, true)
		guard_counts[g if guard_counts.has(g) else "other"] += 1
		if g == "perfect_guard":
			guard_perfect_leads.append(lead)
	for lead in range(0, WINDOW_MAX + 1):
		var d := await _trial(grunt, &"dodge", lead, false)
		dodge_counts[d if dodge_counts.has(d) else "other"] += 1
		if d == "issen":
			issen_leads.append(lead)
	var def: WeaponDef = _player.call("_def")
	var chain := SkillRuntime.chain_issen_tuning(AshChainIssenTuning.shared())
	return {
		"perfect_guard_window": guard_counts["perfect_guard"], "guard_window": guard_counts["guard"],
		"dodge_window": dodge_counts["dodge"], "issen_window": dodge_counts["issen"],
		"perfect_guard_leads": guard_perfect_leads, "issen_leads": issen_leads,
		"perfect_guard_ticks": int(_player.call("_perfect_guard_ticks")),
		"dodge_invuln_ticks": int(_player.get("dodge_invuln_ticks")),
		"post_hit_invuln_ticks": int(_player.get("post_hit_invuln_ticks")),
		"max_hp": float(_player.get("max_health")),
		"last_stand_heal": float(_player.get("last_stand_heal")),
		"issen_range_m": float(def.issen_range_m) if def != null else 0.0,
		"issen_slowmo_seconds": float(def.issen_slowmo_seconds) if def != null else 0.0,
		"guard_chip": float(def.guard_chip) if def != null else 0.0,
		"guard_walk_factor": float(def.guard_walk_factor) if def != null else 0.0,
		"chain_issen_window_ticks": int(chain.window_ticks),
	}

func _trial(grunt: Node3D, action: StringName, lead_ticks: int, hold: bool) -> String:
	_player.reset_player()
	_player.set("health", 100.0)
	_outcomes.clear()
	_issen.clear()
	grunt.call("_end_attack")
	grunt.set("state", AshGrunt.State.CIRCLE)
	grunt.global_position = _motor.global_position + Vector3(0.0, 0.0, -1.4)
	for i in 10:
		await physics_frame
	var pressed := false
	var seen_windup := false
	var key: int = _key_code(String(action))
	for i in 1200:
		await physics_frame
		var threat: Dictionary = grunt.get_threat()
		if bool(threat.get("threatening", false)):
			seen_windup = true
			if not pressed and float(threat.get("seconds_to_strike", 99.0)) * 60.0 <= float(lead_ticks):
				_raw(key, true)
				if not hold:
					_raw(key, false)
				pressed = true
		if seen_windup and not bool(threat.get("threatening", false)) and (not _outcomes.is_empty() or not _issen.is_empty()):
			break
		if seen_windup and String(grunt.get("last_attack_result")) == "miss" and grunt.get_state_label() == "recovery":
			break
	if hold:
		_raw(key, false)
	for i in 20:
		await physics_frame
	if not _issen.is_empty():
		return "issen"
	return _outcomes[0] if not _outcomes.is_empty() else "miss"
