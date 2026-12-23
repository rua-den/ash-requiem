extends SceneTree

# Ashen Longbow: registry/loadout/switch, ballistic arrow arc, single hit per arrow, charged pierce,
# despawn without leaks, dash backstep, air volley, close-range bash.
#   godot --headless --path . --script res://tests/playtest/bow_smoke.gd

const GRUNT := preload("res://game/enemy/grunt.tscn")
const KEY_J := 74
const KEY_K := 75
const CONFIG := "user://bow_smoke.cfg"

var _failures: Array[String] = []
var _checks := 0
var _player: Node3D
var _holder: Node3D
var _tuning: BowTuning

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _frames(count: int) -> void:
	for i in count:
		if _player != null and is_instance_valid(_player):
			_player.set("_invuln_left", 100000)
		await physics_frame

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)

func _make_floor() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(0, -0.5, 0)
	root.add_child(body)

func _grunt(pos: Vector3, sid: int) -> AshGrunt:
	var g: AshGrunt = GRUNT.instantiate()
	_holder.add_child(g)
	g.global_position = pos
	g.setup(_player, null, sid, 40.0)
	g.set_physics_process(false)
	g.receiver.max_health = 1000.0
	g.receiver.reset_health()
	return g

func _arrows() -> Array:
	return get_nodes_in_group(BowArrow.GROUP)

func _fresh() -> void:
	if _holder != null and is_instance_valid(_holder):
		_holder.queue_free()
	if _player != null and is_instance_valid(_player):
		_player.queue_free()
	await process_frame
	for arrow in _arrows():
		arrow.queue_free()
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	_check(_player.set_loadout(WeaponRegistry.build_loadout([&"katana", &"bow"])), "set_loadout [katana, bow]")
	await _frames(8)
	_player.motor.global_position = Vector3(0, 0.9, 0)
	_player.motor.velocity = Vector3.ZERO
	_player.motor.facing = Vector3.FORWARD
	_tap(KEY_TAB)
	await _frames(6)
	_holder = Node3D.new()
	root.add_child(_holder)
	_player.set_target_candidates([])

func _shooter() -> BowShooter:
	return (_player.get_node("Motor/ArmRig/Forearm/Sword/BowRig") as BowRig).shooter

