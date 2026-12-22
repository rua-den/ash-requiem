extends SceneTree

# Souls and manual absorption (P5-F06): pure rules (global pull, flight time, credit on arrival) plus the director glue with a fake player.
#   godot --headless --path . --script res://tests/playtest/souls_smoke.gd

const INPUT_SCRIPT := preload("res://game/player/player_input.gd")
const GRUNT := preload("res://game/enemy/grunt.tscn")

class FakePlayer extends Node3D:
	signal damaged(result: Dictionary)
	var motor := Node3D.new()
	var collector: Node
	var health := 50.0
	var max_health := 100.0
	var absorbing := false
	var dead := false
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func is_dead() -> bool:
		return dead
	func get_state_label() -> String:
		return "idle"

var _fail := 0

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _initialize() -> void:
	call_deferred("_run")

func _tuning() -> AshSoulTuning:
	return load("res://game/souls/soul_tuning.tres") as AshSoulTuning

## Collects every non-empty event/arrival over `ticks` ticks from `from_tick`.
func _run_rules(r: AshSoulRules, from_tick: int, ticks: int, pos: Vector3, first_press := true) -> Array:
	var events: Array = []
	for i in ticks:
		var res := r.step(from_tick + i, pos, first_press and i == 0, true, true)
		if res["event"] != "none" or int(res["souls"]) > 0:
			res["tick"] = from_tick + i
			events.append(res)
	return events

func _scenario() -> Array:
	var r := AshSoulRules.new(_tuning())
	r.spawn(Vector3(1, 0, 0), 1, 0)
	r.spawn(Vector3(25, 0, 0), 3, 0)
	var log: Array = []
	for e in _run_rules(r, 1, 400, Vector3.ZERO):
		log.append("%d:%s:%d:%.1f" % [e["tick"], e["event"], e["souls"], e["heal"]])
	log.append(r.souls.size())
	return log

## Two presses can be active at once: the wind-up ends before far souls arrive.
func _check_overlapping_pulls() -> void:
	var tuning := AshSoulTuning.new()
	tuning.absorb_startup_ticks = 1
	tuning.min_flight_ticks = 1
	tuning.soul_flight_speed = 60.0 # one metre per tick
	var r := AshSoulRules.new(tuning)
	var first_near := r.spawn(Vector3.RIGHT, tuning.elite_value, 0)
	var first_far := r.spawn(5.0 * Vector3.RIGHT, tuning.grunt_value, 0)
	r.step(0, Vector3.ZERO, true, false, true)
	r.step(1, Vector3.ZERO, false, false, true)
	var result := r.step(2, Vector3.ZERO, false, false, true)
	_check(result.ids == [first_near] and is_equal_approx(result.heal, tuning.max_heal_per_absorb), "first near soul spends that pull's whole heal budget")
	var second_near := r.spawn(Vector3.RIGHT, tuning.grunt_value, 3)
	var second_far := r.spawn(5.0 * Vector3.RIGHT, tuning.elite_value, 3)
	r.step(3, Vector3.ZERO, true, false, true)
	r.step(4, Vector3.ZERO, false, false, true)
	result = r.step(5, Vector3.ZERO, false, false, true)
	var grunt_heal := float(tuning.grunt_value) * tuning.heal_per_value
	_check(result.ids == [second_near] and is_equal_approx(result.heal, grunt_heal), "new press heals independently while an old soul is still flying")
	result = r.step(6, Vector3.ZERO, false, false, true)
	_check(result.ids == [first_far] and is_zero_approx(result.heal), "old capped soul cannot spend the new pull's budget")
	result = r.step(9, Vector3.ZERO, false, false, true)
	_check(result.ids == [second_far] and is_equal_approx(result.heal, tuning.max_heal_per_absorb - grunt_heal), "second pull retains its own remaining budget")

	# Both elites reach the player on tick 9, one from each uncapped press.
	r.reset()
	var a := r.spawn(8.0 * Vector3.RIGHT, tuning.elite_value, 0)
	r.step(0, Vector3.ZERO, true, false, true)
	r.step(1, Vector3.ZERO, false, false, true)
	var b := r.spawn(5.0 * Vector3.RIGHT, tuning.elite_value, 3)
	r.step(3, Vector3.ZERO, true, false, true)
	r.step(4, Vector3.ZERO, false, false, true)
	result = r.step(9, Vector3.ZERO, false, false, true)
	_check(result.ids == [a, b] and is_equal_approx(result.heal, 2.0 * tuning.max_heal_per_absorb) and r.souls.is_empty(), "same-tick arrivals from two presses each receive their own cap")

