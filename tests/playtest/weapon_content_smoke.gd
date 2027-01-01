extends SceneTree

# Weapon content: data validity for the three authored weapons plus an in-game end-to-end pass
# (real player, WeaponRegistry loadout, Tab switch, real grunts / elite).
#   godot --headless --path . --script res://tests/playtest/weapon_content_smoke.gd

const GRUNT := preload("res://game/enemy/grunt.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")
const KEY_J := 74
const KEY_K := 75
const IDS: Array[StringName] = [&"gauntlets", &"twin_blades", &"chain_whip"]
const RIG_NAMES := {&"gauntlets": "GauntletRig", &"twin_blades": "TwinRig", &"chain_whip": "WhipRig"}
# opener reach spec: [min, max, half-angle] of the first light
const SPEC_LIGHT_REACH := {&"gauntlets": [0.6, 1.4], &"twin_blades": [1.0, 2.4], &"chain_whip": [1.5, 4.8]}

var _fail := 0
var _player: Node3D
var _holder: Node3D

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		if _player != null and is_instance_valid(_player):
			_player.set("_invuln_left", 100000)
		await physics_frame

func _key(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = pressed
	_player.collector.accept_input_event(ev)

func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)

func _make_floor() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(0, -0.5, 0)
	root.add_child(body)

# ---- static data ------------------------------------------------------------------------------

func _static_checks() -> void:
	for id in IDS:
		var def := WeaponRegistry.get_def(id)
		_check(def != null, "%s def loads" % id)
		if def == null:
			continue
		var problems := def.validate()
		_check(problems.is_empty(), "%s def.validate() clean %s" % [id, str(problems)])
		var errors := CombatActionValidator.new().validate(def.actions, def.animation_library)
		_check(errors.is_empty(), "%s actions pass CombatActionValidator %s" % [id, str(errors.slice(0, 3))])
		for action in def.actions:
			_check(def.animation_library.has_animation(action.animation_key), "%s clip %s exists" % [id, action.animation_key])
			var role := WeaponDef.role_of(action)
			var style := String(action.payload[&"style_event"])
			_check(role != &"", "%s role resolves (%s -> %s)" % [action.action_id, action.tags, role])
			var needed := {&"light": "light", &"heavy": "heavy", &"dash": "dash_attack", &"finish": "finish", &"grapple": "heavy", &"charge": "heavy"}
			_check(String(action.action_id).begins_with(String(id)) and (style.contains(needed[role]) or role == &"charge"), "%s style %s fits role %s" % [action.action_id, style, role])
		_check(def.light_chain.size() >= 3 and def.find_action(def.light_chain[0]) != null and def.opener_id == def.light_chain[0], "%s light chain resolves (%d)" % [id, def.light_chain.size()])
		var first := def.find_action(def.opener_id)
		var reach: Array = SPEC_LIGHT_REACH[id]
		_check(is_equal_approx(first.arc_min_distance, reach[0]) and is_equal_approx(first.arc_max_distance, reach[1]), "%s opener reach %.1f-%.1f m" % [id, first.arc_min_distance, first.arc_max_distance])
		for action_id in def.reach_profiles:
			var action := def.find_action(action_id)
			var p: Array = def.reach_profiles[action_id]
			_check(action != null and is_equal_approx(action.arc_max_distance, float(p[3])), "%s reach profile mirrors the action" % action_id)
		_check(def.rig_scene != null, "%s has a rig scene" % id)
		var rig := def.rig_scene.instantiate() as WeaponRig
		_check(rig != null and String(rig.name) == RIG_NAMES[id], "%s rig root is %s" % [id, RIG_NAMES[id]])
		root.add_child(rig)
		_check(rig.get_node_or_null(rig.trail_base) is Node3D and rig.get_node_or_null(rig.trail_tip) is Node3D, "%s rig exposes trail markers" % id)
		_check(def.trail != null, "%s has a trail style" % id)
		if def.trail != null and def.trail.secondary:
			var mount := Node3D.new()
			mount.name = "Motor"
			root.add_child(mount)
			rig.free()
			var chain := Node3D.new()
			chain.name = "ArmRig"
			mount.add_child(chain)
			var fore := Node3D.new()
			fore.name = "Forearm"
			chain.add_child(fore)
			var sword := Node3D.new()
			sword.name = "Sword"
			fore.add_child(sword)
			var r2 := def.rig_scene.instantiate() as WeaponRig
			sword.add_child(r2)
			var om := Node3D.new()
			om.name = "OffhandMount"
			mount.add_child(om)
			om.add_child(def.offhand_rig_scene.instantiate())
			_check(r2.get_node_or_null(r2.trail_base_2) is Node3D and r2.get_node_or_null(r2.trail_tip_2) is Node3D, "%s second ribbon markers resolve from the main rig" % id)
			mount.free()
		elif is_instance_valid(rig):
			rig.free()
	var g := WeaponRegistry.get_def(&"gauntlets")
	_check(g.charge_release_ids.size() == 3 and g.charge_level_ticks == PackedInt32Array([0, 30, 60]), "gauntlets charge levels map 0/30/60 -> 3 releases")
	_check(g.find_action(g.charge_release_ids[2]).movement_distance_m == 2.0, "gauntlets level 2 is the 2.0 m dive")
	_check(g.deflect_mode == &"counter_action" and g.find_action(g.deflect_counter_action_id).payload[&"damage"] == 20.0, "gauntlets parry counter 20 dmg")
	var dmg := []
	for rid in g.charge_release_ids:
		dmg.append(g.find_action(rid).payload[&"damage"])
	_check(dmg == [18.0, 30.0, 45.0], "gauntlets charge damage 18/30/45 %s" % str(dmg))
	var t := WeaponRegistry.get_def(&"twin_blades")
	var orbit := t.find_action(t.neutral_heavy_id)
	_check(orbit.multi_hit and orbit.hit_windows.size() == 4 and orbit.arc_half_angle_degrees == 180.0 and orbit.arc_min_distance == 1.5 and orbit.arc_max_distance == 4.0, "twin orbit throw: 4 windows, 180 deg, 1.5-4.0 m")
	var w := WeaponRegistry.get_def(&"chain_whip")
	_check(w.guard_chip == 0.35 and w.perfect_guard_ticks == 8 and w.issen_range_m == 5.0 and w.find_action(w.neutral_heavy_id).tags.has(&"grapple"), "whip guard/perfect/issen numbers and grapple neutral heavy")

