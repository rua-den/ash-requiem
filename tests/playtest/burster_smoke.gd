extends SmokeBase
## Burster behaviour, driven tick by tick: approach, fuse and circle, one burst inside the drawn radius, height and
## walls, every interruption, Perfect Guard / Issen, self-burst marking, pooled reuse, determinism. The last cases
## fight the real player in the Combat Lab arena (hit, guard, Perfect Guard, dodge, True Issen, leaving the circle).

const SCENE := preload("res://game/enemy/burster/burster.tscn")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const Tuning := preload("res://game/enemy/burster/burster_tuning.tres")
const DT := 1.0 / 60.0
const LIGHT := {"damage": 5.0, "style_event": "light_1"}
const HEAVY := {"damage": 5.0, "style_event": "heavy"}

class ProbeMotor extends Node3D:
	var facing := Vector3.FORWARD

class ProbePlayer extends Node3D:
	var motor := ProbeMotor.new()
	var label := "idle"
	var attacks: Array[Dictionary] = []
	var outcome := "hit"
	var dead := false

	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)

	func is_dead() -> bool:
		return dead

	func get_state_label() -> String:
		return label

	func receive_enemy_attack(attack: Dictionary) -> String:
		attacks.append(attack)
		return outcome

var _world: Node3D
var _hero: ProbePlayer
var _director: AshGruntDirector

func _run() -> void:
	_world = Node3D.new()
	root.add_child(_world)
	_hero = ProbePlayer.new()
	_world.add_child(_hero)
	_director = AshGruntDirector.new()
	_director.set_physics_process(false)
	_world.add_child(_director)
	await _frames(2)
	_test_fuse_and_telegraph()
	_test_burst_once()
	_test_radius_and_height()
	_test_leaving()
	_test_airborne_target()
	_test_interruptions()
	_test_armored_end_of_fuse()
	_test_first_fuse_forced()
	_test_outcomes()
	_test_chill()
	_test_pool()
	await _test_keg()
	_test_determinism()
	await _test_wall()
	_world.queue_free()
	await process_frame
	await _test_real_player()
	_finish("BURSTER_SMOKE")

# ---- helpers ----------------------------------------------------------------

func _make(at: Vector3, id: int = 2) -> AshBurster:
	var enemy: AshBurster = SCENE.instantiate()
	_world.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.setup(_hero, _director, id, 11.0)
	enemy.global_position = at
	return enemy

func _reset_probe() -> void:
	_director.reset()
	_hero.motor.position = Vector3.ZERO
	_hero.attacks.clear()
	_hero.outcome = "hit"
	_hero.dead = false
	_hero.label = "idle"

func _fresh(at := Vector3(0, 0, -5)) -> AshBurster:
	_reset_probe()
	return _make(at)

func _tick(enemy: AshGrunt, count: int = 1) -> void:
	for i in count:
		_director._physics_process(DT)
		enemy._physics_process(DT)

func _until(enemy: AshGrunt, state: int, limit: int = 600) -> bool:
	for i in limit:
		if enemy.state == state:
			return true
		_tick(enemy)
	return enemy.state == state

## A burster whose fuse has just been lit.
func _lit() -> AshBurster:
	var enemy := _fresh()
	_until(enemy, AshGrunt.State.WINDUP)
	return enemy

## Ticks the fuse until `ticks_left` remain.
func _burn_to(enemy: AshBurster, ticks_left: int) -> void:
	while enemy.state == AshGrunt.State.WINDUP and enemy._fuse_left() > ticks_left * DT + 0.0001:
		_tick(enemy)

func _burn_out(enemy: AshBurster) -> void:
	for i in 200:
		if enemy.state != AshGrunt.State.WINDUP:
			return
		_tick(enemy)

