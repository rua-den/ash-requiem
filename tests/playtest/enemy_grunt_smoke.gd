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
	var warning_hidden := true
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
			warning_hidden = warning_hidden and not g.telegraph.is_visible_in_tree()
		max_att = maxi(max_att, n)
	_check(seen_windup, "windup observed")
	_check(warning_hidden, "no visual warning during actual attacks")
	_check(telegraphed.size() >= 2 and is_equal_approx(AshGruntTuning.new().windup_seconds, 0.7), "attack_telegraphed emitted (%d), windup 0.7" % telegraphed.size())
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
	await _armor_tests()
	await _air_stagger_tests()
	await _string_tests()
	await _wave3_tests()
	await _threat_tests()
	await _issen_tests()
	print("SMOKE_RESULT fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)

func _fresh(wave: int, count: int, first_id: int) -> Dictionary:
	var r := Node3D.new()
	root.add_child(r)
	var pl := FakePlayer.new()
	r.add_child(pl)
	var dir := AshGruntDirector.new()
	r.add_child(dir)
	dir.set_wave(wave)
	var gs: Array[AshGrunt] = []
	for i in count:
		var g: AshGrunt = GRUNT.instantiate()
		r.add_child(g)
		g.global_position = Vector3(2.2 + 0.1 * i, 0, 4.0 * i)
		g.setup(pl, dir, first_id + i, 12.0)
		gs.append(g)
	return {"root": r, "player": pl, "dir": dir, "grunts": gs}

func _wait_label(g: AshGrunt, label: String, frames: int) -> bool:
	for i in frames:
		await _step(1)
		if g.get_state_label() == label:
			return true
		if g.is_dead():
			return false
	return false

func _armor_tests() -> void:
	_check(is_equal_approx(AshGruntTuning.new().attack_damage, 20.0), "grunt damage 20")
	var f := _fresh(1, 1, 101)
	var g: AshGrunt = f.grunts[0]
	var got: bool = await _wait_label(g, "windup_armor", 400)
	_check(got, "windup_armor label reached")
	g._apply_visuals()
	_check(not g._look.armor_label.visible, "armored windup has no warning label")
	var hp0: float = g.get_node("HitReceiver").health
	g.get_node("HitReceiver").apply_damage({"damage": 5.0, "style_event": "light_1"})
	await _step(2)
	var hp1: float = g.get_node("HitReceiver").health
	_check(hp1 < hp0 and g.state == AshGrunt.State.WINDUP, "light hit during armor: damage, no interrupt (%s)" % g.get_state_label())
	_check(g._look.armor_label.visible, "armored contact still gives hit feedback")
	f.root.queue_free()
	var f2 := _fresh(1, 1, 101)
	var g2: AshGrunt = f2.grunts[0]
	got = await _wait_label(g2, "windup_armor", 400)
	g2.get_node("HitReceiver").apply_damage({"damage": 5.0, "style_event": "heavy_1"})
	await _step(2)
	_check(got and g2.get_state_label() == "hitstun", "heavy hit during armor interrupts (%s)" % g2.get_state_label())
	f2.root.queue_free()
	var f3 := _fresh(1, 1, 101)
	var g3: AshGrunt = f3.grunts[0]
	var seen_early := false
	for i in 400:
		await _step(1)
		if g3.state == AshGrunt.State.WINDUP and g3.get_state_label() != "windup_armor":
			g3.get_node("HitReceiver").apply_damage({"damage": 5.0, "style_event": "light_1"})
			await _step(2)
			seen_early = g3.get_state_label() == "hitstun"
			break
	_check(seen_early, "light hit before armor window interrupts")
	f3.root.queue_free()

func _string_tests() -> void:
	var f := _fresh(2, 1, 101)
	var g: AshGrunt = f.grunts[0]
	var pl: FakePlayer = f.player
	var saw2 := false
	var tele2a: Array = []
	g.attack_telegraphed.connect(func(_g, _w): tele2a.append(1))
	for i in 600:
		await _step(1)
		if g.get_state_label() == "windup2":
			saw2 = true
		if pl.calls.size() >= 2:
			break
	_check(pl.calls.size() >= 2 and saw2, "wave 2 string: 2 strikes (%d), windup2 seen" % pl.calls.size())
	_check(tele2a.size() >= 2, "telegraph re-emitted for strike 2 (%d)" % tele2a.size())
	_check(pl.calls.size() >= 2 and float(pl.calls[1].payload.damage) == 20.0, "strike 2 damage 20")
	_check(pl.calls.size() >= 2 and pl.calls[1].t - pl.calls[0].t < 60, "strike gap short")
	# perfect guard on strike 1 -> stagger, no strike 2
	f.root.queue_free()
	var f2 := _fresh(2, 1, 101)
	var g2: AshGrunt = f2.grunts[0]
	var pl2: FakePlayer = f2.player
	pl2.result = "perfect_guard"
	var stag := await _wait_label(g2, "stagger", 600)
	await _step(90)
	_check(stag and pl2.calls.size() == 1, "perfect_guard on strike 1 staggers, cancels string (%d calls)" % pl2.calls.size())
	f2.root.queue_free()

func _wave3_tests() -> void:
	var f := _fresh(3, 3, 200)
	var dir: AshGruntDirector = f.dir
	_check(dir.max_attackers == 2, "wave 3 max_attackers 2")
	var most := 0
	for i in 900:
		await _step(1)
		most = maxi(most, dir.attacker_count())
	_check(most == 2, "director allows 2 attackers at wave 3 (got %d)" % most)
	var f2 := _fresh(1, 1, 1)
	_check(f2.dir.max_attackers == 1, "wave 1 max_attackers 1")
	f.root.queue_free()
	f2.root.queue_free()

func _threat_tests() -> void:
	_check(is_equal_approx(AshGruntTuning.new().cue_seconds, 0.2), "grunt cue window 0.2s")
	var f := _fresh(1, 1, 101)
	var g: AshGrunt = f.grunts[0]
	var idle: Dictionary = g.get_threat()
	_check(not bool(idle.threatening) and float(idle.seconds_to_strike) < 0.0 and not bool(idle.in_cue) and not bool(idle.unblockable), "idle grunt: no threat")
	var cue_early := false
	var cue_ok := false
	var checked := false
	for i in 500:
		await _step(1)
		var t: Dictionary = g.get_threat()
		if g.state == AshGrunt.State.WINDUP:
			checked = true
			var left: float = float(t.seconds_to_strike)
			if bool(t.in_cue) and left > 0.2 + 0.02:
				cue_early = true
			if bool(t.in_cue) and left <= 0.2:
				cue_ok = true
			if not bool(t.threatening):
				cue_early = true
		if g.state == AshGrunt.State.ACTIVE:
			break
	_check(checked and cue_ok and not cue_early, "get_threat in_cue only in last 0.2s of windup")
	f.root.queue_free()

func _issen_tests() -> void:
	var f := _fresh(1, 1, 101)
	var g: AshGrunt = f.grunts[0]
	var got: bool = await _wait_label(g, "windup_armor", 400)
	var hp0: float = g.get_node("HitReceiver").health
	var r: Dictionary = g.receive_issen("true", {"damage": 25.0, "posture": 40.0})
	await _step(2)
	_check(got and g.get_node("HitReceiver").health == hp0 - 25.0 and not bool(r.killed) and g.get_state_label() == "hitstun", "issen damages through armor and interrupts (%s)" % g.get_state_label())
	var r2: Dictionary = g.receive_issen("deflect", {"damage": 500.0, "posture": 50.0})
	await _step(2)
	_check(bool(r2.killed) and g.is_dead(), "issen kills grunt")
	f.root.queue_free()

## A stagger on a grunt in the air knocks it down; it never hangs or attacks up there.
func _air_stagger_tests() -> void:
	var f := _fresh(1, 1, 300)
	var g: AshGrunt = f.grunts[0]
	await _step(2)
	g.air.launch(9.0)
	g.state = AshGrunt.State.AIRBORNE
	await _step(9)
	var up := g.air_height()
	g.stagger(1.0)
	var attacked_up := false
	var landed := false
	for i in 300:
		await _step(1)
		landed = landed or not g.air.airborne
		attacked_up = attacked_up or (g.air_height() > 0.0 and g.state != AshGrunt.State.AIRBORNE and g.state != AshGrunt.State.GETUP)
		if landed and g.state != AshGrunt.State.AIRBORNE and g.state != AshGrunt.State.GETUP:
			break
	_check(up > 0.3 and landed and not attacked_up and is_zero_approx(g.air_height()), "staggered in the air: falls, lands and recovers (h %.2f -> %.2f, %s)" % [up, g.air_height(), g.get_state_label()])
	f.root.queue_free()