# ---- in game ----------------------------------------------------------------------------------

func _new_player(id: StringName) -> void:
	if _player != null:
		_player.queue_free()
		await process_frame
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	var loadout := WeaponRegistry.build_loadout([&"katana", id])
	_check(_player.set_loadout(loadout), "%s: set_loadout [katana, %s]" % [id, id])
	await _frames(8)
	_player.motor.global_position = Vector3.ZERO
	_tap(KEY_TAB)
	await _frames(6)

func _grunt(scene: PackedScene, pos: Vector3, sid: int) -> AshGrunt:
	var g: AshGrunt = scene.instantiate()
	_holder.add_child(g)
	g.global_position = pos
	g.setup(_player, null, sid, 40.0)
	_player.set_target_candidates([g])
	return g

func _keep_alive() -> void:
	_player.health = 100000.0

## Fresh player (katana + id, Tab-switched) and an empty holder for enemies.
func _fresh(id: StringName) -> void:
	if _holder != null and is_instance_valid(_holder):
		_holder.queue_free()
	await _new_player(id)
	_holder = Node3D.new()
	root.add_child(_holder)

func _e2e(id: StringName) -> void:
	await _fresh(id)
	var def := WeaponRegistry.get_def(id)
	_check(_player.active_weapon().id == id, "%s: Tab switched to it" % id)
	var sword := _player.get_node("Motor/ArmRig/Forearm/Sword") as Node3D
	var rig := sword.get_node_or_null(RIG_NAMES[id]) as WeaponRig
	_check(rig != null and rig.visible, "%s: rig mounted and visible under Sword" % id)
	var trail := _player.get_node("SwordTrail") as SwordTrail
	_check(trail._style == def.trail and rig != null and trail._base == rig.get_node_or_null(rig.trail_base), "%s: trail style + rig markers applied" % id)
	if def.offhand_rig_scene != null:
		var off := _player.get_node_or_null("Motor/OffhandMount/" + String(RIG_NAMES[id])) as Node3D
		_check(off != null and off.visible, "%s: offhand rig mounted and visible" % id)
	if def.trail != null and def.trail.secondary:
		_check(trail._second != null and trail._second.base != null, "%s: second ribbon bound to the offhand blade" % id)
	var ap := _player.get_node("AnimationPlayer") as AnimationPlayer
	_check(ap.has_animation(def.find_action(def.opener_id).animation_key), "%s: AnimationPlayer holds the weapon clips" % id)
	match id:
		&"gauntlets":
			await _e2e_gauntlets(def, ap)
		&"twin_blades":
			await _e2e_twin(def, ap)
		&"chain_whip":
			await _e2e_whip(def, ap)
	_holder.queue_free()
	await process_frame

