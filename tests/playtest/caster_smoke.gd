extends SceneTree

const CASTER := preload("res://game/enemy/caster/caster.tscn")

class FakePlayer extends Node3D:
	var calls: Array = []
	var result := "hit"
	var motor := Node3D.new()
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func receive_enemy_attack(payload: Dictionary) -> String:
		calls.append(payload)
		return result
	func is_dead() -> bool:
		return false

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

func _fresh(caster_pos: Vector3, id: int) -> Dictionary:
	var r := Node3D.new()
	root.add_child(r)
	var pl := FakePlayer.new()
	r.add_child(pl)
	var dir := AshGruntDirector.new()
	r.add_child(dir)
	var c: AshCaster = CASTER.instantiate()
	r.add_child(c)
	c.global_position = caster_pos
	c.setup(pl, dir, id, 14.0)
	return {"root": r, "player": pl, "caster": c}

func _wait_state(c: AshCaster, st: AshCaster.State, frames: int) -> bool:
	for i in frames:
		await _step(1)
		if c.state == st:
			return true
	return false

func _run() -> void:
	await _kite_tests()
	await _fire_tests()
	await _guard_tests()
	await _death_tests()
	await _pool_tests()
	await _turn_tests()
	await _offscreen_windup_tests()
	await _view_edge_tests()
	await _air_stagger_tests()
	await _first_shot_tests()
	print("SMOKE_RESULT fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)

func _kite_tests() -> void:
	var f := _fresh(Vector3(3, 0, 0), 101)
	var c: AshCaster = f.caster
	var d0 := c.global_position.distance_to(Vector3.ZERO)
	await _step(40)
	var d1 := c.global_position.distance_to(Vector3.ZERO)
	_check(d1 > d0 + 1.0 and c.state == AshCaster.State.REPOSITION, "caster backs off when player is close (%.2f -> %.2f)" % [d0, d1])
	_check(c.bolts_fired == 0, "no bolt before first-attack delay")
	f.root.queue_free()
	var f2 := _fresh(Vector3(13, 0, 0), 102)
	var c2: AshCaster = f2.caster
	await _step(40)
	_check(c2.global_position.distance_to(Vector3.ZERO) < 13.0 - 0.5, "caster closes in when player is far")
	f2.root.queue_free()

func _fire_tests() -> void:
	var f := _fresh(Vector3(7, 0, 0), 101)
	var c: AshCaster = f.caster
	var pl: FakePlayer = f.player
	var tele: Array = []
	c.attack_telegraphed.connect(func(_c, w): tele.append(w))
	var got := await _wait_state(c, AshCaster.State.WINDUP, 200)
	_check(got and tele.size() == 1 and is_equal_approx(tele[0], c.tuning.windup_seconds), "telegraph signal emitted at windup start")
	_check(not c.telegraph.is_visible_in_tree() and c.bolts_fired == 0, "windup draws no warning and fires no bolt")
	var th: Dictionary = c.get_threat()
	_check(bool(th.threatening) and not bool(th.in_cue) and bool(th.ranged), "get_threat: threatening, not yet in cue")
	await _step(int((c.tuning.windup_seconds - c.tuning.cue_seconds * 0.5) * 60.0))
	_check(bool(c.get_threat().in_cue) and c.bolts_fired == 0, "in_cue just before firing")
	var released := await _wait_state(c, AshCaster.State.ACTIVE, 20)
	_check(released and c.bolts_fired == 1, "bolt fired after windup")
	_check(not c.telegraph.is_visible_in_tree() and is_instance_valid(c.last_bolt) and c.last_bolt.is_visible_in_tree(), "release keeps the live projectile visible")
	var purple_parts := 0
	for entry: Dictionary in c._mats:
		var mat: ShaderMaterial = entry["mat"]
		var glow: Color = mat.get_shader_parameter(&"hit_glow")
		var power := float(mat.get_shader_parameter(&"hit_energy"))
		if glow.b > glow.r and glow.r > glow.g and glow.g < 0.65 and is_equal_approx(power, AshEnemyBodyPresenter.STRIKE_GLOW_ENERGY):
			purple_parts += 1
	_check(purple_parts > 0 and purple_parts == c._mats.size(), "caster body retains its violet role color at release, not a white silhouette")
	var hit := false
	for i in 120:
		await _step(1)
		if pl.calls.size() > 0:
			hit = true
			break
	_check(hit and is_equal_approx(float(pl.calls[0].damage), c.tuning.damage) and String(pl.calls[0].attack) == "caster_bolt", "bolt damages player")
	await _step(2)
	_check(not is_instance_valid(c.last_bolt), "bolt consumed on hit")
	f.root.queue_free()
	# dodge: bolt passes through i-frames and never hits twice
	var f2 := _fresh(Vector3(7, 0, 0), 101)
	var pl2: FakePlayer = f2.player
	pl2.result = "dodge"
	await _step(200)
	_check(pl2.calls.size() == 1, "dodged bolt hits once only (%d)" % pl2.calls.size())
	f2.root.queue_free()
	# jump over: bolt flies under a high player
	var f3 := _fresh(Vector3(7, 0, 0), 101)
	var pl3: FakePlayer = f3.player
	pl3.motor.global_position = Vector3(0, 3.0, 0)
	await _step(200)
	_check(pl3.calls.is_empty(), "bolt passes under an airborne player")
	f3.root.queue_free()

func _guard_tests() -> void:
	var f := _fresh(Vector3(7, 0, 0), 101)
	var pl: FakePlayer = f.player
	var c: AshCaster = f.caster
	pl.result = "guard"
	for i in 200:
		await _step(1)
		if pl.calls.size() > 0:
			break
	await _step(2)
	_check(pl.calls.size() == 1 and not is_instance_valid(c.last_bolt) and c.state != AshCaster.State.STAGGER, "guard blocks bolt, no stagger")
	_check(pl.calls[0].has("attacker") and pl.calls[0].attacker == c, "bolt passes attacker for deflect")
	f.root.queue_free()
	var f2 := _fresh(Vector3(7, 0, 0), 101)
	var pl2: FakePlayer = f2.player
	var c2: AshCaster = f2.caster
	pl2.result = "perfect_guard"
	for i in 200:
		await _step(1)
		if pl2.calls.size() > 0:
			break
	await _step(2)
	_check(c2.state == AshCaster.State.STAGGER, "perfect guard staggers caster (%s)" % c2.get_state_label())
	f2.root.queue_free()
	# Issen on a winding-up caster
	var f3 := _fresh(Vector3(3, 0, 0), 101)
	var c3: AshCaster = f3.caster
	var got := await _wait_state(c3, AshCaster.State.WINDUP, 200)
	var hp0: float = c3.get_node("HitReceiver").health
	var r: Dictionary = c3.receive_issen("true", {"damage": 10.0, "posture": 20.0})
	await _step(2)
	_check(got and c3.get_node("HitReceiver").health == hp0 - 10.0 and not bool(r.killed) and c3.get_state_label() == "hitstun" and not c3.get_node("Telegraph").visible, "issen damages and interrupts windup (%s)" % c3.get_state_label())
	f3.root.queue_free()

func _death_tests() -> void:
	var f := _fresh(Vector3(6, 0, 0), 101)
	var c: AshCaster = f.caster
	var died: Array = []
	var hits: Array = []
	c.died.connect(func(_c): died.append(1))
	c.hit_taken.connect(func(_c, e): hits.append(e))
	_check(c.get_status().has("burn_s"), "get_status shape")
	c.get_node("HitReceiver").apply_damage({"damage": 10.0})
	await _step(2)
	_check(hits.size() == 1 and c.get_state_label() == "hitstun" and not c.is_dead(), "hit_taken + hitstun")
	c.get_node("HitReceiver").apply_damage({"damage": 100.0})
	await _step(2)
	_check(c.is_dead() and died.size() == 1, "lethal damage -> dead + died emitted")
	await _step(70)
	_check(not is_instance_valid(c), "dead caster freed")
	f.root.queue_free()

## The route's lesson switch: light hits cannot stop the first shot; heavy can, and only the first is protected.
func _first_shot_tests() -> void:
	var f := _fresh(Vector3(7, 0, 0), 301)
	var c: AshCaster = f.caster
	c.first_attack_forced = true
	_check(await _wait_state(c, AshCaster.State.WINDUP, 200), "lesson caster winds up")
	var health: float = c.receiver.health
	c.receiver.apply_damage({"damage": 5.0, "style_event": "light_1"})
	await _step(2)
	_check(c.state == AshCaster.State.WINDUP and c.receiver.health == health - 5.0, "a light hit damages but the first shot goes on")
	_check(await _wait_state(c, AshCaster.State.ACTIVE, 200) and c.bolts_fired == 1 and not c.first_attack_forced, "the bolt leaves")
	_check(await _wait_state(c, AshCaster.State.WINDUP, 600), "second windup")
	c.receiver.apply_damage({"damage": 1.0, "style_event": "light_1"})
	await _step(2)
	_check(c.state == AshCaster.State.HITSTUN, "a light hit stops the second")
	f.root.queue_free()
	f = _fresh(Vector3(7, 0, 0), 302)
	c = f.caster
	c.first_attack_forced = true
	await _wait_state(c, AshCaster.State.WINDUP, 200)
	c.receiver.apply_damage({"damage": 1.0, "style_event": "heavy"})
	await _step(2)
	_check(c.state == AshCaster.State.HITSTUN, "heavy still stops the first shot")
	c.reset_for_reuse()
	_check(not c.first_attack_forced, "reuse clears it")
	f.root.queue_free()

func _pool_tests() -> void:
	var r := Node3D.new()
	root.add_child(r)
	var pl := FakePlayer.new()
	r.add_child(pl)
	var dir := AshGruntDirector.new()
	r.add_child(dir)
	var pool := AshEnemyPool.new(r)
	pool.prewarm(CASTER, 1)
	_check(pool.free_count(CASTER) == 1, "pool prewarms caster")
	var c: AshCaster = pool.acquire(CASTER)
	c.setup(pl, dir, 201, 14.0)
	c.unpark(Vector3(7, 0, 0))
	await _step(1)
	_check(c.visible and not c.is_dead() and pool.free_count(CASTER) == 0, "acquire + unpark wakes caster")
	c.get_node("HitReceiver").apply_damage({"damage": 100.0})
	await _step(70)
	_check(c.is_dead() and pool.free_count(CASTER) == 1 and not c.visible, "dead caster returns to pool")
	var c2: AshCaster = pool.acquire(CASTER)
	c2.setup(pl, dir, 202, 14.0)
	c2.unpark(Vector3(7, 0, 0))
	await _step(1)
	_check(c2 == c and not c2.is_dead() and c2.get_node("HitReceiver").health == c2.tuning.max_health and c2.get_node("Hurtbox").enabled, "reused caster is alive with full health")
	var got := await _wait_state(c2, AshCaster.State.WINDUP, 200)
	_check(got, "reused caster attacks again")
	r.queue_free()

## Combat Lab rules (the director has a `ranged_view`): off screen no shot, the live bolt holds the turn, and every way
## a turn holder can leave the fight gives the turn back.
func _turn_tests() -> void:
	var f := _fresh(Vector3(7, 0, 0), 101)
	var c: AshCaster = f.caster
	var pl: FakePlayer = f.player
	var dir: AshGruntDirector = c.get("_director")
	pl.result = "ignored"
	dir.ranged_view = func(at: Vector3) -> bool: return at.x < 5.5
	await _step(30)
	_check(c.attacks_started == 0 and c.global_position.x < 6.5, "off screen: walks in and does not start a shot (%.2f)" % c.global_position.x)
	var got := await _wait_state(c, AshCaster.State.WINDUP, 240)
	_check(got and c.global_position.x < 5.5 and dir.has_token(c), "on screen: takes the turn and winds up")
	c.stagger(0.5)
	_check(not dir.has_token(c), "staggered holder gives the turn back")
	got = await _wait_state(c, AshCaster.State.ACTIVE, 400)
	var other := RefCounted.new()
	await _step(40)
	_check(got and dir.live_bolt_count() == 1 and not dir.has_token(c) and not dir.request_token(other), "a live bolt holds the only turn")
	c.stagger(c.tuning.bolt_lifetime + 0.5)  # keeps the caster from asking again while its bolt runs out
	await _step(int(c.tuning.bolt_lifetime * 60.0))
	_check(dir.live_bolt_count() == 0 and dir.request_token(other), "an expired bolt frees the turn")
	dir.release_token(other)
	got = await _wait_state(c, AshCaster.State.WINDUP, 400)
	c.park()
	_check(got and dir.attacker_count() == 0, "parked holder gives the turn back")
	c.reset_for_reuse()
	c.unpark(Vector3(5, 0, 0))
	got = await _wait_state(c, AshCaster.State.WINDUP, 400)
	_check(got, "reused caster gets a turn again")
	c.get_node("HitReceiver").apply_damage({"damage": 100.0})
	await _step(2)
	_check(c.is_dead() and dir.attacker_count() == 0, "dead holder gives the turn back")
	f.root.queue_free()

## A stagger (perfect-guarded bolt) on a caster in the air knocks it down; it never hangs or attacks up there.
func _air_stagger_tests() -> void:
	for when: String in ["rising", "falling"]:
		var f := _fresh(Vector3(7, 0, 0), 101)
		var c: AshCaster = f.caster
		var dir: AshGruntDirector = c.get("_director")
		await _wait_state(c, AshCaster.State.WINDUP, 200)
		c.air.launch(9.0)
		c.state = AshCaster.State.AIRBORNE
		await _step(9 if when == "rising" else 28)
		var was_up := c.air_height() > 0.3 and (c.air.vy > 0.0) == (when == "rising")
		c.stagger(c.tuning.perfect_guard_stagger)
		_check(was_up and not dir.has_token(c), "%s: staggered in the air, turn returned (h=%.2f)" % [when, c.air_height()])
		var attacked_up := false
		var landed := false
		for i in 300:
			await _step(1)
			landed = landed or not c.air.airborne
			attacked_up = attacked_up or (c.air_height() > 0.0 and (c.state == AshCaster.State.WINDUP or c.state == AshCaster.State.REPOSITION))
			if landed and c.state == AshCaster.State.REPOSITION:
				break
		_check(landed and not attacked_up and is_zero_approx(c.air_height()) and is_zero_approx(c.global_position.y), "%s: falls, lands and recovers (h=%.2f %s)" % [when, c.air_height(), c.get_state_label()])
		f.root.queue_free()
	var g := _fresh(Vector3(7, 0, 0), 101)
	var cg: AshCaster = g.caster
	await _step(5)
	cg.stagger(0.5)
	_check(cg.state == AshCaster.State.STAGGER, "grounded stagger is unchanged")
	await _step(40)
	_check(cg.state == AshCaster.State.REPOSITION, "grounded stagger ends after its time")
	g.root.queue_free()

## Combat Lab: a dash that leaves the shooter off screen cancels the wind-up (turn returned, retried later), but not
## once the "about to fire" cue has lit.
func _offscreen_windup_tests() -> void:
	for late: bool in [false, true]:
		var f := _fresh(Vector3(7, 0, 0), 101)
		var c: AshCaster = f.caster
		var dir: AshGruntDirector = c.get("_director")
		var view := [true]
		dir.ranged_view = func(_at: Vector3) -> bool: return view[0]
		var winding := await _wait_state(c, AshCaster.State.WINDUP, 200)
		await _step(int((c.tuning.windup_seconds - (c.tuning.cue_seconds * 0.5 if late else c.tuning.cue_seconds + 0.2)) * 60.0))
		view[0] = false
		await _step(2)
		if late:
			await _step(int(c.tuning.cue_seconds * 60.0))
			_check(winding and c.bolts_fired == 1, "off screen after the cue lit: the shot still fires (%d)" % c.bolts_fired)
		else:
			_check(winding and c.state == AshCaster.State.REPOSITION and not dir.has_token(c) and not c.telegraph.visible, "off screen mid wind-up: cancels and returns the turn (%s)" % c.get_state_label())
			await _step(90)
			_check(c.bolts_fired == 0, "off screen mid wind-up: nothing fires (%d)" % c.bolts_fired)
			view[0] = true
			var again := await _wait_state(c, AshCaster.State.ACTIVE, 200)
			_check(again and c.bolts_fired == 1, "back on screen: it retries and fires")
		f.root.queue_free()

## A view tighter than the kiting distance (closest zoom) must not make the caster step in and out forever.
func _view_edge_tests() -> void:
	var f := _fresh(Vector3(7, 0, 0), 101)
	var c: AshCaster = f.caster
	var dir: AshGruntDirector = c.get("_director")
	dir.ranged_view = func(at: Vector3) -> bool: return Vector2(at.x, at.z).length() < 5.0
	c.set("_cooldown", 999.0)
	var last := Vector2(c.global_position.x, c.global_position.z).length()
	var heading := 0.0
	var reversals := 0
	for i in 600:
		await _step(1)
		var now := Vector2(c.global_position.x, c.global_position.z).length()
		if absf(now - last) > 0.005:
			if heading != 0.0 and signf(now - last) != heading:
				reversals += 1
			heading = signf(now - last)
		last = now
	_check(reversals <= 2 and last < 5.0, "screen edge inside the kiting distance: settles, no jitter (%d reversals, at %.2f)" % [reversals, last])
	f.root.queue_free()
