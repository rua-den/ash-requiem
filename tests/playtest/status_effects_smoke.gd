extends SceneTree

# Enemy status effects: burn totals, chill slowdown, shatter, grapple yank / anchor.
#   godot --headless --path . --script res://tests/playtest/status_effects_smoke.gd

const GRUNT := preload("res://game/enemy/grunt.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")

class FakePlayer extends Node3D:
	var motor := Node3D.new()
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func receive_enemy_attack(_payload: Dictionary) -> String:
		return "miss"
	func is_dead() -> bool:
		return false

var _fail := 0
var _root3: Node3D
var _player: FakePlayer

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _step(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	call_deferred("_run")

func _spawn(scene: PackedScene, pos: Vector3, id: int) -> AshGrunt:
	var g: AshGrunt = scene.instantiate()
	_root3.add_child(g)
	g.global_position = pos
	g.setup(_player, null, id, 40.0)
	return g

func _hit(g: AshGrunt, style: String, damage := 7.0) -> void:
	g.receiver.apply_damage({"damage": damage, "style_event": style, "hitstun_seconds": 0.0, "knockback_speed_mps": 0.0})
	await _step(2)

func _run() -> void:
	_root3 = Node3D.new()
	root.add_child(_root3)
	_player = FakePlayer.new()
	_root3.add_child(_player)
	await _step(2)

	await _queue_regressions()

	# --- burn: total damage = dps x seconds, delivered as burn_tick events, no flinch
	var g := _spawn(GRUNT, Vector3(0, 0, -20), 201)
	g.receiver.max_health = 100.0
	g.receiver.reset_health()
	await _hit(g, "twin_blades_light_1_hit")
	var st := g.get_status()
	_check(float(st["burn_s"]) > 2.0 and float(st["chill_s"]) == 0.0, "fire hit applies burn (%s)" % str(st))
	var hp_after_hit := g.receiver.health
	await _step(40)
	_check(g.receiver.health < hp_after_hit and g.status.is_burning(), "burn ticking")
	_check(g.get_state_label() != "hitstun", "the opening hitstun is over while the burn still ticks")
	var ticks_before := g.receiver.hit_count
	# Every later pulse is watched: none of them may flinch the grunt.
	var pulses := 0
	var flinched := false
	for _i in 190:
		var before := g.receiver.hit_count
		await _step(1)
		pulses += g.receiver.hit_count - before
		flinched = flinched or g.get_state_label() == "hitstun"
	_check(pulses > 0 and not flinched, "no hitstun during %d watched burn pulses" % pulses)
	var burned := hp_after_hit - g.receiver.health
	_check(absf(burned - 15.0) < 0.01, "burn total = dps x seconds (5 x 3 = 15, got %.3f)" % burned)
	_check(float(g.get_status()["burn_s"]) == 0.0 and not g.status.is_burning(), "burn expired")
	_check(g.receiver.hit_count - ticks_before >= 8, "burn delivered as separate tick events (%d)" % (g.receiver.hit_count - ticks_before))
	_check(g.get_state_label() != "hitstun", "burn ticks do not flinch the grunt")

	# --- chill slows approach speed
	var fast := _spawn(GRUNT, Vector3(-6, 0, -30), 202)
	var slow := _spawn(GRUNT, Vector3(6, 0, -30), 203)
	slow.status.apply_chill(0.4, 5.0)
	_check(absf(slow.status.speed_scale() - 0.6) < 0.001 and fast.status.speed_scale() == 1.0, "chill speed scale 0.6 (got %.2f)" % slow.status.speed_scale())
	var f0 := fast.global_position
	var s0 := slow.global_position
	await _step(60)
	var df := fast.global_position.distance_to(f0)
	var ds := slow.global_position.distance_to(s0)
	_check(ds < df * 0.8 and ds > 0.1, "chilled grunt approaches slower (%.2f vs %.2f m)" % [ds, df])
	var mat_chill_tint := false
	for e in slow._mats:
		if ((e["mat"] as ShaderMaterial).get_shader_parameter(&"albedo") as Color).b > (e["base"] as Color).b:
			mat_chill_tint = true
	_check(mat_chill_tint and slow.status.fx.is_chilled(), "chill tints the grunt and shows frost fx")
	fast.queue_free()
	slow.queue_free()

	# --- shatter: fire then ice (or ice then fire) consumes both exactly once
	var m := _spawn(GRUNT, Vector3(0, 0, -20), 204)
	m.receiver.max_health = 200.0
	m.receiver.reset_health()
	await _hit(m, "twin_blades_light_1_hit") # fire
	_check(m.status.is_burning() and m.status.shatter_count == 0, "fire hit burns")
	await _hit(m, "twin_blades_light_2_hit") # ice on a burning target
	_check(m.status.shatter_count == 1 and not m.status.is_burning() and not m.status.is_chilled(), "ice on burning target shatters once and clears both")
	_check(absf(m.receiver.health - (200.0 - 7.0 - 7.0 - EnemyStatus.SHATTER_DAMAGE)) < 0.01, "shatter deals +15 damage (hp %.2f)" % m.receiver.health)
	await _step(10)
	_check(m.status.shatter_count == 1, "shatter does not retrigger")
	await _hit(m, "twin_blades_light_2_hit") # ice alone
	await _hit(m, "twin_blades_light_3_hit") # fire on chilled
	_check(m.status.shatter_count == 2, "fire on chilled target shatters")
	m.queue_free()

	# --- grunt yank
	var y := _spawn(GRUNT, Vector3(0, 0, -5.0), 205)
	await _step(1)
	var ev := {"style_event": "chain_whip_heavy_grapple_hit", "latched_direction": Vector3(0, 0, -1)}
	var resp := y.grapple_response(_player, ev)
	_check(resp == &"yank", "grunt answers grapple with yank")
	await _step(15)
	var gap := y.global_position.distance_to(_player.motor.global_position)
	_check(absf(gap - AshGrunt.YANK_DISTANCE) < 0.25, "yanked grunt ends %.2f m from the puller (want 1.2)" % gap)
	y.queue_free()

	# --- yank cancels a windup
	var w := _spawn(GRUNT, Vector3(0, 0, -1.5), 206)
	for i in 120:
		await physics_frame
		if w.state == AshGrunt.State.WINDUP:
			break
	var was_windup: bool = w.state == AshGrunt.State.WINDUP
	if was_windup:
		w.grapple_response(_player, ev)
		await _step(1)
	_check(was_windup and w.state == AshGrunt.State.HITSTUN, "yank cancels a grunt windup (windup seen %s)" % str(was_windup))
	w.queue_free()

	# --- elite: anchor + posture, burn bypasses posture and the break multiplier
	var e: AshElite = _spawn(ELITE, Vector3(0, 0, -6), 207) as AshElite
	await _step(2)
	var p0 := e.posture
	var r2 := e.grapple_response(_player, ev)
	_check(r2 == &"anchor" and e.posture > p0, "elite answers grapple with anchor and takes posture (%.0f)" % e.posture)
	var posture_before := e.posture
	e.status.apply_burn(8.0, 1.0)
	await _step(80)
	_check(absf(e.posture - posture_before) < 0.001 or e.posture < posture_before, "burn ticks add no posture to the elite")
	e.add_posture(200.0)
	await _step(2)
	_check(e.is_broken(), "elite broken")
	var hp := e.receiver.health
	e.status.apply_burn(8.0, 1.0)
	await _step(80)
	_check(absf((hp - e.receiver.health) - 8.0) < 0.01, "burn on a broken elite is not doubled (%.2f)" % (hp - e.receiver.health))
	var posture_hit := EnemyStatus.posture_for_event({"style_event": "gauntlets_heavy_dive_hit"})
	_check(posture_hit == 55.0, "gauntlet dive posture 55 from the style table")

	print("SMOKE_RESULT fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)

func _queue_regressions() -> void:
	for scene: PackedScene in [GRUNT, ELITE, preload("res://game/enemy/caster/caster.tscn")]:
		var actor: Variant = scene.instantiate()
		_root3.add_child(actor)
		actor.setup(_player, null, 290, 40.0)
		actor.global_position = Vector3(8, 0, -16)
		var receiver: HitReceiver = actor.receiver
		receiver.max_health = 300.0
		receiver.reset_health()
		var seen: Array[String] = []
		actor.hit_taken.connect(func(_a, event): seen.append(event["style_event"]))
		receiver.apply_damage({"damage": 1.0, "style_event": "twin_blades_light_1_hit"})
		receiver.apply_damage({"damage": 1.0, "style_event": "light_opener_hit"})
		await _step(2)
		_check(seen == ["twin_blades_light_1_hit", "light_opener_hit"] and actor.status.is_burning(), "%s two hits in order and first applies burn: %s" % [actor.name, seen])
		seen.clear()
		receiver.apply_damage({"damage": 1.0, "style_event": "twin_blades_light_2_hit"})
		actor.receive_issen("deflect", {"damage": 1.0, "posture": 0.0})
		# The two twin blade hits (1 damage each) are scaled by this kind's matchup (resistances.tres).
		var kind := StringName((actor.get_script() as Script).resource_path.get_file().get_basename())
		var matchup: float = (load(AshResistances.DATA_PATH) as AshResistances).multiplier(kind, &"twin_blades")
		_check(seen == ["twin_blades_light_2_hit", "issen_deflect"] and actor.status.shatter_count == 1 and is_equal_approx(receiver.health, 281.0 - 2.0 * (matchup - 1.0)), "%s Issen flushes pending ice plus nested shatter once: %s hp=%.0f" % [actor.name, seen, receiver.health])
		await _step(2)
		_check(seen.size() == 2 and receiver.hit_count == 5, "%s synchronous Issen is not replayed" % actor.name)
		receiver.apply_damage({"damage": 1.0, "style_event": "stale"})
		actor.reset_for_reuse()
		await _step(2)
		_check(seen.size() == 2 and receiver.hit_count == 0, "%s pooled life drops pending hits" % actor.name)
		seen.clear()
		var deaths: Array[int] = []
		actor.died.connect(func(_a): deaths.append(seen.size()))
		receiver.apply_damage({"damage": 1.0, "style_event": "first"})
		receiver.apply_damage({"damage": 1000.0, "style_event": "last"})
		await _step(3)
		_check(seen == ["first", "last"] and deaths == [2], "%s accepted reactions precede single death: %s %s" % [actor.name, seen, deaths])
		actor.queue_free()
		await _step(1)