func _e2e_gauntlets(def: WeaponDef, ap: AnimationPlayer) -> void:
	var g := _grunt(GRUNT, Vector3(0, 0, -1.4), 301)
	g.set_physics_process(false) # keep the target still; hit reactions are covered by the other smokes
	g.receiver.max_health = 400.0
	g.receiver.reset_health()
	_tap(KEY_J)
	await _frames(4)
	_check(_player.action_runner.current_action_id == &"gauntlets_light_1" and ap.assigned_animation == &"gauntlets_light_1_anim", "gauntlets: J starts light_1 and plays its clip (%s | %s)" % [ap.assigned_animation, _player.action_runner.current_action_id])
	await _frames(14)
	_check(g.receiver.health < 400.0, "gauntlets: light jab damaged the target (%.0f)" % g.receiver.health)
	await _frames(40)
	# charge: hold heavy to the top level, release into the dive
	await _fresh(&"gauntlets")
	g = _grunt(GRUNT, Vector3(0, 0, -1.4), 311)
	g.set_physics_process(false)
	g.receiver.max_health = 400.0
	g.receiver.reset_health()
	await _frames(4)
	_key(KEY_K, true)
	await _frames(80)
	var level := int(_player.get_feedback_state().get("charge_level", -1))
	_check(level == 2, "gauntlets: holding heavy reaches charge level 2 (%d)" % level)
	_check(_player.action_runner.current_action_id == &"gauntlets_heavy_charge", "gauntlets: runner holds the charge action")
	print("INFO charge drift while held: %.2f m (player lunge keeps applying during the hold)" % absf(_player.motor.global_position.z))
	g.global_position = _player.motor.global_position + Vector3(0, 0, -1.4)
	_key(KEY_K, false)
	await _frames(3)
	_check(_player.action_runner.current_action_id == &"gauntlets_heavy_dive", "gauntlets: release at level 2 starts the dive (%s)" % _player.action_runner.current_action_id)
	await _frames(30)
	_check(g.receiver.health <= 400.0 - 44.9, "gauntlets: dive dealt 45 (%.0f left)" % g.receiver.health)
	await _frames(40)
	# tap heavy = level 0 uppercut
	await _fresh(&"gauntlets")
	g = _grunt(GRUNT, Vector3(0, 0, -1.4), 312)
	g.set_physics_process(false)
	g.receiver.max_health = 400.0
	g.receiver.reset_health()
	await _frames(4)
	_tap(KEY_K)
	await _frames(40)
	_check(g.receiver.health == 382.0 or g.receiver.health < 400.0, "gauntlets: tapped heavy lands the uppercut (%.0f left)" % g.receiver.health)

