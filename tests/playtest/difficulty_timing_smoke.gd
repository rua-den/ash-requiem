extends SmokeBase
## Difficulty timing (design lock R05-07): movement, wind-up and recovery of every enemy and boss family, counted in
## simulation ticks at all three levels. NORMAL holds the counts measured before difficulty touched any timing.
## Bodies are stepped by hand at 1/60 s with a fixed seed, so a level only differs by its multipliers.
##   godot --headless --fixed-fps 60 --path . --script res://tests/playtest/difficulty_timing_smoke.gd

const STEP := 1.0 / 60.0
const SEED := 20270101
const ENEMY := "res://game/enemy/"
const CAMPAIGN := "res://game/campaign/"
## Ticks (speeds: metres in one tick) on the tree before this change. "wind:" wind-ups, "rec:" recoveries.
const NORMAL := {
	"move:assassin": 0.0766668319702148, "move:bragor": 0.0399999618530273, "move:burster": 0.0699996948242188,
	"move:caster": 0.0399999618530273, "move:chainbearer": 0.0433330535888672, "move:elite": 0.0399999618530273,
	"move:gharoth": 0.0399999618530273, "move:grunt": 0.0433335304260254, "move:hammer_hand": 0.0399999618530273,
	"move:heavy": 0.0399999618530273, "move:holder": 0.0399999618530273, "move:kagari": 0.0500000044703484,
	"move:lancer": 0.0433330535888672, "move:malachar": 0.0399999618530273, "move:morthis": 0.0266666691750288,
	"move:nerissa": 0.0399999618530273, "move:puppet_grunt": 0.0433335304260254,
	"move:puppet_lancer": 0.0433330535888672, "move:riveter": 0.0433330535888672,
	"move:riveter_repair_walk": 0.0433330535888672, "move:shield": 0.0399999618530273,
	"move:varkhan": 0.0399999618530273, "move:veyr_boss": 0.0399999618530273,
	"wind:assassin.1": 36, "wind:azrakar_palms": 73, "wind:bragor_combo.1": 48, "wind:bragor_combo.2": 21,
	"wind:bragor_combo.3": 21, "wind:bragor_sweep.1": 66, "wind:burster.1": 72, "wind:caster.1": 54,
	"wind:chainbearer.1": 36, "wind:elite_combo.1": 48, "wind:elite_combo.2": 21, "wind:elite_combo.3": 21,
	"wind:elite_lunge.1": 42, "wind:elite_sweep.1": 66, "wind:gharoth_lunge.1": 76, "wind:gharoth_sweep.1": 101,
	"wind:grunt.1": 42, "wind:grunt_string.1": 42, "wind:grunt_string.2": 21, "wind:hammer_hand_sweep.1": 66,
	"wind:heavy_slam.1": 57, "wind:holder.1": 54, "wind:kagari_arc": 55, "wind:kagari_burst": 48,
	"wind:kagari_draw": 61, "wind:kagari_hang": 60, "wind:kagari_zone": 48, "wind:lancer.1": 39,
	"wind:malachar_combo.1": 84, "wind:malachar_combo.2": 21, "wind:malachar_combo.3": 21,
	"wind:malachar_lunge.1": 78, "wind:malachar_sweep.1": 103, "wind:morthis_finger_lines": 57,
	"wind:morthis_finger_lines_followup": 45, "wind:morthis_toll": 63, "wind:morthis_toll_followup": 45,
	"wind:nerissa_combo.1": 48, "wind:nerissa_combo.2": 21, "wind:nerissa_combo.3": 51, "wind:nerissa_sweep.1": 97,
	"wind:nocthar_knife.1": 46, "wind:puppet_grunt.1": 42, "wind:puppet_lancer.1": 39, "wind:riveter.1": 42,
	"wind:riveter_repair": 39, "wind:shield_lunge.1": 42, "wind:tower_archer": 45, "wind:varkhan_combo.1": 53,
	"wind:varkhan_combo.2": 21, "wind:varkhan_combo.3": 21, "wind:varkhan_lunge.1": 47, "wind:varkhan_sweep.1": 71,
	"wind:veyr_boss_sweep.1": 71, "wind:veyr_boss_veyr_slam.1": 65, "wind:ward_backdraft": 55,
	"wind:ward_feather_fall": 62, "wind:ward_feather_wait": 24,
	"rec:assassin.1": 60, "rec:azrakar_palms": 41, "rec:bragor_combo.1": 75, "rec:bragor_sweep.1": 75,
	"rec:caster.1": 42, "rec:chainbearer.1": 66, "rec:elite_combo.1": 54, "rec:elite_lunge.1": 60,
	"rec:elite_sweep.1": 72, "rec:gharoth_lunge.1": 54, "rec:gharoth_sweep.1": 54, "rec:grunt.1": 36,
	"rec:grunt_string.1": 36, "rec:hammer_hand_sweep.1": 75, "rec:heavy_slam.1": 91, "rec:holder.1": 42,
	"rec:kagari_arc": 52, "rec:kagari_draw": 57, "rec:lancer.1": 72, "rec:malachar_combo.1": 41,
	"rec:malachar_lunge.1": 45, "rec:malachar_sweep.1": 54, "rec:morthis_finger_lines": 31,
	"rec:morthis_finger_lines_followup": 22, "rec:morthis_toll": 31, "rec:morthis_toll_followup": 22,
	"rec:nerissa_combo.1": 66, "rec:nerissa_sweep.1": 66, "rec:nocthar_tail": 87, "rec:puppet_grunt.1": 36,
	"rec:puppet_lancer.1": 72, "rec:riveter.1": 28, "rec:shield_lunge.1": 81, "rec:varkhan_combo.1": 51,
	"rec:varkhan_lunge.1": 56, "rec:varkhan_sweep.1": 81, "rec:veyr_boss_sweep.1": 81,
	"rec:veyr_boss_veyr_slam.1": 78, "rec:ward_opening": 138,
}