func _run() -> void:
	WeaponRegistry.config_path = CONFIG
	DirAccess.remove_absolute(CONFIG)
	_make_floor()
	_tuning = BowTuning.shared()
	_static_checks()
	_arc_and_despawn()
	await _frames(1)
	await _fresh()
	await _switch_checks()
	await _light_hit_once()
	await _charged_pierce()
	await _leak_check()
	await _dash_backstep()
	await _air_volley()
	await _broken_elite_spread()
	await _bash()
	await _near_wall()
	await _bash_cover_and_height()
	await _bash_ties()
	DirAccess.remove_absolute(CONFIG)
	print("BOW_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

# ---- data, registry, loadout ------------------------------------------------------------------

func _static_checks() -> void:
	_check(WeaponRegistry.owned_ids().has(&"bow") and WeaponRegistry.available_ids().has(&"bow"), "bow is owned and available")
	var def := WeaponRegistry.get_def(&"bow")
	_check(def != null and def.display_name == "Jupiter", "bow def loads")
	_check(def.validate().is_empty(), "def.validate() clean %s" % str(def.validate()))
	_check(CombatActionValidator.new().validate(def.actions, def.animation_library).is_empty(), "actions pass CombatActionValidator")
	_check(def.charge_release_ids.size() == 3 and def.charge_level_ticks.size() == 3, "three charge levels")
	for action in def.actions:
		if action.tags.has(&"charge"):
			continue
		if action.action_id.begins_with("bow_") or action.action_id == &"air_light_1":
			_check(_tuning.shot_for(action.action_id) != null, "%s has a shot spec" % action.action_id)
	_check(_tuning.shot_for(&"bow_heavy_3").pierce == 2 and _tuning.shot_for(&"bow_heavy_1").pierce == 1, "only full charge pierces (2)")
	_check(_tuning.shot_for(&"air_light_1").arrows == 3 and _tuning.shot_for(&"air_light_1").pitch_deg < 0.0, "air shot is a 3-arrow downward volley")
	_check(_tuning.shot_for(&"bow_heavy_3").speed_mps > _tuning.shot_for(&"bow_heavy_1").speed_mps and _tuning.shot_for(&"bow_heavy_3").gravity_mps2 < _tuning.shot_for(&"bow_heavy_1").gravity_mps2, "heavier charge is faster and flatter")
	var loadout := WeaponRegistry.build_loadout([&"katana", &"bow"])
	_check(loadout.is_valid() and loadout.slots[1].id == &"bow", "katana+bow is a valid loadout")
	_check(WeaponRegistry.save_loadout([&"bow", &"gauntlets"]) and WeaponRegistry.load_loadout().slots[0].id == &"bow", "bow persists in a saved loadout")
	var pitch := BowShooter.solve_pitch(8.0, 0.0, 26.0, 12.0, deg_to_rad(25.0))
	_check(pitch > 0.0 and pitch < deg_to_rad(5.0), "aim solve is a low arc at 8 m (%.1f deg)" % rad_to_deg(pitch))

# ---- ballistics ---------------------------------------------------------------------------------

func _arc_and_despawn() -> void:
	var spec := _tuning.shot_for(&"bow_light")
	var holder := Node3D.new()
	root.add_child(holder)
	var dir := Vector3(0, sin(deg_to_rad(30.0)), -cos(deg_to_rad(30.0)))
	var arrow := BowArrow.spawn(holder, Vector3(0, 1.2, 0), dir * spec.speed_mps, spec, {&"damage": 1.0}, 1, 1, 7)
	arrow.set_physics_process(false)
	var ys: Array[float] = [arrow.global_position.y]
	var steps := 0
	while arrow.state == BowArrow.State.FLYING and steps < 400:
		arrow.step()
		steps += 1
		ys.append(arrow.global_position.y)
	var apex := 0
	for i in ys.size():
		if ys[i] > ys[apex]:
			apex = i
	var rising := true
	for i in range(1, apex + 1):
		rising = rising and ys[i] > ys[i - 1]
	var falling := true
	for i in range(apex + 1, ys.size()):
		falling = falling and (ys[i] < ys[i - 1] or (i == apex + 1 and is_equal_approx(ys[i], ys[i - 1])))
	_check(apex > 3 and apex < ys.size() - 3, "arrow has an apex mid-flight (step %d of %d)" % [apex, ys.size()])
	_check(rising and falling, "y rises to the apex then strictly decreases (gravity arc)")
	_check(ys[apex] > 1.2 and ys[ys.size() - 1] < ys[apex] - 0.5, "arrow drops after the apex (%.2f -> %.2f)" % [ys[apex], ys[ys.size() - 1]])
	_check(arrow.stuck_in_world and arrow.state == BowArrow.State.STUCK, "arrow sticks in the arena floor")
	var ticks := 0
	while is_instance_valid(arrow) and not arrow.is_queued_for_deletion() and ticks < 500:
		arrow.step()
		ticks += 1
	_check(ticks >= spec.stick_ticks and ticks <= spec.stick_ticks + spec.fade_ticks + 2, "stuck arrow fades and frees (%d ticks)" % ticks)
	# Faster, heavier arrows are flatter.
	var flat := _arc_drop(_tuning.shot_for(&"bow_heavy_3"), holder)
	var soft := _arc_drop(_tuning.shot_for(&"bow_light"), holder)
	_check(flat < soft, "full-charge arrow drops less over 10 m (%.2f < %.2f)" % [flat, soft])
	holder.queue_free()

## Vertical drop of a level shot after it has travelled 10 m horizontally.
func _arc_drop(spec: BowShotSpec, holder: Node3D) -> float:
	var arrow := BowArrow.spawn(holder, Vector3(0, 30.0, 0), Vector3(0, 0, -spec.speed_mps), spec, {&"damage": 1.0}, 1, 1, 8)
	arrow.set_physics_process(false)
	while arrow.global_position.z > -10.0:
		arrow.step()
	var drop := 30.0 - arrow.global_position.y
	arrow.queue_free()
	return drop

# ---- switching --------------------------------------------------------------------------------

func _switch_checks() -> void:
	_check(_player.active_weapon().id == &"bow", "Tab switches katana -> bow")
	var sword := _player.get_node("Motor/ArmRig/Forearm/Sword") as Node3D
	var rig := sword.get_node_or_null("BowRig") as BowRig
	_check(rig != null and rig.visible and rig.shooter != null and rig.bow != null, "bow rig mounted, visible and equipped")
	var art := rig.bow.root.get_node_or_null("JupiterR4") as Node3D
	_check(art != null and art.find_children("*", "MeshInstance3D", true, false).size() == 32 and rig.bow.root.has_node("String"), "Jupiter R4 body and gameplay-driven string present")
	var runner: ActionRunner = _player.action_runner
	_check(runner.validation_errors.is_empty(), "runner validates with the aerial set %s" % str(runner.validation_errors))
	_check(runner.has_action(&"launcher") and runner.has_action(&"slam") and runner.air_opener_id == &"air_light_1", "aerial set appended; air opener is the air shot")
	var def: WeaponDef = _player.active_weapon()
	_check(def.find_action(&"air_light_1").tags.has(&"air_chain"), "air shot spends the air-chain budget")
	_check(def.find_action(&"air_light_1").animation_key == &"bow_air_shot_anim", "air shot uses the bow clip")
	_tap(KEY_TAB)
	await _frames(12)
	_check(_player.active_weapon().id == &"katana" and not rig.visible, "Tab back to katana hides the bow")
	_tap(KEY_TAB)
	await _frames(12)
	_check(_player.active_weapon().id == &"bow" and rig.visible and rig.shooter != null, "and forward to the bow again")

# ---- hits -------------------------------------------------------------------------------------

func _light_hit_once() -> void:
	var g := _grunt(Vector3(0, 0, -6.0), 601)
	_player.set_target_candidates([g])
	await _frames(4)
	var before := _shooter().arrows_fired
	_tap(KEY_J)
	await _frames(6)
	_check(_player.action_runner.current_action_id == &"bow_light", "J starts the light shot (%s)" % _player.action_runner.current_action_id)
	await _frames(40)
	_check(_shooter().arrows_fired == before + 1, "light shot fires exactly one arrow")
	_check(g.receiver.hit_count == 1, "arrow hit the grunt exactly once (%d)" % g.receiver.hit_count)
	_check(is_equal_approx(g.receiver.health, 1000.0 - 8.0), "light arrow dealt its payload damage (%.1f)" % g.receiver.health)
	_check(String(g.receiver.last_event.get("style_event", "")) == "bow_light_hit" and int(g.receiver.last_event.get("attack_instance", 0)) > 0, "hit carries the style event and attack instance")
	var arrows := _arrows()
	_check(arrows.size() == 1 and (arrows[0] as BowArrow).accepted_receiver_ids.size() == 1 and (arrows[0] as BowArrow).state != BowArrow.State.FLYING, "arrow stopped after its single hit")
	await _frames(100)
	_check(g.receiver.hit_count == 1, "a stuck arrow never hits again")
	g.queue_free()

func _line_of_grunts(count: int, first_z: float, spacing: float, sid: int) -> Array[AshGrunt]:
	var out: Array[AshGrunt] = []
	for i in count:
		out.append(_grunt(Vector3(0, 0, first_z - spacing * i), sid + i))
	return out

func _charged_pierce() -> void:
	await _fresh()
	var line := _line_of_grunts(3, -5.0, 2.0, 620)
	_player.set_target_candidates([])
	await _frames(4)
	_key(KEY_K, true)
	await _frames(90)
	_check(int(_player.get_feedback_state().get("charge_level", -1)) == 2, "holding heavy reaches charge level 3")
	_key(KEY_K, false)
	await _frames(40)
	_check(_player.action_runner.current_action_id == &"" or _shooter().last_shot.get("action", &"") == &"bow_heavy_3", "release fires the level-3 shot (%s)" % str(_shooter().last_shot.get("action", "")))
	_check(line[0].receiver.hit_count == 1 and line[1].receiver.hit_count == 1, "full-charge arrow pierced two enemies (%d, %d)" % [line[0].receiver.hit_count, line[1].receiver.hit_count])
	_check(line[2].receiver.hit_count == 0, "and stopped before the third")
	_check(is_equal_approx(line[0].receiver.health, 1000.0 - 40.0), "level-3 damage 40 (%.1f)" % line[0].receiver.health)
	# An uncharged heavy tap does not pierce.
	await _fresh()
	line = _line_of_grunts(2, -5.0, 2.0, 630)
	_player.set_target_candidates([])
	await _frames(4)
	_tap(KEY_K)
	await _frames(50)
	_check(_shooter().last_shot.get("action", &"") == &"bow_heavy_1", "tapped heavy fires the level-1 shot")
	_check(line[0].receiver.hit_count == 1 and line[1].receiver.hit_count == 0, "uncharged arrow stops at the first enemy")

func _leak_check() -> void:
	await _fresh()
	await _frames(4)
	var shooter := _shooter()
	var before := shooter.arrows_fired
	var peak := 0
	for i in 50:
		_tap(KEY_J)
		await _frames(24)
		peak = maxi(peak, _arrows().size())
	_check(shooter.arrows_fired - before >= 50, "50 light shots fired (%d)" % (shooter.arrows_fired - before))
	await _frames(260)
	_check(_arrows().is_empty(), "no arrows left after the shots despawn (%d alive, peak %d)" % [_arrows().size(), peak])
	var stray := 0
	for node in root.get_children():
		if node is BowArrow:
			stray += 1
	_check(stray == 0, "no arrow nodes parented to the scene")

# ---- dash, air, bash --------------------------------------------------------------------------

func _dash_backstep() -> void:
	await _fresh()
	var g := _grunt(Vector3(0, 0, -6.0), 640)
	_player.set_target_candidates([g])
	await _frames(4)
	var start_z: float = _player.motor.global_position.z
	var before := _shooter().arrows_fired
	_player.action_runner.force_start(&"bow_dash_attack")
	await _frames(30)
	var moved: float = _player.motor.global_position.z - start_z
	_check(moved > 1.6 and moved < 2.8, "dash attack backsteps away from the target (%.2f m)" % moved)
	_check(_shooter().arrows_fired == before + 1, "dash attack fires one arrow")
	await _frames(40)
	_check(g.receiver.hit_count == 1, "backstep shot hit the target")
	g.queue_free()

func _air_volley() -> void:
	await _fresh()
	await _frames(4)
	_player.motor.launch(9.0)
	await _frames(8)
	_check(not _player.motor.is_on_floor(), "player is airborne")
	var shooter := _shooter()
	var before := shooter.arrows_fired
	var budget: int = _player.action_runner.air_action_budget
	_tap(KEY_J)
	await _frames(8)
	_check(_player.action_runner.current_action_id == &"air_light_1" or shooter.arrows_fired > before, "air press starts the air shot (%s)" % _player.action_runner.current_action_id)
	_check(shooter.arrows_fired == before + 3, "air shot fires a 3-arrow volley (%d)" % (shooter.arrows_fired - before))
	var down := 0
	var yaws := {}
	for arrow in _arrows():
		if (arrow as BowArrow).velocity.y < 0.0:
			down += 1
		yaws[snappedf(atan2((arrow as BowArrow).velocity.x, (arrow as BowArrow).velocity.z), 0.01)] = true
	_check(down == 3 and yaws.size() == 3, "volley is angled downward and fanned (%d down, %d headings)" % [down, yaws.size()])
	if budget >= 0:
		_check(_player.action_runner.air_action_budget == budget - 1, "air shot spent one air-chain action (%d -> %d)" % [budget, _player.action_runner.air_action_budget])

func _bash() -> void:
	await _fresh()
	var g := _grunt(Vector3(0, 0, -1.2), 650)
	_player.set_target_candidates([g])
	await _frames(4)
	var shooter := _shooter()
	var before := shooter.arrows_fired
	_tap(KEY_J)
	await _frames(30)
	_check(shooter.bashes == 1 and shooter.arrows_fired == before, "light at point-blank bashes instead of shooting")
	_check(g.receiver.hit_count == 1 and is_equal_approx(g.receiver.health, 1000.0 - 4.0), "bash is weak (%.1f)" % g.receiver.health)
	_check(_arrows().is_empty(), "no arrow from a bash")
	g.queue_free()

## The weapon switch can drift the body back; the distances below are measured from the origin.
func _recentre() -> void:
	_player.motor.global_position = Vector3(0, 0.9, 0)
	_player.motor.facing = Vector3.FORWARD

func _wall(z: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 4.0, 0.1)
	shape.shape = box
	body.add_child(shape)
	_holder.add_child(body)
	body.global_position = Vector3(0, 2.0, z)
	return body

## A wall right in front of the archer (inside the muzzle offset, or just past it) stops the arrow.
func _near_wall() -> void:
	for z: float in [-0.6, -1.2]:
		await _fresh()
		var g := _grunt(Vector3(0, 0, -4.0), 660)
		_wall(z)
		_player.set_target_candidates([])
		await _frames(4)
		_recentre()
		_tap(KEY_J)
		await _frames(30)
		var arrows := _arrows()
		var stuck: bool = arrows.size() == 1 and (arrows[0] as BowArrow).stuck_in_world
		_check(g.receiver.hit_count == 0 and stuck, "wall at z=%.1f stops the arrow (hits=%d stuck=%s)" % [z, g.receiver.hit_count, stuck])

func _bash_cover_and_height() -> void:
	for row: Array in [["behind a wall", Vector3(0, 0, -1.2), true], ["5 m up", Vector3(0, 5.0, -1.2), false]]:
		await _fresh()
		var g := _grunt(row[1], 670)
		if row[2]:
			_wall(-0.6)
		_player.set_target_candidates([g])
		await _frames(4)
		_recentre()
		_tap(KEY_J)
		await _frames(30)
		_check(_shooter().bashes == 0 and not bool(_shooter().last_shot.get("bash", true)), "no bash on a target %s" % row[0])
		if row[2]:
			_check(g.receiver.hit_count == 0, "cover keeps the target %s unhurt" % row[0])
	# A dead or unreachable nearer body does not swallow the bash on a clear one.
	await _fresh()
	var high := _grunt(Vector3(0, 5.0, -1.0), 671)
	var clear := _grunt(Vector3(0, 0, -1.3), 672)
	_player.set_target_candidates([high, clear])
	await _frames(4)
	_recentre()
	_tap(KEY_J)
	await _frames(30)
	_check(_shooter().bashes == 1 and clear.receiver.hit_count == 1 and high.receiver.hit_count == 0, "bash picks the reachable target (%d, %d)" % [clear.receiver.hit_count, high.receiver.hit_count])

# Three independently colliding arrows land on the same simulation tick and share an attack ID.
func _broken_elite_spread() -> void:
	await _fresh()
	var elite: AshElite = preload("res://game/enemy/elite.tscn").instantiate()
	_holder.add_child(elite)
	elite.global_position = Vector3(0, 0, -4)
	elite.setup(_player, null, 899, 40.0)
	elite.receiver.max_health = 300.0
	elite.receiver.reset_health()
	elite.add_posture(100.0)
	await _frames(2)
	var accepted: Array[int] = []
	var reacted: Array[int] = []
	var ticks: Array[int] = []
	elite.hit_taken.connect(func(_actor, ev): reacted.append(ev["arrow_index"]))
	var spec := _tuning.shot_for(&"air_light_1")
	for i in 3:
		var velocity := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(2.25 * (i - 1))) * 24.0
		var arrow := BowArrow.spawn(_holder, Vector3(0, 1.2, -0.7), velocity, spec, {"damage": 5.0, "style_event": "bow_air_hit"}, 1, 1, 700, i)
		arrow.hit.connect(func(ev, _r): accepted.append(ev["arrow_index"]); ticks.append(Engine.get_physics_frames()))
	await _frames(14)
	_check(accepted.size() == 3 and ticks.min() == ticks.max(), "three arrows accepted on same tick: indices=%s ticks=%s" % [accepted, ticks])
	_check(reacted == accepted and reacted.size() == 3 and is_equal_approx(elite.receiver.health, 270.0), "three elite reactions in acceptance order with break multiplier: %s hp=%.0f" % [reacted, elite.receiver.health])

