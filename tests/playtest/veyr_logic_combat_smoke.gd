extends SmokeBase

const ShieldScene := preload("res://game/campaign/veyr/logic/shield.tscn")
const HeavyScene := preload("res://game/campaign/veyr/logic/heavy.tscn")
const BossScene := preload("res://game/campaign/veyr/logic/boss.tscn")
const Hazard := preload("res://game/campaign/veyr/logic/hammer_hazard.gd")
const Tuning := preload("res://game/campaign/veyr/logic/combat_tuning.tres")
const TEST_TICK := 1.0 / 60.0
const HIT: Dictionary = {"damage": 10.0, "style_event": "light_1"}

class ProbePlayer extends Node3D:
	var motor: Node3D
	var attacks: Array[Dictionary] = []

	func _ready() -> void:
		motor = Node3D.new()
		motor.name = "Motor"
		add_child(motor)

	func receive_enemy_attack(attack: Dictionary) -> String:
		attacks.append(attack)
		return "hit"

var _hero: ProbePlayer
var _first_bashes: int = 0
var _demos_finished: int = 0

func _run() -> void:
	_hero = ProbePlayer.new()
	root.add_child(_hero)
	_test_shield()
	await _test_shield_hitstop()
	await _test_shield_carry()
	_test_body_recoil()
	_test_heavy()
	_test_boss()
	_test_hazard()
	await _frames(20)
	_finish("VEYR_LOGIC_COMBAT")

func _test_shield() -> void:
	var shield: AshElite = _make_enemy(ShieldScene, 1)
	_hero.motor.position = Vector3(0, 0.9, -2)
	var before: float = shield.receiver.health
	var hit: Dictionary = shield.receiver.apply_damage(HIT)
	_check(hit.get("shield_blocked", false) and shield.receiver.health == before, "raised shield absorbs a frontal contact")
	shield.receiver.drain_reactions(shield._on_hit)
	_hero.motor.position.z = 2.0
	hit = shield.receiver.apply_damage(HIT)
	_check(hit["damage"] == 10.0 and shield.receiver.health == before - 10.0, "back hit bypasses the raised shield")
	shield.receiver.reset_health()
	shield.connect("opening_bash_resolved", func() -> void: _first_bashes += 1)
	_hero.motor.position.z = -2.5
	shield.state = AshGrunt.State.CLOSE
	shield._close(TEST_TICK, Vector3.FORWARD, 2.5)
	_check(shield.state == AshGrunt.State.WINDUP and shield.get_threat()["threatening"], "shield uses a readable bash windup")
	_hero.motor.position = Vector3(1.5, 0.9, -2.5)
	var before_heading: Vector3 = -shield.global_transform.basis.z
	_step(shield, 74)
	_check(_hero.attacks.is_empty(), "stepping outside the locked lane avoids the bash")
	_check(before_heading.is_equal_approx(-shield.global_transform.basis.z), "shield does not track after bash windup starts")
	_check(_first_bashes == 1 and shield.state == AshGrunt.State.RECOVERY, "opening bash releases the escort after the charge")
	var current_front: Vector3 = shield.position - shield.global_transform.basis.z * 2.0
	_hero.motor.position = current_front + Vector3.UP * 0.9
	hit = shield.receiver.apply_damage(HIT)
	_check(hit["damage"] == 10.0 and not bool(shield.call("shield_raised")), "a frontal recovery hit lands while shield is lowered")
	shield.reset_for_reuse()
	shield.position = Vector3.ZERO
	_hero.motor.position = Vector3(0.0, 0.9, -2.5)
	shield.state = AshGrunt.State.CLOSE
	shield._close(TEST_TICK, Vector3.FORWARD, 2.5)
	_step(shield, 74)
	_check(_hero.attacks.size() == 1 and _hero.attacks[0]["damage"] == Tuning.shield_bash_damage, "locked bash can hit a player who remains in its lane")
	_check(_first_bashes == 2, "a pooled shield rearms the opening encounter signal")
	_hero.attacks.clear()
	shield.free()

