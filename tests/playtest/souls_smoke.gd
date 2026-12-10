extends SceneTree

# Souls and manual absorption (P5-F06): pure rules plus the director glue with a fake player.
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

## Runs the rules for `ticks` ticks from `from_tick`, returning the events seen.
func _run_rules(r: AshSoulRules, from_tick: int, ticks: int, pos: Vector3, held: bool, first_press := true) -> Array:
	var events: Array = []
	for i in ticks:
		var res := r.step(from_tick + i, pos, first_press and i == 0, held, true)
		if res["event"] != "none":
			events.append(res)
	return events

func _scenario() -> Array:
	var r := AshSoulRules.new(_tuning())
	var log: Array = []
	r.spawn(Vector3(1, 0, 0), 1, 0)
	r.spawn(Vector3(5, 0, 0), 3, 0)
	var t := _tuning().absorb_commit_ticks
	for e in _run_rules(r, 1, t + 2, Vector3.ZERO, true):
		log.append("%s:%d:%.1f" % [e["event"], e["souls"], e["heal"]])
	log.append(r.souls.size())
	return log

func _run() -> void:
	var tu := _tuning()
	_check(tu != null and tu.absorb_commit_ticks > 0, "tuning resource loads")

	# --- spawn and expiry
	var r := AshSoulRules.new(tu)
	r.spawn(Vector3(2, 0, 2), 1, 10)
	_check(r.souls.size() == 1, "spawn creates a soul")
	r.step(10 + tu.lifetime_ticks - 1, Vector3(50, 0, 50), false, false, true)
	_check(r.souls.size() == 1, "soul alive before timeout")
	r.step(10 + tu.lifetime_ticks, Vector3(50, 0, 50), false, false, true)
	_check(r.souls.is_empty(), "soul expires at timeout")
	for i in tu.max_live_souls + 5:
		r.spawn(Vector3.ZERO, 1, 0)
	_check(r.souls.size() == tu.max_live_souls, "live souls capped")

	# --- no passive vacuum: standing on a soul without pressing does nothing
	r = AshSoulRules.new(tu)
	r.spawn(Vector3(0.5, 0, 0), 1, 0)
	var ev := _run_rules(r, 1, 120, Vector3.ZERO, true, false)
	_check(ev.is_empty() and r.souls.size() == 1 and not r.absorbing, "no absorb without a press (no vacuum)")

	# --- out of range
	r = AshSoulRules.new(tu)
	r.spawn(Vector3(tu.absorb_range + 0.5, 0, 0), 1, 0)
	ev = _run_rules(r, 1, 120, Vector3.ZERO, true)
	_check(ev.is_empty() and r.souls.size() == 1, "out-of-range soul is not absorbed")

	# --- in range: commit time then reward
	r = AshSoulRules.new(tu)
	r.spawn(Vector3(1.0, 0, 0), 1, 0)
	ev = _run_rules(r, 1, tu.absorb_commit_ticks - 1, Vector3.ZERO, true)
	_check(ev.size() == 1 and ev[0]["event"] == "started" and r.absorbing, "absorb starts and is committed, not instant")
	ev = _run_rules(r, tu.absorb_commit_ticks, 3, Vector3.ZERO, true, false)
	_check(ev.size() == 1 and ev[0]["event"] == "completed" and r.souls.is_empty(), "absorb completes after the commit time")
	_check(is_equal_approx(float(ev[0]["heal"]), tu.heal_per_value), "reward matches soul value")

	# --- release cancels, soul stays
	r = AshSoulRules.new(tu)
	r.spawn(Vector3(1.0, 0, 0), 1, 0)
	_run_rules(r, 1, 5, Vector3.ZERO, true)
	var res := r.step(6, Vector3.ZERO, false, false, true)
	_check(res["event"] == "released" and r.souls.size() == 1 and not r.absorbing, "release cancels and keeps the soul")

	# --- interruption by hit loses progress
	r = AshSoulRules.new(tu)
	r.spawn(Vector3(1.0, 0, 0), 1, 0)
	_run_rules(r, 1, 20, Vector3.ZERO, true)
	_check(r.interrupt() and not r.absorbing, "hit interrupts absorb")
	ev = _run_rules(r, 21, 5, Vector3.ZERO, true, false)
	_check(ev.is_empty() and r.souls.size() == 1, "interrupted absorb keeps the soul but loses progress")
	res = r.step(30, Vector3.ZERO, true, true, true)
	_check(res["event"] == "started" and r.absorb_progress(30) == 0.0, "restart begins from zero progress")

	# --- reward bounded
	r = AshSoulRules.new(tu)
	for i in 8:
		r.spawn(Vector3(0.2 * i, 0, 0), 3, 0)
	ev = _run_rules(r, 1, tu.absorb_commit_ticks + 2, Vector3.ZERO, true)
	var done: Dictionary = ev[ev.size() - 1]
	_check(done["event"] == "completed" and int(done["souls"]) <= tu.max_souls_per_absorb, "souls per absorb capped (%d)" % int(done["souls"]))
	_check(float(done["heal"]) <= tu.max_heal_per_absorb and float(done["heal"]) > 0.0, "heal bounded (%.1f)" % float(done["heal"]))
	_check(r.souls.size() == 8 - int(done["souls"]), "remaining souls untouched")

	# --- no absorb while the player cannot act (dead)
	r = AshSoulRules.new(tu)
	r.spawn(Vector3(1.0, 0, 0), 1, 0)
	res = r.step(1, Vector3.ZERO, true, true, false)
	_check(res["event"] == "none" and not r.absorbing, "cannot start absorb while dead or busy")
	r.step(2, Vector3.ZERO, true, true, true)
	res = r.step(3, Vector3.ZERO, false, true, false)
	_check(res["event"] == "lost" and not r.absorbing, "absorb lost when the player stops being able to act")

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
	g.global_position = Vector3(1.0, 0, 0)
	d.on_enemy_died(g)
	_check(d.rules.souls.size() == 1 and d.get_child_count() == 1, "enemy death leaves a soul pickup")
	_check(d.rules.souls[0]["value"] == tu.grunt_value, "grunt soul value")
	await physics_frame
	await physics_frame
	_check(p.health == 50.0 and d.rules.souls.size() == 1, "soul is not auto-collected next to the player")
	var press := InputEventKey.new()
	press.physical_keycode = KEY_C
	press.pressed = true
	p.collector.accept_input_event(press)
	for i in 5:
		p.collector.advance_collector_ticks()
		await physics_frame
	_check(p.absorbing, "player rooted while absorbing")
	p.damaged.emit({"outcome": "hit"})
	_check(not p.absorbing and d.rules.souls.size() == 1 and p.health == 50.0, "hit interrupts absorb, no reward")
	var rel := InputEventKey.new()
	rel.physical_keycode = KEY_C
	rel.pressed = false
	p.collector.accept_input_event(rel)
	p.collector.accept_input_event(press)
	for i in tu.absorb_commit_ticks + 6:
		p.collector.advance_collector_ticks()
		await physics_frame
	_check(d.rules.souls.is_empty() and p.health > 50.0 and p.health <= 50.0 + tu.max_heal_per_absorb, "completed absorb heals a bounded amount (hp %.1f)" % p.health)
	_check(not p.absorbing, "player released after absorb")
	await physics_frame
	_check(d.get_child_count() == 0, "pickup node cleaned up")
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