## The player as the enemies see it: a body to aim at that takes every blow.
class Kane extends Node:
	var motor := Node3D.new()
	var hits := 0
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func receive_enemy_attack(_attack: Dictionary) -> String:
		hits += 1
		return "hit"
	func is_dead() -> bool:
		return false

class Her extends Node3D:
	func offer_ward(_at: Vector3, _center: Vector3) -> void:
		pass
	func release_ward() -> void:
		pass

var _m := {}
var _kane: Kane
var _world: Node3D

func _run() -> void:
	InputSettings.config_path = "user://test_difficulty_timing_settings.cfg"
	_remove_config()
	var seen := {}
	for id: StringName in [&"normal", &"story", &"hard"]:
		GameSettings.set_difficulty(id)
		GameSettings.reload()
		seen[id] = await _measure_all()
	if OS.get_cmdline_user_args().has("--dump"):
		for id: StringName in seen:
			print("DUMP ", id, " ", JSON.stringify(seen[id]))
	_test_normal(seen[&"normal"])
	for id: StringName in [&"story", &"hard"]:
		_test_level(id, seen[&"normal"], seen[id])
	_test_floor()
	GameSettings.set_difficulty(&"story")
	GameSettings.reload()
	var again: Dictionary = await _measure_all()
	_check(again == seen[&"story"], "the same seed measures the same Story ticks twice")
	_remove_config()
	PlaytestSession.fixed_seed = -1
	_finish("DIFFICULTY_TIMING_SMOKE")

func _remove_config() -> void:
	if FileAccess.file_exists(InputSettings.config_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSettings.config_path))
	GameSettings.reload()

func _test_normal(got: Dictionary) -> void:
	_check(got.size() == NORMAL.size(), "Normal measures %d values, expected %d" % [got.size(), NORMAL.size()])
	for key: String in NORMAL:
		_check(got.has(key) and is_equal_approx(float(got[key]), float(NORMAL[key])),
			"Normal %s is %s, was %s" % [key, got.get(key), NORMAL[key]])