func _e2e_twin(def: WeaponDef, ap: AnimationPlayer) -> void:
	var g := _grunt(GRUNT, Vector3(0, 0, -1.7), 302)
	g.receiver.max_health = 400.0
	g.receiver.reset_health()
	_tap(KEY_J)
	await _frames(3)
	_check(_player.action_runner.current_action_id == &"twin_blades_light_1", "twin: J starts fire light_1")
	_tap(KEY_J) # buffer the ice follow-up
	await _frames(14)
	var st := g.get_status()
	_check(float(st["burn_s"]) > 0.0 or g.status.shatter_count > 0, "twin: fire hit burns the grunt (%s)" % str(st))
	await _frames(14)
	_keep_alive()
	_check(g.status.shatter_count >= 1 or g.status.is_chilled(), "twin: ice follow-up chills or shatters (%s shatters=%d)" % [str(g.get_status()), g.status.shatter_count])
	_check(g.receiver.health < 400.0 - 14.0, "twin: two light hits landed (%.1f left)" % g.receiver.health)
	_check(ap.assigned_animation.begins_with("twin_blades_light") or _player.action_runner.current_action == null, "twin: plays its own clips")
	await _fresh(&"twin_blades")
	g = _grunt(GRUNT, Vector3(0, 0, -2.6), 313)
	g.receiver.max_health = 400.0
	g.receiver.reset_health()
	await _frames(4)
	_tap(KEY_K)
	await _frames(6)
	_check(_player.action_runner.current_action_id == &"twin_blades_heavy_orbit", "twin: heavy starts the orbit throw (%s %s)" % [_player.action_runner.current_action_id, _player.get_state_label()])
	var orbit_fire := _player.get_node("Motor/OffhandMount/TwinRig/OrbitPivot/OrbitFire") as Node3D
	await _frames(30)
	_check(orbit_fire.visible, "twin: orbiting blades are visible during the heavy")
	var fire_wake := orbit_fire.get_node("Blade/HeatShimmer") as MeshInstance3D
	var ice_wake := (orbit_fire.get_parent().get_node("OrbitIce/Blade/FrostAura")) as MeshInstance3D
	_check(fire_wake.is_visible_in_tree() and ice_wake.is_visible_in_tree() and fire_wake.mesh is ArrayMesh and ice_wake.mesh is ArrayMesh,
		"twin: real Heavy input visibly releases two crescent wakes")
	var pivot := orbit_fire.get_parent() as Node3D
	_check(fire_wake.global_position.distance_to(pivot.global_position) < 0.1
		and ice_wake.global_position.distance_to(pivot.global_position) < 0.1,
		"twin: both wakes curve around the animated orbit centre")
	await _frames(70)
	_check(g.receiver.health < 380.0 and g.status.shatter_count >= 1, "twin: orbit multi-hit shatters (shatters=%d hp=%.0f)" % [g.status.shatter_count, g.receiver.health])
	_check(not fire_wake.is_visible_in_tree() and not ice_wake.is_visible_in_tree(), "twin: heavy wakes disappear on return to neutral")

func _e2e_whip(def: WeaponDef, ap: AnimationPlayer) -> void:
	var g := _grunt(GRUNT, Vector3(0, 0, -4.0), 303)
	g.receiver.max_health = 400.0
	g.receiver.reset_health()
	g.set_physics_process(true)
	var start := g.global_position.distance_to(_player.motor.global_position)
	_tap(KEY_K)
	await _frames(4)
	_check(_player.action_runner.current_action_id == &"chain_whip_grapple", "whip: neutral heavy is the grapple")
	await _frames(30)
	var gap: float = g.global_position.distance_to(_player.motor.global_position)
	_check(gap < start - 1.5 and g.receiver.health < 400.0, "whip: grunt yanked in (%.1f -> %.1f m)" % [start, gap])
	await _fresh(&"chain_whip")
	var e := _grunt(ELITE, Vector3(0, 0, -4.2), 304) as AshElite
	var p0: Vector3 = _player.motor.global_position
	_tap(KEY_K)
	await _frames(40)
	var moved: float = _player.motor.global_position.distance_to(p0)
	_check(moved > 1.2 and e.posture > 0.0, "whip: player zips to the elite (anchor), moved %.1f m, posture %.0f" % [moved, e.posture])
	# long narrow light reaches 4.8 m
	await _fresh(&"chain_whip")
	var far := _grunt(GRUNT, Vector3(0, 0, -4.3), 305)
	far.set_physics_process(false)
	far.receiver.max_health = 100.0
	far.receiver.reset_health()
	_tap(KEY_J)
	await _frames(24)
	_check(far.receiver.health < 100.0, "whip: light chain hits at 4.3 m (%.0f left)" % far.receiver.health)

func _run() -> void:
	_make_floor()
	_static_checks()
	for id in IDS:
		await _e2e(id)
	print("SMOKE_RESULT fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)
