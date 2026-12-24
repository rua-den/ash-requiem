extends "res://tests/playtest/support/issen_arena_harness.gd"

# P5-F07 accidental-trigger battery: timing-blind input against real Combat Lab enemies, per weapon.
# Schedules never read a cue or an enemy. Only what the contract states is asserted: no input and
# attack-only mashing give no Issen. Every other rate is an observation; no pass line is documented.
# The player is healed to keep a fixed sample length, and dead enemies are replaced.

const ROSTER: Array[StringName] = [&"grunt", &"grunt", &"elite", &"caster"]
const TICKS := 60 * 20
const SEEDS: Array[int] = [11, 29, 47]
## [name, seed list]. "dodge_N" presses Dodge every N ticks with no other defence.
const PATTERNS: Array = [
	["passive", [11]],
	["attack_mash", SEEDS],
	["all_mash", SEEDS],
	["dodge_24", [11]],
	["guard_attack_mash", [11, 29]],
]
const CODES: Array[int] = [KEY_J, KEY_K, KEY_F, KEY_L, KEY_W, KEY_A, KEY_S, KEY_D]

var _input_rng := RandomNumberGenerator.new()
var _held: Dictionary = {}
var _next: Dictionary = {}
var _count: Dictionary = {}
var _cue: Dictionary = {}
var _totals: Dictionary = {}


## Weapons this file covers (one file per weapon keeps each run inside the runner's time limit).
func _weapons() -> Array[StringName]:
	return []


func _patterns(_weapon: StringName) -> Array:
	return PATTERNS


func _checks_replay() -> bool:
	return false


func _tag() -> String:
	return ""


## True where one seed may end a cell without a cue: the cell then needs one cue per seed
## over all its seeds together, and never more than the standard SEEDS ask (extra seeds are extra evidence).
func _pools_cues() -> bool:
	return false


## Per-file limits on the aggregated "weapon pattern" totals.
func _check_totals(_rates: Dictionary) -> void:
	pass


func _set_held(code: int, down: bool) -> void:
	if bool(_held.get(code, false)) != down:
		_held[code] = down
		_key(code, down)


func _every(slot: String, tick: int, low: int, high: int) -> bool:
	if tick < int(_next.get(slot, 0)):
		return false
	_next[slot] = tick + _input_rng.randi_range(low, high)
	return true


func _drive(pattern: String, tick: int) -> void:
	if pattern == "passive":
		return
	if pattern.begins_with("dodge_"):
		if tick % int(pattern.trim_prefix("dodge_")) == 0:
			_tap(KEY_F)
		return
	if _every("walk", tick, 15, 45):
		var walk: int = [KEY_W, KEY_A, KEY_S, KEY_D, 0][_input_rng.randi_range(0, 4)]
		for code: int in [KEY_W, KEY_A, KEY_S, KEY_D]:
			_set_held(code, code == walk)
	if _every("light", tick, 4, 14):
		_tap(KEY_J)
	if pattern == "guard_attack_mash":
		_set_held(KEY_L, true)
		# A short release now and then: Perfect Guard needs a fresh raise.
		if _every("regrip", tick, 10, 40):
			_set_held(KEY_L, false)
		return
	if _every("heavy", tick, 12, 40):
		_tap(KEY_K)
	if pattern == "all_mash":
		if _every("dodge", tick, 8, 45):
			_tap(KEY_F)
		if _every("guard", tick, 6, 30):
			_set_held(KEY_L, not bool(_held.get(KEY_L, false)))


func _refill(made: Array) -> void:
	for i in ROSTER.size():
		var enemy: Variant = made[i]
		if enemy != null and is_instance_valid(enemy) and (_arena.get("grunts") as Array).has(enemy) and not enemy.is_dead():
			continue
		var angle := TAU * _input_rng.randf()
		var at: Vector3 = _player.motor.global_position + Vector3(cos(angle), 0.0, sin(angle)) * 3.0
		made[i] = _arena.call("spawn_enemy", ROSTER[i], Vector3(clampf(at.x, -9.0, 9.0), 0.0, clampf(at.z, -9.0, 9.0)))


