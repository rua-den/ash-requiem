extends SceneTree

# Per-weapon guard poses: while guarding, each weapon's tip sits above the hand and in front of the torso;
# twin blades / gauntlets cross; the bow is upright; the pose releases when the guard drops.
#   godot --headless --path . --script res://tests/playtest/guard_pose_smoke.gd

const WEAPONS: Array[StringName] = [&"katana", &"twin_blades", &"gauntlets", &"chain_whip", &"bow"]
const TIP_LEN := 0.9

var _failures: Array[String] = []
var _player: Node3D

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures.append(label)

func _guard(pressed: bool) -> void:
	var key := KEY_K
	for e in InputMap.action_get_events(&"guard"):
		if e is InputEventKey:
			key = (e as InputEventKey).physical_keycode
			break
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = pressed
	_player.collector.accept_input_event(ev)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

## [hand position, tip position] of the main weapon in world space.
func _main_hand_tip(id: StringName, presenter: AshGuardPresenter) -> Array:
	var sword := _player.get_node("Motor/ArmRig/Forearm/Sword") as Node3D
	if id == &"bow":
		var bow_root := presenter._pose_root()
		return [bow_root.global_position, bow_root.global_transform * Vector3(-0.07, 0.58, 0.0)]
	for child in sword.get_children(): # the rig's own trail markers are the visual hilt and tip
		if child is WeaponRig and (child as WeaponRig).visible:
			var rig := child as WeaponRig
			var base := rig.get_node_or_null(rig.trail_base) as Node3D
			var tip := rig.get_node_or_null(rig.trail_tip) as Node3D
			if base != null and tip != null:
				return [base.global_position, tip.global_position]
	return [sword.global_position, sword.global_position + sword.global_basis.x.normalized() * TIP_LEN]

func _off_hand_tip(presenter: AshGuardPresenter) -> Array:
	var mount := _player.get_node("Motor/OffhandMount")
	for node in mount.find_children("LHand", "Node3D", true, false):
		if (node as Node3D).is_visible_in_tree():
			var h := node as Node3D
			return [h.global_position, h.global_position + h.global_basis.x.normalized() * TIP_LEN]
	return []

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	await _frames(8)
	var motor := _player.get_node("Motor") as Node3D
	var presenter: AshGuardPresenter = null
	for c in _player.get_children():
		if c is AshGuardPresenter:
			presenter = c
	_check(presenter != null, "player has a guard presenter")
	if presenter == null:
		quit(1)
		return
	_check((-motor.global_basis.z).dot(motor.facing) > 0.9, "motor -Z is the facing direction")
	# data table: every weapon has a pose and the default exists
	for id in WEAPONS:
		_check(not WeaponRegistry.get_def(id).guard_pose.is_empty(), "pose data for %s" % id)
	_check(AshGuardPoses.for_weapon(&"unknown_weapon") == WeaponRegistry.get_def(WeaponRegistry.DEFAULT_ID).guard_pose, "unknown weapon falls back to the default weapon pose")

	for id in WEAPONS:
		var loadout := WeaponRegistry.build_loadout([id])
		_check(_player.set_loadout(loadout), "equip %s" % id)
		_player.reset_player()
		motor.global_position = Vector3.ZERO
		await _frames(10)
		_check(_player.active_weapon().id == id, "%s active" % id)
		_guard(true)
		await _frames(30)
		_check(_player.is_guarding() and presenter.stance > 0.99, "%s guard stance fully raised" % id)
		presenter._process(0.0) # the process_frame signal fires before node _process; read the pose after the presenter ran
		var forward := -motor.global_basis.z
		var torso := motor.global_position + Vector3(0.0, 0.5, 0.0)
		var main := _main_hand_tip(id, presenter)
		var tip: Vector3 = main[1]
		_check(tip.y > (main[0] as Vector3).y + 0.05, "%s tip above the hand (%.2f vs %.2f)" % [id, tip.y, (main[0] as Vector3).y])
		_check((tip - torso).dot(forward) > 0.05 or id == &"bow", "%s tip in front of the torso (%.2f)" % [id, (tip - torso).dot(forward)])
		var guard_aim := presenter._pose_root().global_basis.x if id == &"bow" else Vector3.ZERO
		var blade := ((tip - (main[0] as Vector3))).normalized()
		if id == &"bow":
			_check(absf(blade.y) > 0.95, "bow held upright (y %.2f)" % blade.y)
			_check((_main_hand_tip(id, presenter)[0] as Vector3).distance_to(motor.global_position) < 2.0, "bow stays at the hand")
		else:
			var right := motor.global_basis.x
			_check(blade.dot(forward) > 0.15 and blade.y > 0.3, "%s blade points up and forward (fwd %.2f up %.2f)" % [id, blade.dot(forward), blade.y])
			if id == &"katana" or id == &"chain_whip":
				_check(blade.dot(right) < -0.2, "%s blade slants across the body (right %.2f)" % [id, blade.dot(right)])
		if AshGuardPoses.for_weapon(id).has("off"):
			var off := _off_hand_tip(presenter)
			_check(not off.is_empty(), "%s offhand found" % id)
			if not off.is_empty():
				var ob := ((off[1] as Vector3) - (off[0] as Vector3)).normalized()
				var right2 := motor.global_basis.x
				_check(ob.y > 0.3 and ob.dot(forward) > 0.15, "%s offhand up and forward (fwd %.2f up %.2f)" % [id, ob.dot(forward), ob.y])
				_check(ob.dot(right2) > 0.2 and blade.dot(right2) < -0.2, "%s hands cross (main %.2f, off %.2f)" % [id, blade.dot(right2), ob.dot(right2)])
		if id == &"chain_whip":
			var whip := _player.get_node("Motor/ArmRig/Forearm/Sword").get_children().filter(func(n: Node) -> bool: return n is WhipRig and n.visible)
			_check(not whip.is_empty() and absf(float(whip[0].reach)) < 0.02 and absf(float(whip[0].curl)) < 0.01, "chain pulled taut while guarding")
		_guard(false)
		await _frames(30)
		_check(not _player.is_guarding() and presenter.stance < 0.01, "%s guard released" % id)
		presenter._process(0.0)
		var released := _main_hand_tip(id, presenter)
		var rb := ((released[1] as Vector3) - (released[0] as Vector3)).normalized()
		var moved := rb.distance_to(blade) if id != &"bow" else presenter._pose_root().global_basis.x.distance_to(guard_aim)
		_check(moved > 0.2, "%s pose relaxes after guard (delta %.2f)" % [id, moved])

	print("GUARD_POSE_SMOKE failures=%d %s" % [_failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