func _test_shield_hitstop() -> void:
	var shield: AshElite = _make_enemy(ShieldScene, 6)
	var hitbox := MeleeHitbox.new()
	hitbox.attacker_receiver_id = 99
	hitbox.attacker_team = 1
	root.add_child(hitbox)
	var action := CombatAction.new()
	action.hit_windows = [Vector2(0.0, 0.1)]
	action.payload = {"damage": 10.0, "style_event": "light_1", "hitstop_seconds": 0.12,
		"hitstun_seconds": 0.45, "poise_damage": 100.0}
	_hero.motor.position = Vector3(0, 1.2, -1.2)
	shield.state = AshGrunt.State.CLOSE
	shield._close(TEST_TICK, Vector3.FORWARD, 1.2)
	var health: float = shield.receiver.health
	var timer: float = shield._timer
	await _frames(2)
	var events: Array[Dictionary] = hitbox.step_hit(action, {"instance_id": 1, "elapsed_seconds": TEST_TICK},
		_hero.motor.global_position, Vector3.BACK)
	_check(events.size() == 1 and events[0].get("shield_blocked", false) and shield.receiver.health == health,
		"real frontal melee contact registers a block with zero damage")
	for remaining: int in [2, 1]:
		await physics_frame
		_step(shield, 1)
		_check(hitbox.feedback_remaining_ticks() == remaining and shield.receiver.feedback_remaining_ticks() == remaining
			and shield._timer == timer, "shield impact holds both clocks for %d remaining ticks" % remaining)
	await physics_frame
	_step(shield, 1)
	_check(not hitbox.is_feedback_held() and not shield.receiver.is_feedback_held() and shield._timer > timer
		and shield.state == AshGrunt.State.WINDUP and shield.posture == 0.0 and shield.receiver.health == health,
		"both clocks resume after two ticks and the shield keeps its windup without flinching")
	for seconds: float in [TEST_TICK, 0.0, -TEST_TICK, INF, NAN]:
		var hit: Dictionary = shield.receiver.apply_damage({"damage": 10.0, "hitstop_seconds": seconds})
		var expected: float = TEST_TICK if seconds == TEST_TICK else 0.0
		_check(is_equal_approx(float(hit.get("hitstop_seconds", 0.0)), expected),
			"frontal block preserves short or absent hitstop for %s seconds" % seconds)
	_check(not shield.receiver.apply_damage(HIT).has("hitstop_seconds"), "a missing hitstop field stays absent on block")
	_hero.motor.position.z = 1.2
	events = hitbox.step_hit(action, {"instance_id": 2, "elapsed_seconds": TEST_TICK},
		_hero.motor.global_position, Vector3.FORWARD)
	_check(events.size() == 1 and events[0]["hitstop_seconds"] == 0.12 and shield.receiver.health == health - 10.0,
		"a rear melee hit retains full hitstop and normal damage")
	hitbox.free()
	shield.free()

## Presentation: the shield rides the off hand in every state, covers the front while it guards, and the body
## never needs more than three draws for it.
func _test_shield_carry() -> void:
	var shield: AshElite = _make_enemy(ShieldScene, 5)
	var model: AshEnemyModel = shield.model
	var plate := shield.get_node("Body/WeirShieldPlate") as MeshInstance3D
	var hand := BoneAttachment3D.new()
	hand.bone_name = "hand_l"
	model.skeleton.add_child(hand)
	_check(plate.get_child_count() == 2, "the shield is three meshes: field, bronze and boss")
	for row: Array in [["guard", AshGrunt.State.APPROACH], ["bash windup", AshGrunt.State.WINDUP], ["bash", AshGrunt.State.ACTIVE],
			["recovery", AshGrunt.State.RECOVERY], ["stagger", AshGrunt.State.STAGGER], ["airborne", AshGrunt.State.AIRBORNE], ["death", AshGrunt.State.DEAD]]:
		shield.state = row[1]
		shield._windup_len = 1.0
		shield._timer = 0.8
		await _frames(90)
		var grip: Vector3 = plate.global_transform * (shield.get("GRIP") if shield.get("GRIP") != null else Vector3.ZERO)
		var gap: float = grip.distance_to(hand.global_position)
		_check(gap < 0.12, "shield is in the off hand through %s (%.2f m)" % [row[0], gap])
		var front: float = plate.global_transform.basis.z.normalized().dot(shield.global_transform.basis.z)
		if shield.shield_raised():
			_check(front > 0.99 and (shield.to_local(plate.global_position)).z < -0.55, "shield faces where the body guards through %s" % row[0])
		else:
			_check(front < 0.8, "the front is visibly open through %s" % row[0])
	shield.reset_for_reuse()
	await _frames(2)
	_check(shield.to_local(plate.global_position).distance_to(Vector3(0.0, 1.3, -0.72)) < 0.15, "a pooled shield is raised again")
	shield.free()