## Presentation: the keg is carried in both hands, stays out of the fuse tint, goes with the burst and comes back.
func _test_keg() -> void:
	var enemy := _fresh()
	var keg := enemy.get_node_or_null("Body/Keg") as Node3D
	_check(keg != null, "carries a powder keg")
	if keg == null:
		enemy.free()
		return
	var wood := (keg.get_node("Wood") as MeshInstance3D).material_override as ShaderMaterial
	var spark := keg.get_node("Spark") as Node3D
	_check(wood != null and enemy._all_mats.has(wood) and not enemy._mats.any(func(e: Dictionary) -> bool: return e["mat"] == wood),
		"the keg dissolves with the body but takes no body tint")
	var hands: Array = ["hand.l", "hand.r"].map(func(bone: String) -> BoneAttachment3D:
		var attachment := BoneAttachment3D.new()
		attachment.bone_name = bone
		enemy.model.skeleton.add_child(attachment)
		return attachment)
	await _frames(30)
	for hand: BoneAttachment3D in hands:
		var gap := hand.global_position.distance_to(keg.global_position)
		_check(gap < 0.65 and hand.global_position.z < enemy.global_position.z - 0.25, "%s holds the keg in front (%.2f m from its middle)" % [hand.bone_name, gap])
	var ember := spark.scale.x
	_until(enemy, AshGrunt.State.WINDUP)
	_burn_to(enemy, 20)
	await _frames(2)
	_check(keg.visible and spark.scale.x > ember * 1.2, "the fuse spark swells while the fuse burns (%.2f)" % spark.scale.x)
	_burn_out(enemy)
	_check(enemy.is_dead() and not keg.visible, "the keg is gone with the burst")
	enemy.reset_for_reuse()
	await _frames(2)
	_check(keg.visible and spark.visible and is_equal_approx(spark.scale.x, ember) and float(wood.get_shader_parameter(&"dissolve")) == 0.0,
		"a pooled burster has its keg back, fuse cold")
	_reset_probe()
	enemy.free()

# ---- behaviour --------------------------------------------------------------

func _test_fuse_and_telegraph() -> void:
	var enemy := _fresh()
	var grunt: AshGrunt = GRUNT.instantiate()
	_world.add_child(grunt)
	grunt.set_physics_process(false)
	_check(enemy.receiver.health == 35.0 and enemy.receiver.health < grunt.receiver.health, "more fragile than the grunt")
	_check(Tuning.approach_speed > grunt.tuning.approach_speed, "walks faster than the grunt")
	grunt.free()
	var model := enemy.model
	_check(model != null and model.main_hand == null and model.off_hand == null, "mounts no weapon")
	var telegraphed: Array[float] = []
	enemy.attack_telegraphed.connect(func(_e: Node, secs: float) -> void: telegraphed.append(secs))
	var ring: Node3D = enemy.get_node("BlastRing")
	_check(not ring.visible and not enemy.get_threat()["threatening"], "no circle and no threat while approaching")
	_check(_until(enemy, AshGrunt.State.WINDUP), "lights its fuse")
	var at := enemy.global_position
	_check(Vector2(at.x, at.z).length() <= Tuning.fuse_start_range + 0.01, "stops close (%.2f m)" % Vector2(at.x, at.z).length())
	_check(_director.has_token(enemy) and telegraphed == [Tuning.windup_seconds], "one token and one telegraph")
	var rim := (ring.get_child(0) as MeshInstance3D).mesh as TorusMesh
	_check(ring.visible and is_equal_approx(rim.outer_radius, Tuning.blast_radius) and ring.scale.is_equal_approx(Vector3.ONE),
		"the circle is drawn at exactly the blast radius")
	var ticks := 0
	var cue_ticks := 0
	var glow_early := -1.0
	var glow_late := 0.0
	var material := enemy.model.body_materials[0]["mat"] as ShaderMaterial
	while enemy.state == AshGrunt.State.WINDUP and ticks < 200:
		var threat := enemy.get_threat()
		_check(threat["threatening"] and not threat["unblockable"], "the fuse is a guardable threat")
		cue_ticks += 1 if threat["in_cue"] else 0
		_check(bool(ring.cue) == bool(threat["in_cue"]), "circle cue matches the threat cue")
		_tick(enemy)
		ticks += 1
		if ticks == 10:
			glow_early = float(material.get_shader_parameter(&"hit_energy"))
		if ticks == 55:
			glow_late = float(material.get_shader_parameter(&"hit_energy"))
	_check(absi(ticks - roundi(Tuning.windup_seconds / DT)) <= 1, "the fuse lasts %.2fs (%d ticks)" % [Tuning.windup_seconds, ticks])
	_check(absi(cue_ticks - roundi(Tuning.cue_seconds / DT)) <= 1, "cue covers the last ticks (%d)" % cue_ticks)
	_check(glow_early > 0.0 and glow_late > glow_early, "the body glow builds (%.2f -> %.2f)" % [glow_early, glow_late])
	_check(at.is_equal_approx(enemy.global_position) or enemy.is_dead(), "holds still while the fuse burns")
	enemy.free()

