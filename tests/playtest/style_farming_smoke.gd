extends "res://tests/playtest/support/issen_arena_harness.gd"

## P6-F02 mandatory proof: can repeating one safe thing reach or hold a high rank? Two halves: scripted event
## streams on the StyleMeter (exact, long), and the real player mashing real grunts. The ordering against varied
## play is asserted; how long the grind takes to the top rank is printed for the owner, because no document
## sets that number.

const MINUTES := 60 * 60
const REAL_TICKS := 60 * 20
const WEAPONS: Array[StringName] = [&"katana", &"gauntlets", &"bow"]
const SS := 5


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
		print("real %-10s varied / best single button = %.2f" % [weapon, rows.varied.points / maxf(best_single, 1.0)])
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
	_check(best.peak_index == SS and best.first_top > 0.0, "varied play reaches SS")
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
	var long_grind := _stream(one, 8, MINUTES * 20, 4)
	print("stream one move every 8 ticks, new target each 4, 20 min: peak %s, first SS at %s" % [long_grind.peak,
		"never" if long_grind.first_top < 0.0 else "%.0f s" % long_grind.first_top])
	# Stopping: the rank is not held.
	var meter := StyleMeter.new()
	for i in 200:
		meter.advance(10)
		meter.record(&"hit", StringName("m%d" % (i % 5)), StringName("t%d" % i))
	var top := meter.rank_index
	meter.advance(MINUTES)
	_check(top == SS and meter.rank_index == 0, "SS is gone after a minute of doing nothing (%.0f pts)" % meter.points)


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