func _test_body_recoil() -> void:
	for scene: PackedScene in [ShieldScene, HeavyScene, BossScene]:
		var enemy: AshElite = _make_enemy(scene, 7)
		var label: String = scene.resource_path.get_file()
		var body: Node3D = enemy.get_node("Body")
		var visible_rig: Node3D = enemy.model.visual
		var rest: Transform3D = visible_rig.global_transform
		var hurt: Transform3D = enemy.hurtbox.global_transform
		_hero.motor.position = Vector3(0, 0.9, -2)
		if scene == ShieldScene:
			_react_to_hit(enemy, "heavy_finish")
			_check(visible_rig.global_transform.is_equal_approx(rest), "blocked heavy leaves the visible shield rig at rest")
		_hero.motor.position.z = 2.0
		_react_to_hit(enemy, EnemyStatus.BURN_STYLE)
		_check(visible_rig.global_transform.is_equal_approx(rest), label + ": burn damage leaves the rig at rest")
		_react_to_hit(enemy, "light_1")
		var light: float = body.rotation.length()
		_check(light > 0.03 and visible_rig.global_position.distance_to(rest.origin) > 0.05,
			label + ": light contact tilts and moves the visible rig")
		_react_to_hit(enemy, "heavy_finish")
		var heavy: float = body.rotation.length()
		_check(heavy > light * 1.5, label + ": heavy recoil is visibly stronger")
		var held_pose: Transform3D = visible_rig.global_transform
		enemy.receiver.request_feedback(3 * TEST_TICK, Engine.get_physics_frames() - 1)
		_step(enemy.receiver, 1)
		_check(visible_rig.global_transform.is_equal_approx(held_pose), label + ": hitstop preserves the recoil pose")
		enemy.receiver.local_hitstop.reset()
		_react_to_hit(enemy, "light_1", AshElite.MAX_POSTURE)
		var broken: float = body.rotation.length()
		_check(enemy.state == AshGrunt.State.STAGGER and broken > heavy * 1.5
			and enemy.hurtbox.global_transform.is_equal_approx(hurt), label + ": fresh armor break has the strongest kick without moving the hurtbox")
		_step(enemy.receiver, 18)
		_check(visible_rig.global_transform.is_equal_approx(rest), label + ": recoil returns to the exact rig rest pose")
		_react_to_hit(enemy, "light_1")
		_check(is_equal_approx(body.rotation.length(), light), label + ": a later hit in STAGGER uses normal recoil")
		enemy.reset_for_reuse()
		_check(visible_rig.global_transform.is_equal_approx(rest), label + ": pool reset clears an active kick")
		_react_to_hit(enemy, "heavy_finish")
		enemy.receiver.apply_damage({"damage": 9999.0, "style_event": "light_1"})
		enemy.receiver.drain_reactions(enemy._on_hit)
		_check(enemy.is_dead() and visible_rig.global_transform.is_equal_approx(rest), label + ": death clears an active kick")
		enemy.free()

func _react_to_hit(enemy: AshElite, style: String, posture_gain: float = 0.0) -> void:
	enemy.receiver.apply_damage({"damage": 1.0, "style_event": style, "posture_gain": posture_gain})
	enemy.receiver.drain_reactions(enemy._on_hit)