func _test_burst_once() -> void:
	var enemy := _lit()
	var deaths: Array[bool] = []
	enemy.died.connect(func(e: Node) -> void: deaths.append(e.has_meta(AshBurster.SELF_BURST)))
	var bystander: AshGrunt = GRUNT.instantiate()
	_world.add_child(bystander)
	bystander.set_physics_process(false)
	bystander.global_position = enemy.global_position + Vector3(0.6, 0, 0)
	var health := bystander.receiver.health
	_burn_out(enemy)
	_tick(enemy, 30)
	_check(_hero.attacks.size() == 1, "bursts once (%d blows)" % _hero.attacks.size())
	var blow: Dictionary = _hero.attacks[0] if not _hero.attacks.is_empty() else {}
	_check(blow.get("damage") == Tuning.attack_damage and blow.get("attacker_id") == enemy.stable_id
		and blow.get("attack") == "burster_burst" and not blow.get("unblockable", false), "the blow is a normal enemy attack")
	_check(enemy.is_dead() and not enemy.alive and deaths == [true], "its own burst kills it, reported once and marked")
	_check(_director.attacker_count() == 0 and not enemy.get_threat()["threatening"], "token released, no threat")
	_check(not (enemy.get_node("BlastRing") as Node3D).visible and not enemy.telegraph.visible, "circle and mark gone")
	_check(bystander.receiver.health == health, "the burst does not hurt other enemies")
	bystander.free()
	enemy.free()

func _test_radius_and_height() -> void:
	var cases: Array = [
		["just inside", Vector3(Tuning.blast_radius - 0.03, 0, 0), true],
		["just outside", Vector3(Tuning.blast_radius + 0.03, 0, 0), false],
		["behind it", Vector3(0, 0, -1.8), true],
		["jumping low", Vector3(0, Tuning.blast_height - 0.05, 0.5), true],
		["far above", Vector3(0, Tuning.blast_height + 0.05, 0.5), false],
		["far below", Vector3(0, -Tuning.blast_height - 0.05, 0.5), false],
	]
	for row: Array in cases:
		var enemy := _lit()
		var centre := enemy.global_position
		var offset: Vector3 = row[1]
		_hero.motor.position = Vector3(centre.x + offset.x, offset.y, centre.z + offset.z)
		var threat := enemy.get_threat()
		_check(threat["threatening"] == row[2], "threat %s is %s" % [row[0], row[2]])
		_burn_out(enemy)
		_check(_hero.attacks.size() == (1 if row[2] else 0), "burst %s %s" % [row[0], "hits" if row[2] else "misses"])
		_check(enemy.is_dead(), "it dies either way (%s)" % row[0])
		enemy.free()

func _test_leaving() -> void:
	# The probe never dodges, so outside the circle it is not even called; the real player cases cover dodging.
	var enemy := _lit()
	_hero.motor.position = enemy.global_position + Vector3(Tuning.blast_radius + 0.5, 0, 0)
	_burn_out(enemy)
	_check(_hero.attacks.is_empty() and enemy.last_attack_result == "miss", "walking out of the circle avoids it")
	enemy.free()

## Out of the burst's height it waits where it would light its fuse, never walking in underneath; it lights as soon as the
## target is back down. The wait still gives its turn back after close_timeout.
func _test_airborne_target() -> void:
	for start: Vector3 in [Vector3(0, 0, -5), Vector3(4, 0, 4)]:
		var enemy := _fresh(start)
		_hero.motor.position = Vector3(0, Tuning.blast_height + 0.3, 0)
		var nearest := INF
		var released := false
		for i in roundi((Tuning.close_timeout + 2.0) / DT):
			_tick(enemy)
			nearest = minf(nearest, Vector2(enemy.global_position.x, enemy.global_position.z).length())
			released = released or enemy.state == AshGrunt.State.CIRCLE and _director.attacker_count() == 0
		_check(nearest >= Tuning.fuse_start_range - 0.1 and enemy.attacks_started == 0, "waits at fuse range under an airborne target (%.2f m)" % nearest)
		_check(released, "a long wait gives the turn back")
		_hero.motor.position.y = 0.0
		var ticks := 0
		while enemy.state != AshGrunt.State.WINDUP and ticks < 120:
			_tick(enemy)
			ticks += 1
		_check(enemy.state == AshGrunt.State.WINDUP, "comes on as soon as the target lands (%d ticks)" % ticks)
		enemy.free()
	# Already at fuse range when the target jumps: it stands, it does not creep to the spot below.
	var close := _fresh()
	_until(close, AshGrunt.State.CLOSE)
	close.global_position = Vector3(0, 0, -1.2)
	_hero.motor.position = Vector3(0, Tuning.blast_height + 0.3, 0)
	var at := close.global_position
	_tick(close, 60)
	_check(at.is_equal_approx(close.global_position), "stands still under a jumping target (moved %.2f m)" % at.distance_to(close.global_position))
	close.free()