## Counts cue windows that open inside the weapon's Issen range: the chances a blind press could hit.
func _watch_cues() -> void:
	for enemy: Node3D in _arena.get("grunts"):
		if not enemy.has_method("get_threat"):
			continue
		var open := bool(enemy.call("get_threat").get("in_cue", false))
		var id := enemy.get_instance_id()
		if open and not bool(_cue.get(id, false)) and _offset(enemy).length() <= _player.active_weapon().issen_range_m:
			_count["cues"] += 1
		_cue[id] = open


func _sample(weapon: StringName, pattern: String, seed_value: int) -> Dictionary:
	await _open_arena(weapon, seed_value)
	_input_rng.seed = seed_value
	_held.clear()
	_next.clear()
	_cue.clear()
	_count = {"cues": 0, "true": 0, "deflect": 0, "counter": 0, "chain": 0, "perfect_guard": 0, "hit": 0}
	_player.issen_performed.connect(func(kind: String, _target: Node) -> void: _count[kind] += 1)
	_player.issen_chain.connect(func(_link: int, _kind: String, _target: Node) -> void: _count["chain"] += 1)
	_player.weapon_log.connect(func(event: String, _row: Dictionary) -> void:
		if event == "counter":
			_count["counter"] += 1)
	_player.damaged.connect(func(row: Dictionary) -> void:
		var outcome := String(row.get("outcome", ""))
		if _count.has(outcome):
			_count[outcome] += 1)
	var made: Array = [null, null, null, null]
	for tick in TICKS:
		_refill(made)
		_drive(pattern, tick)
		await physics_frame
		_watch_cues()
		_player.health = _player.max_health
	var position: Vector3 = _player.motor.global_position
	var row := _count.duplicate()
	row["end"] = [snappedf(position.x, 0.001), snappedf(position.z, 0.001)]
	for code in CODES:
		_set_held(code, false)
	await _close_arena()
	return row


func _run() -> void:
	IsolatedUserConfig.begin(_tag().to_lower())
	var args := OS.get_cmdline_user_args()
	for weapon in _weapons():
		for spec: Array in _patterns(weapon):
			var pattern: String = spec[0]
			if not args.is_empty() and not args.has(String(weapon)) and not args.has(pattern):
				continue
			for seed_value: int in spec[1]:
				var row := await _sample(weapon, pattern, seed_value)
				print("ISSEN_MASH weapon=%s pattern=%s seed=%d %s" % [weapon, pattern, seed_value, JSON.stringify(row)])
				if not _pools_cues():
					_check(int(row["cues"]) > 0, "%s/%s/%d: enemies offered at least one cue" % [weapon, pattern, seed_value])
				if pattern in ["passive", "attack_mash"]:
					_check(int(row["true"]) + int(row["deflect"]) + int(row["counter"]) + int(row["chain"]) == 0,
						"%s/%s/%d: no Issen or counter without a defensive input" % [weapon, pattern, seed_value])
				var key := "%s %s" % [weapon, pattern]
				var total: Dictionary = _totals.get(key, {})
				for field in ["cues", "true", "deflect", "counter", "chain", "perfect_guard"]:
					total[field] = int(total.get(field, 0)) + int(row[field])
				_totals[key] = total
			var seeds: Array = spec[1]
			if _pools_cues():
				var offered := int(_totals["%s %s" % [weapon, pattern]]["cues"])
				var needed := mini(seeds.size(), SEEDS.size())
				_check(offered >= needed, "%s/%s: enemies offered at least %d cues over seeds %s (got %d)" % [weapon, pattern, needed, seeds, offered])
	# The battery is only evidence if a cell replays identically.
	if args.is_empty() and _checks_replay():
		var weapon: StringName = _weapons()[0]
		var first := await _sample(weapon, "all_mash", SEEDS[0])
		var again := await _sample(weapon, "all_mash", SEEDS[0])
		_check(first == again, "%s/all_mash replays identically: %s vs %s" % [weapon, first, again])
	for key: String in _totals:
		var total: Dictionary = _totals[key]
		var cues := maxf(float(total["cues"]), 1.0)
		print("ISSEN_RATE %s cues=%d true=%d (%.0f%%) deflect_or_counter=%d (%.0f%%) chain=%d perfect_guard=%d" % [
			key, total["cues"], total["true"], 100.0 * total["true"] / cues, total["deflect"] + total["counter"],
			100.0 * (total["deflect"] + total["counter"]) / cues, total["chain"], total["perfect_guard"]])
	_check_totals(_totals)
	IsolatedUserConfig.end()
	_finish(_tag())