func _run() -> void:
	SkillSandbox.use_requested_profile()
	var tu := _tuning()
	_check(tu != null and tu.absorb_startup_ticks > 0 and tu.soul_flight_speed > 0.0, "tuning resource loads")

	# --- spawn and expiry
	var r := AshSoulRules.new(tu)
	r.spawn(Vector3(2, 0, 2), 1, 10)
	r.step(10 + tu.lifetime_ticks - 1, Vector3(50, 0, 50), false, false, true)
	_check(r.souls.size() == 1, "soul alive before timeout")
	r.step(10 + tu.lifetime_ticks, Vector3(50, 0, 50), false, false, true)
	_check(r.souls.is_empty(), "soul expires at timeout")
	for i in tu.max_live_souls + 5:
		r.spawn(Vector3.ZERO, 1, 0)
	_check(r.souls.size() == tu.max_live_souls, "live souls capped")

	# --- no passive vacuum
	r = AshSoulRules.new(tu)
	r.spawn(Vector3(0.5, 0, 0), 1, 0)
	var ev := _run_rules(r, 1, 120, Vector3.ZERO, false)
	_check(ev.is_empty() and r.souls.size() == 1 and not r.absorbing, "no absorb without a press (no vacuum)")

	# --- far away: pulls everything, no range limit
	r = AshSoulRules.new(tu)
	var near_id := r.spawn(Vector3(2, 0, 0), 1, 0)
	var far_id := r.spawn(Vector3(40, 0, 0), 1, 0)
	var mid_id := r.spawn(Vector3(0, 0, -15), 1, 0)
	var res := r.step(1, Vector3.ZERO, true, true, true)
	_check(res["event"] == "started" and r.absorbing, "absorb starts with souls far away")
	_check(int(res["souls"]) == 0, "nothing credited on press")
	ev = _run_rules(r, 2, 400, Vector3.ZERO, false)
	var arrivals := {}
	var launched := -1
	for e in ev:
		if e["event"] == "launched":
			launched = int(e["tick"])
		for id in e["ids"]:
			arrivals[int(id)] = int(e["tick"])
	_check(launched == 1 + tu.absorb_startup_ticks, "launch after the short start-up (tick %d)" % launched)
	_check(arrivals.size() == 3 and r.souls.is_empty(), "all three souls pulled from anywhere")
	_check(arrivals[near_id] < arrivals[mid_id] and arrivals[mid_id] < arrivals[far_id], "farther souls arrive later (%d < %d < %d)" % [arrivals[near_id], arrivals[mid_id], arrivals[far_id]])
	var expect_far := launched + ceili(40.0 / tu.soul_flight_speed * 60.0)
	_check(arrivals[far_id] == expect_far, "arrival tick follows distance / speed (%d == %d)" % [arrivals[far_id], expect_far])
	_check(not r.absorbing, "rooting ends at launch, not at arrival")

	# --- credit only on arrival, each soul separately
	r = AshSoulRules.new(tu)
	r.spawn(Vector3(2, 0, 0), 1, 0)
	r.spawn(Vector3(30, 0, 0), 1, 0)
	var credited := 0.0
	var first_arrival := -1
	var last_arrival := -1
	for i in 400:
		var step_res := r.step(1 + i, Vector3.ZERO, i == 0, true, true)
		if int(step_res["souls"]) > 0:
			credited += float(step_res["heal"])
			if first_arrival < 0:
				first_arrival = 1 + i
			last_arrival = 1 + i
	_check(first_arrival > launched - 1 + tu.min_flight_ticks - 1 and last_arrival > first_arrival, "credited in separate arrivals (%d then %d)" % [first_arrival, last_arrival])
	_check(is_equal_approx(credited, tu.heal_per_value * 2.0), "heal credited for both souls")

	# --- hit during start-up cancels, souls stay put
	r = AshSoulRules.new(tu)
	r.spawn(Vector3(30, 0, 0), 1, 0)
	r.step(1, Vector3.ZERO, true, true, true)
	r.step(5, Vector3.ZERO, false, true, true)
	_check(r.interrupt() and not r.absorbing, "hit interrupts the start-up")
	ev = _run_rules(r, 6, 100, Vector3.ZERO, false)
	_check(ev.is_empty() and r.souls.size() == 1 and int(r.souls[0]["arrive_tick"]) < 0, "cancelled absorb credits nothing, soul stays")
	res = r.step(110, Vector3.ZERO, true, true, true)
	_check(res["event"] == "started" and r.absorb_progress(110) == 0.0, "restart begins from zero progress")

	# --- a hit after launch does not cancel the flight
	r = AshSoulRules.new(tu)
	r.spawn(Vector3(10, 0, 0), 1, 0)
	r.step(1, Vector3.ZERO, true, true, true)
	_run_rules(r, 2, tu.absorb_startup_ticks, Vector3.ZERO, false)
	_check(not r.interrupt() and int(r.souls[0]["arrive_tick"]) >= 0, "flight cannot be interrupted")
	ev = _run_rules(r, 2 + tu.absorb_startup_ticks, 200, Vector3.ZERO, false)
	_check(r.souls.is_empty(), "in-flight soul still arrives after a hit")

	# --- heal cap with many souls
	r = AshSoulRules.new(tu)
	for i in 8:
		r.spawn(Vector3(3 + i, 0, 0), 3, 0)
	var total := 0.0
	var pulled := 0
	for i in 400:
		var sr := r.step(1 + i, Vector3.ZERO, i == 0, true, true)
		total += float(sr["heal"])
		pulled += int(sr["souls"])
	_check(pulled == 8, "all 8 souls pulled (no per-absorb soul cap)")
	_check(is_equal_approx(total, tu.max_heal_per_absorb), "heal capped at max_heal_per_absorb (%.1f)" % total)

	_check_overlapping_pulls()

	# --- live-soul cap never drops a soul in flight
	r = AshSoulRules.new(tu)
	for i in tu.max_live_souls:
		r.spawn(Vector3(30 + i, 0, 0), 1, 0)
	var arrived := 0
	var spawned_mid := false
	for i in 400:
		var cr := r.step(1 + i, Vector3.ZERO, i == 0, true, true)
		arrived += int(cr["souls"])
		if not spawned_mid and not r.absorbing and i > 0:
			r.spawn(Vector3(2, 0, 0), 1, 1 + i)
			spawned_mid = true
		if arrived >= tu.max_live_souls:
			break
	_check(spawned_mid and arrived == tu.max_live_souls, "cap keeps in-flight souls (%d arrived)" % arrived)
	_check(r.souls.size() == 1 and int(r.souls[0]["arrive_tick"]) < 0, "new soul stays grounded beside the pull")

	# --- no absorb while the player cannot act
	r = AshSoulRules.new(tu)
	r.spawn(Vector3.ZERO, 1, 0)
	res = r.step(1, Vector3.ZERO, true, true, false)
	_check(res["event"] == "none" and not r.absorbing, "cannot start absorb while dead or busy")
	r.step(2, Vector3.ZERO, true, true, true)
	res = r.step(3, Vector3.ZERO, false, true, false)
	_check(res["event"] == "lost" and not r.absorbing, "start-up lost when the player stops being able to act")

	# --- deterministic replay
	_check(_scenario() == _scenario(), "identical inputs replay identically")

	# --- director glue with a fake player
	var root3 := Node3D.new()
	root.add_child(root3)
	var p := FakePlayer.new()
	p.collector = INPUT_SCRIPT.new()
	p.collector.auto_advance = false
	p.add_child(p.collector)
	root3.add_child(p)
	var d := AshSoulDirector.new()
	root3.add_child(d)
	d.bind_player(p)
	var g: AshGrunt = GRUNT.instantiate()
	root3.add_child(g)
	g.global_position = Vector3(30.0, 0, 0)
	d.on_enemy_died(g)
	g.global_position = Vector3(6.0, 0, 0)
	d.on_enemy_died(g)
	_check(d.rules.souls.size() == 2 and d.get_child_count() == 2, "enemy deaths leave soul pickups")
	_check(d.rules.souls[0]["value"] == tu.grunt_value, "grunt soul value")
	await physics_frame
	await physics_frame
	_check(p.health == 50.0 and d.rules.souls.size() == 2, "soul is not auto-collected")
	var press := InputEventKey.new()
	press.physical_keycode = KEY_C
	press.pressed = true
	p.collector.accept_input_event(press)
	for i in 5:
		p.collector.advance_collector_ticks()
		await physics_frame
	_check(p.absorbing, "player rooted during the start-up")
	p.damaged.emit({"outcome": "hit"})
	_check(not p.absorbing and d.rules.souls.size() == 2 and p.health == 50.0, "hit cancels the absorb, souls drop back, no reward")
	var rel := InputEventKey.new()
	rel.physical_keycode = KEY_C
	rel.pressed = false
	p.collector.accept_input_event(rel)
	p.collector.accept_input_event(press)
	var rooted_after_startup := false
	var heal_seen: Array[float] = []
	d.absorbed.connect(func(_n: int, h: float) -> void: heal_seen.append(p.health))
	for i in 220:
		p.collector.advance_collector_ticks()
		await physics_frame
		if i == tu.absorb_startup_ticks + 6:
			rooted_after_startup = p.absorbing
			_check(p.health == 50.0, "no heal before any soul arrives")
	_check(not rooted_after_startup, "player free again after the start-up, during flight")
	_check(d.rules.souls.is_empty() and p.health > 50.0 and p.health <= 50.0 + tu.max_heal_per_absorb, "souls arrived and healed a bounded amount (hp %.1f)" % p.health)
	_check(heal_seen.size() == 2 and heal_seen[0] < heal_seen[1], "two separate credits, near soul first")
	await physics_frame
	_check(d.get_child_count() == 0, "pickup nodes cleaned up")
	p.dead = true
	d.on_enemy_died(g)
	p.collector.accept_input_event(rel)
	p.collector.accept_input_event(press)
	for i in 10:
		p.collector.advance_collector_ticks()
		await physics_frame
	_check(not p.absorbing, "no absorb while the player is dead")

	print("SMOKE_RESULT fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)