## R-6-03: two equally near bash targets resolve by lock then stable ID, never by roster order.
func _bash_ties() -> void:
	for row: Array in [["listed low first", false, false, 650], ["listed high first", true, false, 650], ["locked, low first", false, true, 651], ["locked, high first", true, true, 651]]:
		await _fresh()
		# 651 is in front, so a held lock picks it; 650 is the lower ID behind.
		var behind := _grunt(Vector3(0, 0, 1.2), 650)
		var front := _grunt(Vector3(0, 0, -1.2), 651)
		var roster: Array = [behind, front]
		if row[1]:
			roster.reverse()
		var selector := AshTargetSelector.new()
		_holder.add_child(selector)
		var camera := (load("res://game/camera/combat_camera.tscn") as PackedScene).instantiate() as AshCombatCamera
		_holder.add_child(camera)
		camera.bind_anchors(_player.motor, null, 0.0)
		_player.configure_targeting(selector, camera, roster)
		await _frames(8)
		_recentre()
		var lock_key := 0
		for ev in InputMap.action_get_events(&"target_lock"):
			if ev is InputEventKey:
				lock_key = int((ev as InputEventKey).physical_keycode)
		if row[2]:
			_key(lock_key, true)
			await _frames(3)
			_check(selector.get_locked_id() == 651, "bash %s: lock held (%d)" % [row[0], selector.get_locked_id()])
		_tap(KEY_J)
		await _frames(30)
		if row[2]:
			_key(lock_key, false)
		var hit := 650 if behind.receiver.hit_count > 0 else (651 if front.receiver.hit_count > 0 else 0)
		_check(hit == row[3] and behind.receiver.hit_count + front.receiver.hit_count == 1,
			"bash %s: hits %d (expected %d)" % [row[0], hit, row[3]])
