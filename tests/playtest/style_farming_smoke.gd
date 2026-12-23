extends "res://tests/playtest/support/issen_arena_harness.gd"

## P6-F02 mandatory proof: can repeating one safe thing reach or hold a high rank? Two halves: scripted event
## streams on the StyleMeter (exact, long), and the real player mashing real grunts. The ordering against varied
## play is asserted; how long the grind takes to the top rank is printed for the owner, because no document
## sets that number. A repeated move or short chain must never hold S or SS, on any number of targets.

const MINUTES := 60 * 60
const REAL_TICKS := 60 * 20
const WEAPONS: Array[StringName] = [&"katana", &"gauntlets", &"bow"]
const S := 4
const SS := 5
## Varied play must beat the best single button by this much with the melee weapons.
const MELEE_VARIED_RATIO := 1.4


func _run() -> void:
	IsolatedUserConfig.begin("style_farming")
	_scripted()
	for weapon in WEAPONS:
		var rows := {}
		for pattern: String in ["light", "heavy", "varied"]:
			rows[pattern] = await _play(weapon, pattern)
			var row: Dictionary = rows[pattern]
			print("real %-10s %-7s end %6.0f pts, peak %-2s, kills %2d, hits %3d" % [weapon, pattern, row.points, row.peak, row.kills, row.hits])
		var best_single := maxf(rows.light.points, rows.heavy.points)
		_check(rows.varied.hits > 0 and rows.light.hits > 0, "%s: the scripts really hit" % weapon)
		_check(rows.light.peak_index < SS and rows.heavy.peak_index < SS, "%s: 20 s of one button does not reach SS (%s / %s)" % [weapon, rows.light.peak, rows.heavy.peak])
		var ratio: float = rows.varied.points / maxf(best_single, 1.0)
		print("real %-10s varied / best single button = %.2f" % [weapon, ratio])
		if weapon != &"bow":
			_check(ratio >= MELEE_VARIED_RATIO, "%s: varied play is at least %.1fx the best single button (%.2f)" % [weapon, MELEE_VARIED_RATIO, ratio])
			_check(rows.light.peak_index >= 2, "%s: a light chain is still rewarded with rank B (%s)" % [weapon, rows.light.peak])
	IsolatedUserConfig.end()
	_finish("STYLE_FARMING")


## One event every `period` ticks for `ticks`; the events cycle. Targets change every `target_every` events.
func _stream(events: Array, period: int, ticks: int, target_every: int = 0) -> Dictionary:
	var meter := StyleMeter.new()
	var peak := 0
	var first_top := -1
	var count := 0
	for tick in ticks:
		meter.advance(1)
		if tick % period == 0:
			var spec: Array = events[count % events.size()]
			var target := StringName("t%d" % (count / target_every)) if target_every > 0 else &"same"
			meter.record(spec[0], spec[1], target)
			count += 1
		peak = maxi(peak, meter.rank_index)
		if first_top < 0 and meter.rank_index == SS:
			first_top = tick
	return {"points": meter.points, "peak": meter.config.rank_names[peak], "peak_index": peak,
		"first_top": first_top / 60.0 if first_top >= 0 else -1.0}


func _scripted() -> void:
	var one: Array = [[&"hit", &"light_opener"]]
	var varied: Array = [[&"hit", &"light_opener"], [&"hit", &"light_follow"], [&"hit", &"heavy_neutral"],
		[&"dodge", &""], [&"hit", &"launcher"], [&"hit", &"air_light_1"], [&"hit", &"slam"], [&"kill", &"slam"]]
	var cases := {
		"one move, one target": _stream(one, 30, MINUTES * 3),
		"one move, new target each 4": _stream(one, 30, MINUTES * 3, 4),
		"varied": _stream(varied, 30, MINUTES * 3, 8),
		"wait: Perfect Guard each 3 s": _stream([[&"perfect_guard", &""]], 180, MINUTES * 3, 1),
		"wait: True Issen each 5 s": _stream([[&"issen_true", &""]], 300, MINUTES * 3, 1),
		"wait: Issen + kill each 5 s": _stream([[&"issen_true", &""], [&"kill", &"issen_true"]], 150, MINUTES * 3, 1),
	}
	for name: String in cases:
		var row: Dictionary = cases[name]
		print("stream %-30s end %6.0f pts, peak %-2s, first SS at %s" % [name, row.points, row.peak,
			"never" if row.first_top < 0.0 else "%.0f s" % row.first_top])
	var best: Dictionary = cases["varied"]
	_check(best.peak_index == SS and best.first_top > 0.0 and best.first_top <= 37.0, "varied play reaches SS as fast as before (36 s)")
	for name: String in cases:
		if name == "varied":
			continue
		_check(cases[name].points < best.points, "%s ends below varied play" % name)
	_check(cases["one move, one target"].peak_index < SS, "3 min of one move on one target never reaches SS")
	for name: String in cases:
		if name.begins_with("wait:"):
			_check(cases[name].peak_index <= 2, "%s: waiting never passes rank B (%s)" % [name, cases[name].peak])
	# Sixty seconds, about one wave: the grind must not have topped out.
	_check(_stream(one, 8, MINUTES, 4).peak_index < SS, "the fastest one-move grind does not reach SS within a minute")
	_loops()
	# Stopping: the rank is not held.
	var meter := StyleMeter.new()
	for i in 200:
		meter.advance(10)
		meter.record(&"hit", StringName("m%d" % (i % 5)), StringName("t%d" % i))
	var top := meter.rank_index
	meter.advance(MINUTES)
	_check(top == SS and meter.rank_index == 0, "SS is gone after a minute of doing nothing (%.0f pts)" % meter.points)