func _test_heavy() -> void:
	var heavy: AshElite = _make_enemy(HeavyScene, 2)
	_hero.motor.position = Vector3(0, 0.9, -2.5)
	heavy.state = AshGrunt.State.CLOSE
	heavy._close(TEST_TICK, Vector3.FORWARD, 2.5)
	var arc: Node3D = heavy.get_node("HammerFan")
	_check(arc.get_child_count() == 0 and heavy.get_threat()["unblockable"], "heavy winds up an unblockable slam without drawing the fan")
	_check(not bool(arc.call("contains", Vector3(-0.8, 0.9, -2.5))), "the teaching fan leaves a dodge gap on camera left")
	_check(bool(arc.call("contains", Vector3(0.8, 0.9, -2.5))), "the opposite side matches the hazardous fan")
	_hero.motor.position = Vector3(-0.8, 0.9, -2.5)
	_step(heavy, 75)
	_check(_hero.attacks.is_empty() and heavy.state == AshGrunt.State.RECOVERY, "ordinary sidestep avoids the heavy and gives a punish")
	var hit: Dictionary = heavy.receiver.apply_damage(HIT)
	_check(is_equal_approx(hit["damage"], 14.0), "the heavy's exposed chest takes additional damage")
	_check(not heavy.is_in_group("campaign_boss"), "the heavy has no Varkhan identity")
	heavy.free()

func _test_boss() -> void:
	var boss: AshElite = _make_enemy(BossScene, 3)
	_check(boss.get_meta("campaign_boss_id", "") == &"varkhan", "boss retains campaign identity")
	_hero.motor.position = Vector3(0, 0.9, -1.9)
	boss._kind = "veyr_slam"
	boss._close(TEST_TICK, Vector3.FORWARD, 1.9)
	var arc: Node3D = boss.get_node("BladeFan")
	var embers: MeshInstance3D = arc.get_node("ForgeEmbers")
	_check(boss.get_state_label() == "blade_slam" and arc.visible, "Varkhan winds up the directed slam")
	_check(not embers.visible, "the forge contact has no embers during the tell")
	var left: Vector3 = Vector3(-1.0, 0.9, -1.9)
	var right: Vector3 = Vector3(1.0, 0.9, -1.9)
	_check(not bool(arc.call("contains", left)) and bool(arc.call("contains", right)), "first Varkhan fan leaves the camera-left gap")
	_hero.motor.position = left
	var impact_ticks: int = ceili(boss._windup_len / TEST_TICK) + 1
	_step(boss, impact_ticks)
	_check(embers.is_visible_in_tree() and embers.mesh.get_surface_count() == 1
		and (embers.global_position - arc.global_position).is_equal_approx(Vector3.FORWARD * 1.35),
		"the committed blade slam draws one local ember spray at the locked floor contact")
	_step(boss, 12)
	_check(_hero.attacks.is_empty() and boss.state == AshGrunt.State.RECOVERY, "Varkhan's blade pins after a missed slam")
	_check(not embers.is_visible_in_tree(), "the forge embers do not linger into the punish window")
	var hit: Dictionary = boss.receiver.apply_damage(HIT)
	_check(is_equal_approx(hit["damage"], 14.0), "Varkhan's pin exposes the chest")
	_hero.motor.position = Vector3(0, 0.9, -1.9)
	boss._end_attack()
	boss._begin_windup("sweep")
	_check(boss.get_state_label() == "sweep", "sweep remains one of the boss attacks")
	boss._apply_visuals()
	_check(boss.get_node_or_null("BellSweepBoundary") == null, "Varkhan sweeps without a boundary overlay")
	boss._end_attack()
	boss._begin_windup("combo")
	_check(boss.get_state_label() == "windup", "regular blade combo remains available")
	boss._end_attack()
	boss._begin_windup("veyr_slam")
	_check(bool(arc.call("contains", left)) and not bool(arc.call("contains", right)), "second directed slam mirrors the gap")
	boss._end_attack()
	boss._pick_kind(6.0)
	_check(boss._kind == "lunge", "Varkhan's existing rush remains available at range")
	boss.free()
	_test_boss_rhythm()