func _test_level(id: StringName, normal: Dictionary, got: Dictionary) -> void:
	var level := AshDifficulty.levels()[0 if id == &"story" else 2]
	_check(level.id == id, "%s level found" % id)
	for key: String in normal:
		var base := float(normal[key])
		var value := float(got.get(key, -1.0))
		if key.begins_with("move:"):
			_check(absf(value - base * level.enemy_move_speed) < 0.0002,
				"%s %s moves %.5f a tick, expected %.5f" % [id, key, value, base * level.enemy_move_speed])
			continue
		var factor := level.enemy_windup if key.begins_with("wind:") else level.enemy_recovery
		var wanted := base * factor
		if key.begins_with("wind:"):
			wanted = maxf(wanted, minf(base, 18.0))
			_check(value >= minf(base, 18.0), "%s %s wind-up %d is not below the floor" % [id, key, int(value)])
		# Two ticks of slack: float sums of 1/60 and several parts rounded up on their own.
		_check(absf(value - wanted) <= 2.0 and value != base, "%s %s takes %d ticks, Normal %d, expected about %.1f"
			% [id, key, int(value), int(base), wanted])

func _test_floor() -> void:
	GameSettings.set_difficulty(&"hard")
	GameSettings.reload()
	_check(AshDifficulty.windup_ticks(19.0) == 18.0, "a short wind-up stops at 18 ticks")
	_check(AshDifficulty.windup_ticks(10.0) == 10.0, "a wind-up already under the floor keeps its length")
	_check(is_equal_approx(AshDifficulty.windup_ticks(48.0), 43.2), "a long wind-up scales")
	_check(is_equal_approx(AshDifficulty.windup(0.3), 0.3) and is_equal_approx(AshDifficulty.windup(0.8), 0.72),
		"the floor holds in seconds too")

# ---- measuring ---------------------------------------------------------------

func _measure_all() -> Dictionary:
	_m = {}
	_grunts()
	_ranged()
	_skirmishers()
	_elites()
	_bragor_crew()
	_tower_archer()
	_kagari()
	_morthis()
	_nocthar()
	_azrakar()
	_malachar_ward()
	await _frames(2)
	return _m.duplicate()

## A fresh floor with the player at `at`; the same seed, so every level rolls the same dice.
func _fresh(at := Vector3.ZERO) -> void:
	if _world != null:
		_world.free()
	PlaytestSession.fixed_seed = SEED
	_world = Node3D.new()
	root.add_child(_world)
	_kane = Kane.new()
	_world.add_child(_kane)
	_kane.motor.position = at

func _body(path: String, at: Vector3) -> Node3D:
	var body: Node3D = (load(path) as PackedScene).instantiate()
	if body.has_method("setup"):
		body.call("setup", _kane, null, 7, 40.0)
	_world.add_child(body)
	body.position = at
	body.set_physics_process(false)
	return body

func _state(body: Node) -> String:
	return String(body.State.keys()[body.state])

## Ticks the body from its first wind-up on and stores how long each wind-up and recovery lasts.
func _cycle(name: String, body: Node, limit := 900) -> void:
	var winds := 0
	var recoveries := 0
	var length := 0
	var last := _state(body)
	if last == "WINDUP":
		length = 0
	for i in limit:
		body._physics_process(STEP)
		var now := _state(body)
		if last == "WINDUP" or last == "RECOVERY":
			length += 1
		if now != last:
			if last == "WINDUP":
				winds += 1
				_m["wind:%s.%d" % [name, winds]] = length
			elif last == "RECOVERY":
				recoveries += 1
				_m["rec:%s.%d" % [name, recoveries]] = length
				return
			length = 0
			last = now
	if recoveries == 0 and winds == 0:
		_check(false, "%s never attacked (%s)" % [name, _state(body)])

## Metres of one tick of walking toward a player far away.
func _step_of(name: String, body: Node3D) -> void:
	var before := body.global_position
	body._physics_process(STEP)
	_m["move:" + name] = body.global_position.distance_to(before)