func _exits() -> Dictionary:
	return {
		"light hit": func(e: AshBurster) -> void:
			e.receiver.apply_damage(LIGHT)
			_tick(e),
		"heavy hit": func(e: AshBurster) -> void:
			e.receiver.apply_damage(HEAVY)
			_tick(e),
		"kill": func(e: AshBurster) -> void:
			e.receiver.apply_damage({"damage": 999.0, "style_event": "light_1"})
			_tick(e),
		"launch": func(e: AshBurster) -> void:
			e.receiver.apply_damage({"damage": 1.0, "style_event": "launcher", "launch_velocity_mps": Vector3(0, 9, 0)})
			_tick(e)
			_check(e.is_airborne(), "a launcher sends it airborne"),
		"stagger": func(e: AshBurster) -> void: e.stagger(1.0),
		"grapple": func(e: AshBurster) -> void: e.grapple_response(_hero, {}),
		"issen": func(e: AshBurster) -> void: e.receive_issen("deflect", {"damage": 5.0}),
		"park": func(e: AshBurster) -> void: e.park(),
	}

func _test_interruptions() -> void:
	var exits := _exits()
	for exit_name: String in exits:
		for phase: String in ["close-in", "fuse"]:
			var enemy := _fresh()
			_until(enemy, AshGrunt.State.CLOSE if phase == "close-in" else AshGrunt.State.WINDUP)
			_tick(enemy, 0 if phase == "close-in" else 20)
			var label := "%s during %s" % [exit_name, phase]
			_check(_director.has_token(enemy), "holds a token: " + label)
			(exits[exit_name] as Callable).call(enemy)
			_check(_director.attacker_count() == 0 and not enemy._has_token, "token released: " + label)
			_check(enemy.state != AshGrunt.State.WINDUP and not enemy.get_threat()["threatening"]
				and not (enemy.get_node("BlastRing") as Node3D).visible and not enemy.telegraph.visible,
				"fuse, threat and circle cancelled: " + label)
			if exit_name != "park":
				_tick(enemy, 30)
			_check(_hero.attacks.is_empty() and not enemy.has_meta(AshBurster.SELF_BURST), "no burst follows: " + label)
			enemy.free()
	# A cancelled fuse starts again from nothing.
	var again := _lit()
	_tick(again, 30)
	again.receiver.apply_damage(LIGHT)
	_tick(again)
	_check(_until(again, AshGrunt.State.WINDUP) and again.attacks_started == 2 and again._timer == 0.0, "relights with a full fuse")
	again.free()

## The route's lesson switch: a light hit anywhere in the first fuse does not snuff it; heavy does.
func _test_first_fuse_forced() -> void:
	var enemy := _fresh()
	enemy.first_attack_forced = true
	_until(enemy, AshGrunt.State.WINDUP)
	enemy.receiver.apply_damage(LIGHT)
	_tick(enemy)
	_check(enemy.state == AshGrunt.State.WINDUP and enemy.receiver.health == 30.0, "early light hit: damaged but still burning")
	_burn_out(enemy)
	_check(_hero.attacks.size() == 1 and not enemy.first_attack_forced, "and it bursts")
	enemy.free()
	enemy = _fresh()
	enemy.first_attack_forced = true
	_until(enemy, AshGrunt.State.WINDUP)
	enemy.receiver.apply_damage(HEAVY)
	_tick(enemy)
	_check(enemy.state == AshGrunt.State.HITSTUN, "heavy still snuffs the first fuse")
	enemy.reset_for_reuse()
	_check(not enemy.first_attack_forced, "reuse clears it")
	enemy.free()