## One seeded fight's choices: the attack, its windup, its gap, and whether a combo was chased by a sweep.
func _boss_script(seed_value: int) -> Array:
	PlaytestSession.fixed_seed = seed_value
	var boss: AshElite = _make_enemy(BossScene, 3)
	var rolls: Array = []
	for i: int in 40:
		boss._pick_kind(1.9)
		boss._begin_windup(boss._kind)
		var roll: Array = [boss.last_kind, snappedf(boss._windup_len, 0.001), snappedf(boss._recovery_len(), 0.001), false]
		if boss.last_kind == "combo":
			boss._combo_idx = AshElite.COMBO_HITS
			boss._finish_active()
			roll[3] = boss.state == AshGrunt.State.WINDUP and boss.last_kind == "sweep"
			if roll[3]:
				roll.append(snappedf(boss._windup_len, 0.001))
		boss._end_attack()
		rolls.append(roll)
	boss.free()
	PlaytestSession.fixed_seed = -1
	return rolls

func _test_boss_rhythm() -> void:
	var first: Array = _boss_script(27)
	_check(first == _boss_script(27), "the same seed replays Varkhan's choices and timing")
	_check(first != _boss_script(28), "another seed fights differently")
	var slam_windups: Dictionary = {}
	var combos: Dictionary = {}
	var shortest: float = INF
	var openers: Dictionary = {}
	for seed_value: int in 12:
		var rolls: Array = _boss_script(seed_value)
		openers[rolls[0][0]] = true
		for roll: Array in rolls:
			shortest = minf(shortest, float(roll[1]) if roll.size() < 5 else minf(roll[1], roll[4]))
			if roll[0] == "veyr_slam":
				slam_windups[roll[1] >= Tuning.boss_windup + Tuning.varkhan_delay_min_ticks / 60.0] = true
			if roll[0] == "combo":
				combos[roll[3]] = true
	_check(openers.size() == 3, "no fixed opening: slam, sweep or combo")
	_check(slam_windups.size() == 2, "some slams hang before they fall, some do not")
	_check(combos.size() == 2, "a sweep only sometimes chases the third cut")
	_check(shortest >= 0.35, "no Varkhan windup is shorter than 0.35 s (shortest %.2f)" % shortest)

func _test_hazard() -> void:
	var hazard: Hazard = Hazard.new()
	root.add_child(hazard)
	hazard.configure(_hero, Vector3(0, 2.0, 0), Vector2(2.0, 6.0))
	hazard.demo_finished.connect(func() -> void: _demos_finished += 1)
	_hero.motor.position = Vector3(0, 2.9, 0)
	hazard.start_demo()
	hazard.set_physics_process(false)
	_step(hazard, Tuning.demo_warning_ticks - 1)
	_check(not hazard.is_hot(), "hammer displays its full warning before the hot stroke")
	_step(hazard, 1)
	_check(hazard.is_hot(), "demo lights up the channel")
	_step(hazard, Tuning.demo_hot_ticks + Tuning.demo_cooldown_ticks)
	_check(_hero.attacks.is_empty() and _demos_finished == 1 and not hazard.is_hot(), "demo finishes its cycle without dealing damage")
	hazard.start_live()
	hazard.set_physics_process(false)
	_hero.motor.position.x = 1.2
	_step(hazard, Tuning.live_warning_ticks + 2)
	_check(_hero.attacks.is_empty(), "safe space beside channel remains traversable while hot")
	_hero.motor.position = Vector3(0, 4.0, 0)
	_step(hazard, 2)
	_check(_hero.attacks.is_empty(), "forge does not hit a separate floor")
	_hero.motor.position = Vector3(0, 2.9, 0)
	_step(hazard, 6)
	_check(_hero.attacks.size() == 1 and _hero.attacks[0]["unblockable"], "live channel deals one normally dodgeable attack per stroke")
	hazard.stop()
	_check(not hazard.is_hot() and not hazard.get_node("HammerStrikeChannel").visible, "stopping machine clears live hazard immediately")
	hazard.free()

func _make_enemy(scene: PackedScene, id: int) -> AshElite:
	var enemy: AshElite = scene.instantiate() as AshElite
	root.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.setup(_hero, null, id, 0.0)
	enemy.reset_for_reuse()
	return enemy

func _step(node: Node, ticks: int) -> void:
	for i: int in ticks:
		node.call("_physics_process", TEST_TICK)