func _grunts() -> void:
	for path: String in [ENEMY + "grunt.tscn", CAMPAIGN + "morthis/foes/puppet_grunt.tscn"]:
		var name := path.get_file().get_basename()
		_fresh()
		_step_of(name, _body(path, Vector3(0, 0, 8)))
		_fresh()
		_cycle(name, _body(path, Vector3(0, 0, 1.5)))
	_fresh()
	var grunt := _body(ENEMY + "grunt.tscn", Vector3(0, 0, 1.5))
	grunt.state = AshGrunt.State.CLOSE
	grunt._strike_idx = 1
	grunt._physics_process(STEP)
	grunt._is_string = true
	_cycle("grunt_string", grunt)

func _ranged() -> void:
	for path: String in [ENEMY + "caster/caster.tscn", CAMPAIGN + "morthis/foes/holder.tscn"]:
		var name := path.get_file().get_basename()
		_fresh()
		_step_of(name, _body(path, Vector3(0, 0, 12)))
		_fresh()
		var caster := _body(path, Vector3(0, 0, 7))
		caster._cooldown = 0.0
		_cycle(name, caster)

func _skirmishers() -> void:
	var toward := Vector3(0, 0, -1)
	for path: String in [ENEMY + "assassin/assassin.tscn", ENEMY + "burster/burster.tscn",
			ENEMY + "chainbearer/chainbearer.tscn", ENEMY + "lancer/lancer.tscn",
			CAMPAIGN + "morthis/foes/puppet_lancer.tscn"]:
		var name := path.get_file().get_basename()
		_fresh()
		_step_of(name, _body(path, Vector3(0, 0, 9)))
		_fresh()
		var body := _body(path, Vector3(0, 0, 2.0))
		match name:
			"assassin":
				body._begin_windup()
			"burster":
				body._light_fuse()
			"chainbearer":
				body._begin_sweep(toward)
			_:
				body._begin_windup(toward)
		_cycle(name, body)

func _elites() -> void:
	var paths := {
		"elite": ENEMY + "elite.tscn",
		"varkhan": CAMPAIGN + "maps/map_two_boss.tscn",
		"veyr_boss": CAMPAIGN + "veyr/logic/boss.tscn",
		"heavy": CAMPAIGN + "veyr/logic/heavy.tscn",
		"shield": CAMPAIGN + "veyr/logic/shield.tscn",
		"bragor": CAMPAIGN + "bragor/boss/bragor.tscn",
		"hammer_hand": CAMPAIGN + "bragor/boss/hammer_hand.tscn",
		"nerissa": CAMPAIGN + "nerissa/boss/nerissa.tscn",
		"gharoth": CAMPAIGN + "gharoth/boss/gharoth.tscn",
		"malachar": CAMPAIGN + "throne/boss/malachar.tscn",
	}
	var kits := {
		"elite": ["combo", "sweep", "lunge"],
		"varkhan": ["combo", "sweep", "lunge"],
		"veyr_boss": ["veyr_slam", "sweep"],
		"heavy": ["slam"],
		"shield": ["lunge"],
		"bragor": ["sweep", "combo"],
		"hammer_hand": ["sweep"],
		"nerissa": ["sweep", "combo"],
		"gharoth": ["sweep", "lunge"],
		"malachar": ["combo", "sweep", "lunge"],
	}
	for name: String in paths:
		_fresh()
		var walker := _body(paths[name], Vector3(0, 0, 9))
		if name == "gharoth" or name == "nerissa":
			walker.state = AshGrunt.State.APPROACH
		_step_of(name, walker)
		for kind: String in kits[name]:
			_fresh()
			var body := _body(paths[name], Vector3(0, 0, 6.0 if kind == "lunge" else 2.0))
			if kind == "slam":
				body._start_slam(Vector3(0, 0, -1))
			else:
				body._begin_windup(kind)
			# Bosses with a follow-up attack would chain past the recovery being counted.
			if "_follow" in body:
				body._follow = false if body._follow is bool else ""
			_cycle("%s_%s" % [name, kind], body)