## Early in the fuse any hit cancels it; in the last armor_seconds a light hit no longer does.
func _test_armored_end_of_fuse() -> void:
	var armor := roundi(Tuning.armor_seconds / DT)
	var enemy := _lit()
	_burn_to(enemy, armor - 4)
	enemy.receiver.apply_damage(LIGHT)
	_tick(enemy)
	_check(enemy.state == AshGrunt.State.WINDUP and _director.has_token(enemy) and enemy.receiver.health == 30.0,
		"late light hit: damaged but still burning")
	_burn_out(enemy)
	_check(_hero.attacks.size() == 1 and enemy.is_dead(), "and it still bursts")
	enemy.free()
	enemy = _lit()
	_burn_to(enemy, armor + 4)
	enemy.receiver.apply_damage(LIGHT)
	_tick(enemy)
	_check(enemy.state == AshGrunt.State.HITSTUN, "just before the armored stretch a light hit still cancels")
	enemy.free()
	for hit: Dictionary in [HEAVY, {"damage": 999.0, "style_event": "light_1"}]:
		enemy = _lit()
		_burn_to(enemy, 4)
		enemy.receiver.apply_damage(hit)
		_tick(enemy, 30)
		_check(_hero.attacks.is_empty() and _director.attacker_count() == 0, "late %s hit (%.0f) cancels" % [hit["style_event"], hit["damage"]])
		enemy.free()

func _test_outcomes() -> void:
	for outcome: String in ["guard", "dodge", "invulnerable"]:
		var enemy := _lit()
		_hero.outcome = outcome
		_burn_out(enemy)
		_check(enemy.is_dead() and enemy.has_meta(AshBurster.SELF_BURST) and _hero.attacks.size() == 1 and enemy.attacks_landed == 0,
			"%s: spent after one burst" % outcome)
		enemy.free()
	var enemy := _lit()
	_hero.outcome = "perfect_guard"
	_burn_out(enemy)
	_check(enemy.state == AshGrunt.State.STAGGER and not enemy.is_dead() and _director.attacker_count() == 0
		and not enemy.has_meta(AshBurster.SELF_BURST), "Perfect Guard snuffs the burst and staggers it")
	_check(enemy.alive and enemy.receiver.is_alive(),
		"it stays a live target for the deflect")
	_tick(enemy, roundi(Tuning.perfect_guard_stagger / DT) + 2)
	_check(enemy.state != AshGrunt.State.STAGGER and _hero.attacks.size() == 1, "recovers without a second blow")
	enemy.free()
	enemy = _lit()
	_burn_to(enemy, 6)
	var result := enemy.receive_issen("true", {"damage": 999.0})
	_tick(enemy, 30)
	_check(result["killed"] and _hero.attacks.is_empty() and not enemy.has_meta(AshBurster.SELF_BURST), "a lethal Issen stops the burst")
	enemy.free()

	# An Issen still travelling when the fuse ends gets a short window to land; without it the husk burns up.
	enemy = _lit()
	_hero.outcome = "invulnerable"
	_hero.label = "issen"
	_burn_out(enemy)
	_check(not enemy.is_dead() and not enemy.get_threat()["threatening"], "a burst into a travelling Issen waits for it")
	_tick(enemy, 11)
	_check(enemy.receive_issen("true", {"damage": 999.0})["killed"] and not enemy.has_meta(AshBurster.SELF_BURST), "the landing Issen takes the kill")
	enemy.free()
	enemy = _lit()
	_hero.outcome = "invulnerable"
	_hero.label = "issen"
	_burn_out(enemy)
	_tick(enemy, roundi(Tuning.issen_grace_seconds / DT) + 2)
	_check(enemy.is_dead() and enemy.has_meta(AshBurster.SELF_BURST) and _hero.attacks.size() == 1, "an Issen that never lands: it burns up anyway")
	enemy.free()

## Chill slows the fuse, and the reported time to the burst stretches with it.
func _test_chill() -> void:
	var enemy := _lit()
	enemy.status.external_slows["test"] = 0.5
	var promised := float(enemy.get_threat()["seconds_to_strike"])
	var ticks := 0
	while enemy.state == AshGrunt.State.WINDUP and ticks < 400:
		_tick(enemy)
		ticks += 1
	_check(absf(ticks * DT - promised) <= 2.0 * DT, "slowed: the threat's time is the real time (%.2f vs %.2f)" % [promised, ticks * DT])
	enemy.status.external_slows.clear()
	enemy.free()

