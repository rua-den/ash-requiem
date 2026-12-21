extends SceneTree

# Headless smoke for the sword presentation (rig poses, attack clips, trail, guard/dodge poses).
#   godot --headless --path . --script res://tests/playtest/weapon_smoke.gd

const KEY_F := 70
const KEY_L := 76
const ACTIONS := [&"light_opener", &"light_follow", &"light_finish", &"heavy_finish", &"heavy_neutral", &"dash_attack"]

var _failures: Array[String] = []
var _checks := 0
var _player: Node3D

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func _tip() -> Vector3:
	return _player.motor.to_local((_player.get_node("Motor/ArmRig/Forearm/Sword/BladeTip") as Node3D).global_position)

func _hand() -> Vector3:
	return _player.motor.to_local((_player.get_node("Motor/ArmRig/Forearm/Hand") as Node3D).global_position)

func _run() -> void:
	SkillSandbox.use_requested_profile()
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	await _frames(30)
	var trail := _player.get_node("SwordTrail") as SwordTrail
	var library := (_player.get_node("AnimationPlayer") as AnimationPlayer)

	# Library has a clip for every action key currently in use plus the new dedicated ones.
	for clip in ["idle_anim", "move_anim", "light_opener_anim", "light_follow_anim", "light_finish_anim", "heavy_finish_anim", "heavy_neutral_anim", "dash_attack_anim"]:
		_check(library.has_animation(StringName(clip)), "clip exists: " + clip)

	# Rest pose: held low and behind, not pointing forward.
	_check(_player.get_state_label() == "idle", "idle state: " + _player.get_state_label())
	var tip := _tip()
	var hand := _hand()
	_check(tip.y < hand.y - 0.3, "rest tip below hand: tip=%s hand=%s" % [tip, hand])
	_check(tip.z > hand.z + 0.3, "rest tip behind hand (not forward): tip=%s hand=%s" % [tip, hand])
	_check(tip.z > 0.0 and tip.y > -0.85, "rest tip is behind the body and above the floor: %s" % tip)
	_check(not trail.is_trail_visible(), "trail hidden at rest")

	# Each attack: blade tip travels > 1 m during the active window; trail only around it.
	for id in ACTIONS:
		await _frames(50)
		_check(_player.action_runner.force_start(id), "force_start " + String(id))
		var action: CombatAction = _player.action_runner.current_action
		var active_start := action.startup_seconds
		var active_end := active_start + action.active_seconds
		var active_tips: Array[Vector3] = []
		var visible_in_active := 0
		var active_frames := 0
		var visible_early := false
		var visible_late := false
		for i in 70:
			await _frames(1)
			var runner: ActionRunner = _player.action_runner
			if runner.current_action == null:
				break
			var elapsed := float(runner.elapsed_ticks) / 60.0
			if elapsed >= active_start and elapsed < active_end:
				active_frames += 1
				active_tips.append(_tip())
				if trail.is_trail_visible():
					visible_in_active += 1
			elif elapsed < active_start - 0.04 and trail.is_trail_visible():
				visible_early = true
			elif elapsed > active_end + 0.12 and trail.is_trail_visible():
				visible_late = true
		var travel := 0.0
		for sample in active_tips:
			travel = maxf(travel, sample.distance_to(active_tips[0]))
		_check(active_tips.size() >= 2 and travel > 1.0, "%s tip travel during active %.2f m over %d frames" % [id, travel, active_tips.size()])
		_check(visible_in_active >= maxi(active_frames - 2, 1), "%s trail visible during active (%d/%d)" % [id, visible_in_active, active_frames])
		_check(not visible_early, "%s trail hidden during early startup" % id)
		_check(not visible_late, "%s trail hidden after fade-out" % id)
	await _frames(60)
	_check(_player.get_state_label() == "idle" and not trail.is_trail_visible(), "idle and no trail after attacks: " + _player.get_state_label())

	# Guard pose applied by the presenter.
	var presenter := _player.get_node("WeaponPresenter") as WeaponPresenter
	_key(KEY_L, true)
	await _frames(25)
	_check(_player.get_state_label() == "guard" and presenter.current_mode() == "guard", "guard mode: %s/%s" % [_player.get_state_label(), presenter.current_mode()])
	var guard_values: Dictionary = WeaponPresenter.to_values(WeaponPresenter.POSES["guard"])
	var arm := _player.get_node("Motor/ArmRig") as Node3D
	_check(arm.rotation.distance_to(guard_values.arm_rot) < 0.02, "guard arm pose applied: %s vs %s" % [arm.rotation, guard_values.arm_rot])
	tip = _tip()
	hand = _hand()
	_check(absf(tip.y - hand.y) < 0.5 and absf(tip.x - hand.x) > 1.0 and hand.z < -0.3, "guard blade horizontal in front: tip=%s hand=%s" % [tip, hand])
	_key(KEY_L, false)
	await _frames(40)
	_check(_player.get_state_label() == "idle" and _tip().z > _hand().z + 0.3, "returns to rest after guard")

	# Dodge pose: body leans, blade tucked behind.
	_key(KEY_F, true)
	_key(KEY_F, false)
	await _frames(6)
	_check(_player.get_state_label() == "dodge", "dodge state: " + _player.get_state_label())
	var body := (_player.get_node("Motor/Body") if _player.has_node("Motor/Body") else _player.get_node("Motor/MeshInstance3D")) as Node3D
	_check(body.rotation.x < -0.2, "dodge leans body forward: %.2f" % body.rotation.x)
	_check(_tip().z > _hand().z + 0.5, "dodge blade tucked behind hand")
	await _frames(40)
	_check(absf(body.rotation.x) < 0.05, "lean cleared after dodge: %.2f" % body.rotation.x)

	print("weapon_smoke checks=%d failed:%d" % [_checks, _failures.size()])
	for failure in _failures:
		print("  FAIL ", failure)
	quit(1 if not _failures.is_empty() else 0)
