extends SceneTree

const GRUNT := preload("res://game/enemy/grunt.tscn")

class FakePlayer extends Node3D:
	var calls: Array = []
	var result := "hit"
	var dead := false
	var motor := Node3D.new()
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func receive_enemy_attack(payload: Dictionary) -> String:
		calls.append({"t": Engine.get_physics_frames(), "payload": payload})
		return result
	func is_dead() -> bool:
		return dead

var _fail := 0
var _died := 0

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _step(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var root3 := Node3D.new()
	root.add_child(root3)
	var player := FakePlayer.new()
	root3.add_child(player)
	var director := AshGruntDirector.new()
	root3.add_child(director)
	var grunts: Array[AshGrunt] = []
	for i in 3:
		var g: AshGrunt = GRUNT.instantiate()
		root3.add_child(g)
		g.global_position = Vector3(6.0 * cos(i * 2.1), 0, 6.0 * sin(i * 2.1))
		g.setup(player, director, 100 + i, 12.0)
		g.died.connect(func(_x): _died += 1)
		grunts.append(g)
	await _step(1)
	var start_d := grunts[0].global_position.distance_to(player.motor.global_position)
	await _step(60)
	var d1 := grunts[0].global_position.distance_to(player.motor.global_position)
	_check(d1 < start_d - 1.0, "grunts approach (%.2f -> %.2f)" % [start_d, d1])
	var max_att := 0
	var seen_windup := false
	var tele_ok := true
	var telegraphed: Array = []
	for g in grunts:
		g.attack_telegraphed.connect(func(_g, _w): telegraphed.append(1))
	for i in 600:
		await _step(1)
		var n := 0
		for g in grunts:
			if g.state == AshGrunt.State.WINDUP or g.state == AshGrunt.State.ACTIVE or g.state == AshGrunt.State.RECOVERY:
				n += 1
			if g.state == AshGrunt.State.WINDUP:
				seen_windup = true
			var tv: bool = g.get_node("Telegraph").visible
			var want := g.state == AshGrunt.State.WINDUP or g.state == AshGrunt.State.ACTIVE
			if tv != want:
				tele_ok = false
		max_att = maxi(max_att, n)
	_check(seen_windup, "windup observed")
	_check(tele_ok, "telegraph visible only during windup/active")
	_check(telegraphed.size() >= 2 and is_equal_approx(AshGrunt.WINDUP_SECONDS, 0.7), "attack_telegraphed emitted (%d), windup 0.7" % telegraphed.size())
	_check(max_att == 1, "max simultaneous attackers == 1 (got %d)" % max_att)
	_check(player.calls.size() >= 2, "attacks reach player stub (%d calls)" % player.calls.size())
	var ids := {}
	for c in player.calls:
		ids[c.payload.attacker_id] = true
	_check(ids.size() >= 2, "attack rotation across grunts (%d distinct)" % ids.size())
	player.result = "perfect_guard"
	var staggered := false
	for i in 600:
		await _step(1)
		for g in grunts:
			if g.get_state_label() == "stagger":
				staggered = true
		if staggered:
			break
	_check(staggered, "perfect_guard causes stagger")
	player.result = "hit"
	var g0 := grunts[0]
	var pos_before := g0.global_position
	var hits: Array = []
	g0.hit_taken.connect(func(_g, e): hits.append(e))
	g0.get_node("HitReceiver").apply_damage({"damage": 10.0, "hitstun_seconds": 0.0, "knockback_speed_mps": 0.0})
	await _step(2)
	_check(hits.size() == 1 and float(hits[0].damage) == 10.0, "hit_taken emitted")
	var nums := 0
	for c in root3.get_children():
		if c is AshDamageNumber:
			nums += 1
	_check(nums >= 1, "damage number spawned (%d)" % nums)
	_check(g0.get_state_label() == "hitstun", "hit causes hitstun (%s)" % g0.get_state_label())
	await _step(10)
	_check(g0.global_position.distance_to(pos_before) > 0.05, "knockback moves grunt")
	g0.get_node("HitReceiver").apply_damage({"damage": 100.0})
	await _step(2)
	_check(g0.is_dead() and _died == 1, "lethal damage -> dead + died emitted")
	await _step(60)
	_check(not is_instance_valid(g0), "dead grunt freed")
	print("SMOKE_RESULT fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)
