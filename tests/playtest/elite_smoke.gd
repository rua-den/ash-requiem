extends SceneTree

const ELITE := preload("res://game/enemy/elite.tscn")

class FakePlayer extends Node3D:
	var calls: Array = []
	var result := "hit"
	var dead := false
	var motor := Node3D.new()
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func receive_enemy_attack(payload: Dictionary) -> String:
		calls.append(payload)
		return result
	func is_dead() -> bool:
		return dead

var _fail := 0

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _step(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	call_deferred("_run")

func _fresh(pos: Vector3, with_director := true, no_target := false) -> Dictionary:
	var r := Node3D.new()
	root.add_child(r)
	var pl := FakePlayer.new()
	r.add_child(pl)
	var dir: AshGruntDirector = null
	if with_director:
		dir = AshGruntDirector.new()
		r.add_child(dir)
	var e: AshElite = ELITE.instantiate()
	r.add_child(e)
	e.global_position = pos
	e.setup(null if no_target else pl, dir, 100, 20.0)
	return {"root": r, "player": pl, "dir": dir, "elite": e, "rec": e.get_node("HitReceiver")}

func _hit(f: Dictionary, style: String, dmg := 5.0) -> void:
	f.rec.apply_damage({"damage": dmg, "style_event": style})
	await _step(2)

func _wait_label(e: AshElite, label: String, frames: int) -> bool:
	for i in frames:
		await _step(1)
		if e.get_state_label() == label:
			return true
		if e.is_dead():
			return false
	return false

func _run() -> void:
	# --- stats / posture
	var f := _fresh(Vector3(0, 0, 12), false, true)
	var e: AshElite = f.elite
	_check(is_equal_approx(f.rec.max_health, 300.0) and is_equal_approx(f.rec.health, 300.0), "elite HP 300")
	_check(e.get_node_or_null("Body") != null and e.get_node_or_null("Telegraph") != null and e.get_node_or_null("PostureBar") != null, "Body/Telegraph/PostureBar nodes")
	await _hit(f, "light_1")
	_check(is_equal_approx(e.posture, 8.0), "light hit posture +8 (%.1f)" % e.posture)
	await _hit(f, "light_3_finish")
	_check(is_equal_approx(e.posture, 20.0), "finish +12 (%.1f)" % e.posture)
	await _hit(f, "heavy_1")
	_check(is_equal_approx(e.posture, 40.0), "heavy +20 (%.1f)" % e.posture)
	await _hit(f, "dash_attack")
	_check(is_equal_approx(e.posture, 55.0), "dash +15 (%.1f)" % e.posture)
	_check(e.get_state_label() == "approach", "normal hits do not stagger (%s)" % e.get_state_label())
	var before := e.posture
	await _step(150) # 2.5s: 2s delay then ~0.5s decay
	_check(e.posture < before - 3.0 and e.posture > 0.0, "posture decays after 2s idle (%.1f -> %.1f)" % [before, e.posture])
	e.posture = 0.0
	f.root.queue_free()

	# --- break, 2x damage, execution
	f = _fresh(Vector3(0, 0, 12), false, true)
	e = f.elite
	var hp0: float = f.rec.health
	var r1: Dictionary = e.receive_issen("deflect", {"damage": 30.0, "posture": 50.0})
	await _step(2)
	var r2: Dictionary = e.receive_issen("deflect", {"damage": 30.0, "posture": 50.0})
	await _step(2)
	_check(not bool(r1.posture_broken) and bool(r2.posture_broken) and e.get_state_label() == "broken", "deflect issen 50 + 50 -> break (%s)" % e.get_state_label())
	_check(is_equal_approx(f.rec.health, hp0 - 60.0), "issen damage applied once each (%.0f)" % f.rec.health)
	var hp1: float = f.rec.health
	await _hit(f, "light_1", 10.0)
	_check(is_equal_approx(f.rec.health, hp1 - 20.0), "2x damage while broken (%.0f)" % (hp1 - f.rec.health))
	_check(e.get_state_label() == "broken" and is_equal_approx(e.posture, 100.0), "still broken, posture held")
	var hp2: float = f.rec.health
	var ex: Dictionary = e.receive_issen("true", {"damage": 5.0, "posture": 40.0})
	await _step(2)
	_check(bool(ex.execution) and is_equal_approx(hp2 - f.rec.health, 150.0), "issen on broken = execution 150 (%.0f)" % (hp2 - f.rec.health))
	_check(is_equal_approx(e.posture, 0.0) and e.get_state_label() != "broken", "posture reset after execution (%s)" % e.get_state_label())
	f.root.queue_free()

	# break timing 2.5s
	f = _fresh(Vector3(0, 0, 12), false, true)
	e = f.elite
	e.add_posture(100.0)
	await _step(2)
	_check(e.get_state_label() == "broken", "add_posture 100 breaks")
	await _step(120)
	_check(e.get_state_label() == "broken", "still broken at 2.0s")
	await _step(45)
	_check(e.get_state_label() != "broken" and is_equal_approx(e.posture, 0.0), "break ends ~2.5s, posture 0 (%s)" % e.get_state_label())
	f.root.queue_free()

	# --- attacks: combo / sweep via close range; stub grunt director absent
	f = _fresh(Vector3(0, 0, 2.0), false)
	e = f.elite
	var pl: FakePlayer = f.player
	var tele: Array = []
	e.attack_telegraphed.connect(func(_g, w): tele.append(w))
	var saw_sweep_threat := false
	var sweep_cue := false
	var combo_frames: Array = []
	for i in 900:
		await _step(1)
		var t: Dictionary = e.get_threat()
		if e.get_state_label() == "sweep" and bool(t.threatening):
			saw_sweep_threat = bool(t.unblockable)
			if bool(t.in_cue):
				sweep_cue = true
		if pl.calls.size() >= 6 and saw_sweep_threat:
			break
	var sweep_calls := pl.calls.filter(func(c): return bool(c.unblockable))
	var combo_calls := pl.calls.filter(func(c): return not bool(c.unblockable))
	_check(saw_sweep_threat and sweep_cue, "sweep get_threat unblockable + in_cue observed")
	_check(sweep_calls.size() >= 1 and float(sweep_calls[0].damage) == 35.0, "sweep attack dict unblockable=true dmg 35 (%d)" % sweep_calls.size())
	_check(combo_calls.size() >= 3 and float(combo_calls[0].damage) == 18.0 and not bool(combo_calls[0].unblockable), "combo hits dmg 18, blockable (%d)" % combo_calls.size())
	_check(tele.has(0.8) and tele.has(1.1) and tele.has(0.35), "telegraph windups 0.8 / 0.35 / 1.1 (%s)" % str(tele.slice(0, 6)))
	f.root.queue_free()

	# --- lunge from distance
	f = _fresh(Vector3(0, 0, 5.5), false)
	e = f.elite
	pl = f.player
	var start := e.global_position.distance_to(pl.motor.global_position)
	var lunged := await _wait_label(e, "lunge", 200)
	var moved_max := 0.0
	for i in 120:
		await _step(1)
		moved_max = maxf(moved_max, start - e.global_position.distance_to(pl.motor.global_position))
		if pl.calls.size() > 0:
			break
	_check(lunged, "lunge state entered at >5m")
	_check(pl.calls.size() >= 1 and float(pl.calls[0].damage) == 22.0, "lunge hits for 22 (%d calls)" % pl.calls.size())
	f.root.queue_free()

	# --- perfect guard adds posture (not stagger)
	f = _fresh(Vector3(0, 0, 2.0), false)
	e = f.elite
	pl = f.player
	pl.result = "perfect_guard"
	for i in 300:
		await _step(1)
		if pl.calls.size() >= 1:
			break
	await _step(1)
	_check(pl.calls.size() >= 1 and e.posture >= 24.0, "perfect guard on attack: posture +25 (%.1f)" % e.posture)
	f.root.queue_free()

	# --- death
	f = _fresh(Vector3(0, 0, 12), false, true)
	e = f.elite
	var died := []
	e.died.connect(func(x): died.append(x))
	e.add_posture(100.0)
	await _step(2)
	f.rec.apply_damage({"damage": 100.0, "style_event": "light_1"}) # 200 dmg while broken
	await _step(2)
	f.rec.apply_damage({"damage": 60.0, "style_event": "light_1"})
	await _step(2)
	_check(e.is_dead() and died.size() == 1 and e.get_state_label() == "dead", "elite dies at 0 HP, died emitted")
	await _step(60)
	_check(not is_instance_valid(e), "dead elite freed")
	f.root.queue_free()

	print("SMOKE_RESULT fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)