func _bragor_crew() -> void:
	var riveter_scene := CAMPAIGN + "bragor/boss/riveter.tscn"
	_fresh()
	_step_of("riveter", _body(riveter_scene, Vector3(0, 0, 9)))
	_fresh()
	_cycle("riveter", _body(riveter_scene, Vector3(0, 0, 1.5)))
	_fresh(Vector3(0, 0, 20))
	var smith := _body(CAMPAIGN + "bragor/boss/bragor.tscn", Vector3.ZERO)
	var riveter := _body(riveter_scene, Vector3(0, 0, 2.0))
	riveter.smith = smith
	smith.state = AshGrunt.State.RECOVERY
	for i in 200:
		riveter._physics_process(STEP)
		if riveter.repairs > 0:
			_m["wind:riveter_repair"] = i + 1
			break
	_fresh(Vector3(0, 0, 20))
	var far_smith := _body(CAMPAIGN + "bragor/boss/bragor.tscn", Vector3.ZERO)
	var walking := _body(riveter_scene, Vector3(0, 0, 9))
	walking.smith = far_smith
	_step_of("riveter_repair_walk", walking)

func _tower_archer() -> void:
	_fresh()
	var archer := _body(CAMPAIGN + "nerissa/boss/tower_archer.tscn", Vector3(0, 0, 7))
	archer._wait = 0.0
	archer._physics_process(STEP)
	_m["wind:tower_archer"] = archer.arrow.hold_left if is_instance_valid(archer.arrow) else -1.0

func _kagari_body() -> Node3D:
	var boss: Node3D = (load(CAMPAIGN + "garden/boss/kagari_demon.tscn") as PackedScene).instantiate()
	boss.setup(_kane, null, 7, 0.0, Vector3.ZERO)
	_world.add_child(boss)
	boss.position = Vector3(0, 0, 6)
	boss.set_physics_process(false)
	boss.auto_attack = false
	return boss

## Ticks Kagari spends in `named` once she is in it.
func _kagari_span(boss: Node, named: String) -> int:
	var inside := false
	var length := 0
	for i in 900:
		boss._physics_process(STEP)
		var now := String(boss.State.keys()[boss.state])
		if inside:
			length += 1
			if now != named:
				return length
		elif now == named:
			inside = true
	return -1

func _kagari() -> void:
	_fresh()
	var walker := _kagari_body()
	var before := walker.global_position
	walker._walk(Vector3(1, 0, 0), STEP)
	_m["move:kagari"] = walker.global_position.distance_to(before)
	for attack: StringName in [&"low_arc", &"held_arrows", &"still_zone"]:
		_fresh()
		var boss := _kagari_body()
		boss.perform(attack)
		match attack:
			&"low_arc":
				_m["wind:kagari_arc"] = boss.arc.warn_ticks
				_m["rec:kagari_arc"] = _kagari_span(boss, "RECOVERY")
			&"held_arrows":
				_m["wind:kagari_draw"] = _kagari_span_from_now(boss, "WINDUP")
				_m["wind:kagari_hang"] = boss.arrows.map(func(a: Node) -> float: return a.hold_left).min()
				_m["rec:kagari_draw"] = _kagari_span_from_now(boss, "RECOVERY")
			&"still_zone":
				_m["wind:kagari_zone"] = boss.zone.def.warn_ticks
	_fresh(Vector3(0, 0, 5.2))
	var near := _kagari_body()
	near.perform(&"low_arc")
	_m["wind:kagari_burst"] = near.burst.warn_ticks

## The same count for a state she is already in.
func _kagari_span_from_now(boss: Node, named: String) -> int:
	for i in 900:
		boss._physics_process(STEP)
		if String(boss.State.keys()[boss.state]) != named:
			return i + 1
	return -1

func _morthis_body() -> Node3D:
	var boss: Node3D = (load(CAMPAIGN + "morthis/boss/morthis.tscn") as PackedScene).instantiate()
	boss.setup(_kane, null, 7, 0.0, Vector3.ZERO)
	_world.add_child(boss)
	boss.set_physics_process(false)
	boss.auto_attack = false
	boss.state = boss.State.IDLE
	# One string asked for and never raised keeps him on his feet.
	boss.strings = [{"body": null, "id": 0, "tag": "", "age": 0.0, "slot": 0}]
	return boss