## Twenty minutes of one move or one repeated chain, a new target every few hits: never S, and still worth something.
func _loops() -> void:
	var grinds := {
		"one move": [&"a"],
		"one move, a dodge each 5": [&"a", &"a", &"a", &"a", &""],
		"2-move chain": [&"a", &"b"],
		"3-move chain": [&"a", &"b", &"c"],
		"4-move chain": [&"a", &"b", &"c", &"d"],
		"4-move chain, stutters": [&"a", &"b", &"b", &"c", &"d", &"a", &"b", &"c", &"c", &"d"],
	}
	for name: String in grinds:
		var events: Array = []
		for move: StringName in grinds[name]:
			events.append([&"dodge", &""] if move == &"" else [&"hit", move])
		for period: int in [8, 30]:
			var row := _stream(events, period, MINUTES * 20, 4)
			print("stream %-26s every %2d ticks, 20 min: end %4.0f pts, peak %s" % [name, period, row.points, row.peak])
			_check(row.peak_index < S, "%s every %d ticks never reaches S (%s)" % [name, period, row.peak])
			if period == 8:
				_check(row.peak_index >= 2, "%s every %d ticks still earns rank B (%s)" % [name, period, row.peak])

	# An earned top rank is lost by grinding, even on fresh targets, and the banking meter agrees.
	var base := StyleConfig.new()
	base.decay_grace_ticks += 1
	var meter := StyleMeter.new(StyleConfig.new(), base)
	for i in 200:
		meter.advance(10)
		meter.record(&"hit", StringName("m%d" % (i % 7)), StringName("t%d" % i))
	_check(meter.rank_index == SS, "seven moves in turn hold SS")
	var held := 0
	for i in 600:
		for t in 8:
			meter.advance(1)
		meter.record(&"hit", &"m0", StringName("g%d" % i))
		if i >= 75 and meter.rank_index >= S:
			held += 1
	_check(held == 0, "ten seconds of one move lose S and it does not come back (%.0f pts)" % meter.points)
	var banked := StyleMeter.new(StyleConfig.new(), base)
	for i in 600:
		banked.advance(8)
		banked.record(&"hit", &"m0", StringName("t%d" % i))
	_check(base.rank_names.find(banked.banking_rank("D")) == base.loop_rank_cap, "the banking meter caps the same grind (%s)" % banked.banking_rank("D"))

	# The chain memory goes with reset() and with decay to the lowest rank.
	for how: String in ["reset", "decay"]:
		var again := StyleMeter.new()
		for i in 20:
			again.record(&"hit", &"a", &"x")
			again.advance(10)
		_check(float(again.breakdown()[-1]["loop"]) == again.config.loop_gain_scale, "one move is scaled as a loop")
		if how == "reset":
			again.reset()
		else:
			again.advance(MINUTES)
		_check(float(again.record(&"hit", &"a", &"y")["loop"]) == 1.0, "%s clears the chain memory" % how)


func _drive(pattern: String, tick: int) -> void:
	match pattern:
		"light":
			if tick % 8 == 0:
				_tap(KEY_J)
		"heavy":
			if tick % 8 == 0:
				_tap(KEY_K)
		_:
			var phase := tick % 240
			if phase < 60:
				if phase % 10 == 0:
					_tap(KEY_J)
			elif phase < 110:
				if phase % 10 == 0:
					_tap(KEY_K)
			elif phase == 130:
				_tap(KEY_O)
			elif phase == 133:
				_tap(KEY_SPACE)
			elif phase == 160 or phase == 172:
				_tap(KEY_J)
			elif phase == 186:
				_tap(KEY_I)


func _play(weapon: StringName, pattern: String) -> Dictionary:
	await _open_arena(weapon, 16904)
	var style: StyleMeter = _arena.get("style_meter")
	var row := {"points": 0.0, "peak": "D", "peak_index": 0, "kills": 0, "hits": 0}
	var grunt: Node3D = null
	for tick in REAL_TICKS:
		if grunt == null or not is_instance_valid(grunt) or grunt.is_dead() or not (_arena.get("grunts") as Array).has(grunt):
			_place_player(Vector3.ZERO)
			grunt = _arena.call("spawn_enemy", &"grunt", Vector3(0.0, 0.0, -1.3))
			grunt.set("practice_dummy", true)
		elif _player.action_runner.current_action == null and _player.motor.is_on_floor():
			var off := _offset(grunt)
			if off.length() > 2.0:
				var at: Vector3 = grunt.global_position - off.normalized() * 1.3
				_place_player(Vector3(clampf(at.x, -9.0, 9.0), 0.0, clampf(at.z, -9.0, 9.0)), off.normalized())
		_drive(pattern, tick)
		var seen := style.breakdown()
		var last_tick: int = seen.back().tick if not seen.is_empty() else -1
		await physics_frame
		row.hits += style.breakdown().filter(func(e: Dictionary) -> bool: return e.event == &"hit" and int(e.tick) >= last_tick and int(e.tick) == style.tick).size()
		style.advance(1)  # the arena's own tick is off in this harness
		if style.rank_index > row.peak_index:
			row.peak_index = style.rank_index
			row.peak = style.rank_name()
	row.points = style.points
	row.kills = int(_arena.get("kills"))
	
	await _close_arena()
	return row