func _test_pool() -> void:
	_reset_probe()
	var pool := AshEnemyPool.new(_world)
	var enemy: AshBurster = pool.acquire(SCENE)
	enemy.set_physics_process(false)
	enemy.unpark(Vector3(0, 0, -5))
	enemy.setup(_hero, _director, 7, 11.0)
	_check(enemy.receiver.health == 35.0, "pooled burster has its own health")
	_until(enemy, AshGrunt.State.WINDUP)
	_burn_out(enemy)
	_tick(enemy, roundi(enemy.tuning.death_seconds / DT) + 3)
	_check(not enemy.visible and pool.free_count(SCENE) == 1, "a burst body returns to the pool")
	var again: AshBurster = pool.acquire(SCENE)
	_check(again == enemy, "the pool reuses the body")
	again.set_physics_process(false)
	again.unpark(Vector3(0, 0, -5))
	again.setup(_hero, _director, 8, 11.0)
	_check_clean(again, "after a burst")
	# Parked while the fuse burns (arena despawn).
	_reset_probe()
	_until(again, AshGrunt.State.WINDUP)
	_tick(again, 60)
	again.park()
	_check(_director.attacker_count() == 0, "park frees the token")
	again.reset_for_reuse()
	again.unpark(Vector3(0, 0, -5))
	again.setup(_hero, _director, 9, 11.0)
	_check_clean(again, "after a mid-fuse park")
	_hero.attacks.clear()
	_director.reset()
	_until(again, AshGrunt.State.WINDUP)
	var ring: Node3D = again.get_node("BlastRing")
	_check(ring.visible and not bool(ring.cue) and float(ring.progress) == 0.0, "the reused circle starts from zero")
	_burn_out(again)
	_check(_hero.attacks.size() == 1, "the reused body bursts again")
	again.free()

func _check_clean(enemy: AshBurster, label: String) -> void:
	var ring: Node3D = enemy.get_node("BlastRing")
	var material := enemy.model.body_materials[0]["mat"] as ShaderMaterial
	_check(enemy.state == AshGrunt.State.APPROACH and enemy.alive and enemy.receiver.health == 35.0 and enemy._timer == 0.0
		and not enemy._has_token and not enemy._cue_played and enemy.attacks_started == 0
		and not enemy.has_meta(AshBurster.SELF_BURST), "clean state " + label)
	_check(not ring.visible and float(ring.progress) == 0.0 and not enemy.telegraph.visible, "no circle or mark " + label)
	_check(float(material.get_shader_parameter(&"hit_energy")) == 0.0
		and float(material.get_shader_parameter(&"dissolve")) == 0.0, "no glow or dissolve " + label)

func _trace() -> Array:
	var enemy := _fresh()
	var rows: Array = []
	for i in 400:
		_hero.motor.position = Vector3(sin(i * 0.02) * 1.5, 0, cos(i * 0.013) - 1.0)
		_tick(enemy)
		rows.append([enemy.state, enemy.global_position, enemy.rotation.y, _hero.attacks.size()])
	enemy.free()
	return rows

func _test_determinism() -> void:
	var first := _trace()
	var second := _trace()
	_check(first == second and first[-1][0] == AshGrunt.State.DEAD, "same inputs give the same tick-by-tick result")

func _test_wall() -> void:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(8, 3, 0.2)
	wall.add_child(shape)
	_world.add_child(wall)
	wall.position = Vector3(0, 1.0, -50)
	await _frames(2)
	var enemy := _lit()
	var mid := (enemy.global_position + _hero.motor.position) * 0.5
	wall.position = Vector3(mid.x, 1.0, mid.z)
	await _frames(2)
	_check(not enemy.get_threat()["threatening"], "no threat through a wall")
	_burn_out(enemy)
	_check(_hero.attacks.is_empty() and enemy.is_dead(), "no hit through a wall")
	enemy.free()
	enemy = _fresh(Vector3(0, 0, mid.z - 0.5))
	_hero.motor.position = Vector3(0, 0, mid.z + 0.5)
	enemy.speed_mult = 0.0 # this arena has no solid walls for a body, only for sight
	_tick(enemy, 400)
	_check(enemy.attacks_started == 0 and _director.attacker_count() <= 1, "never lights a fuse through a wall")
	enemy.free()
	wall.free()