func _morthis_span(boss: Node, named: String) -> int:
	for i in 900:
		boss.strings[0].age = 0.0
		boss._physics_process(STEP)
		if String(boss.State.keys()[boss.state]) != named:
			return i + 1
	return -1

func _morthis() -> void:
	_fresh(Vector3(0, 0, 30))
	var walker := _morthis_body()
	walker._walk(Vector3(0, 0, 20), STEP)
	_m["move:morthis"] = walker.global_position.length()
	for attack: StringName in [&"finger_lines", &"toll"]:
		for quick: bool in [false, true]:
			_fresh(Vector3(0, 0, 3))
			var boss := _morthis_body()
			boss.perform(attack, quick)
			var name := "morthis_%s%s" % [attack, "_followup" if quick else ""]
			_m["wind:" + name] = _morthis_span(boss, "TELL")
			_m["rec:" + name] = _morthis_span(boss, "RECOVERY")

func _nocthar() -> void:
	_fresh(Vector3(0, 0, 3))
	var watch: Node3D = preload("res://game/campaign/nocthar/boss/watch.gd").new()
	_world.add_child(watch)
	watch.setup(_kane, 1)
	watch.begin(false)
	var knives := 0
	var since := 0
	var was := false
	for i in 900:
		watch.advance(STEP)
		since += 1
		if watch.attacking != was:
			was = watch.attacking
			if was:
				since = 0
			else:
				knives += 1
				_m["wind:nocthar_knife.%d" % knives] = since + 1
				since = 0
		if watch.darkened:
			_m["rec:nocthar_tail"] = since
			break

func _azrakar() -> void:
	_fresh(Vector3(0, 0, 2))
	var pairs: Node3D = preload("res://game/campaign/azrakar/boss/pairs.gd").new()
	_world.add_child(pairs)
	pairs.build(_kane, 1)
	pairs.zone(pairs.Kind.FIGHT, Vector3.ZERO)
	var rose := -1
	var blows := 0
	var struck := 0
	for i in 1200:
		var before: int = pairs.strikes
		pairs.advance(STEP)
		if rose < 0 and pairs.warning:
			rose = i
		if pairs.strikes > before:
			blows += 1
			if blows == 1:
				_m["wind:azrakar_palms"] = i - rose + 1
			struck = i
		if blows > 0 and not pairs.warning:
			_m["rec:azrakar_palms" if blows == 1 else "rec:azrakar_second_blow"] = i - struck
			break

func _malachar_ward() -> void:
	const PLAN := preload("res://game/campaign/throne/logic/throne_plan.gd")
	_fresh(PLAN.THRONE_CENTER + Vector3(1.0, 0, 0))
	var her := Her.new()
	_world.add_child(her)
	var ward: Node3D = preload("res://game/campaign/throne/boss/local_ward.gd").new()
	_world.add_child(ward)
	ward.setup(_kane, her, 1)
	ward.start()
	# The wait before the first feather drops and the backdraft's beat.
	_m["wind:ward_feather_wait"] = ward._shards.back().wait if ward._shards.size() > 2 else -1.0
	var fell := -1
	var pressed := -1
	for i in 600:
		var hits := _kane.hits
		var impacts: int = ward.outside_impacts
		ward.advance(STEP)
		if fell < 0 and ward.outside_impacts > impacts:
			fell = i + 1
		if pressed < 0 and _kane.hits > hits and ward.outside_impacts == impacts:
			pressed = i + 1
		if fell > 0 and pressed > 0:
			break
	_m["wind:ward_feather_fall"] = fell
	_m["wind:ward_backdraft"] = pressed
	ward.window = true
	ward.age = 0.0
	for i in 600:
		ward.advance(STEP)
		if not ward.window:
			_m["rec:ward_opening"] = i + 1
			break