# ---- real player ------------------------------------------------------------

func _test_real_player() -> void:
	IsolatedUserConfig.begin("burster")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 5
	var arena: Node = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	await _frames(60)
	_clear_arena(arena)
	arena.runner = null
	arena._wave_timer = 0.0
	var player: Node3D = arena.player
	input_target = player
	var results: Array[String] = []
	var issen: Array[String] = []
	player.damaged.connect(func(r: Dictionary) -> void:
		if String(r.get("attack", "")) == "burster_burst":
			results.append(String(r["outcome"])))
	player.issen_performed.connect(func(kind: String, _t: Node) -> void: issen.append(kind))
	# [name, action, ticks before the burst, held, expected outcomes]
	var trials: Array = [
		["stand", &"", 0, false, ["hit"]],
		["guard", &"guard", 40, true, ["guard"]],
		["perfect guard", &"guard", 4, true, ["perfect_guard"]],
		["dodge", &"dodge", 13, false, ["dodge"]],
		["leave the circle", &"leave", 30, false, []],
		["true issen", &"dodge", 9, false, ["invulnerable"]], # the fuse ends mid-cut
	]
	for trial: Array in trials:
		results.clear()
		issen.clear()
		var enemy := await _real_burster(arena, player)
		var action: StringName = trial[1]
		var pressed := false
		var lit := false
		var before := 0.0
		for i in 600:
			await physics_frame
			if not is_instance_valid(enemy):
				break
			if enemy.state == AshGrunt.State.WINDUP:
				if not lit:
					lit = true
					before = player.health
				if not pressed and action != &"" and enemy._fuse_left() * 60.0 <= float(trial[2]) + 0.001:
					pressed = true
					if action == &"leave":
						player.motor.global_position += Vector3(Tuning.blast_radius + 1.0, 0, 0)
					else:
						_press(action, true)
						if not trial[3]:
							_press(action, false)
			elif lit:
				break
		for i in 20:
			await physics_frame
		if trial[3]:
			_press(action, false)
		_check(lit, "real %s: the fuse lit" % trial[0])
		_check(results == Array(trial[4], TYPE_STRING, &"", null), "real %s: outcomes %s" % [trial[0], str(results)])
		match String(trial[0]):
			"stand":
				_check(player.health < before and not arena.grunts.has(enemy), "real stand: hurt, and the burster left the roster")
			"perfect guard":
				_check(not enemy.is_dead() and enemy.receiver.health == 35.0 and player.health == before, "real perfect guard: no damage, it survives")
			"leave the circle":
				_check(player.health == before and enemy.is_dead() and issen.is_empty(), "real leave: untouched, it died alone")
			"true issen":
				_check(issen == ["true"] and enemy.is_dead() and player.health == before and not enemy.has_meta(AshBurster.SELF_BURST),
					"real True Issen kills it before the burst (%s)" % str(issen))
		Engine.time_scale = 1.0
		for i in 120:
			await physics_frame
	Engine.time_scale = 1.0
	arena.queue_free()
	await _frames(5)
	PlaytestSession.fixed_seed = -1
	IsolatedUserConfig.end()

func _clear_arena(arena: Node) -> void:
	for other: Node in arena.grunts.duplicate():
		arena.director.unregister(other)
		arena.despawn_enemy(other)

func _press(action: StringName, pressed: bool) -> void:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			_key((e as InputEventKey).physical_keycode, pressed)
			return
		if e is InputEventMouseButton:
			var event := e.duplicate() as InputEventMouseButton
			event.pressed = pressed
			input_target.collector.accept_input_event(event)
			return

## A lone burster just in front of a healed, settled player in the middle of the arena.
func _real_burster(arena: Node, player: Node3D) -> AshBurster:
	Engine.time_scale = 1.0
	_clear_arena(arena)
	player.reset_player()
	for i in 60:
		await physics_frame
	player.motor.global_position = Vector3(0, player.motor.global_position.y, 0)
	for i in 30:
		await physics_frame
	return arena._spawn_grunt(SCENE, Vector3(0, 0, -1.5))
