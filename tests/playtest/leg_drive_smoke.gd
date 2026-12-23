extends SceneTree
## Legs keep stepping under a guard stance and during dash attacks / the attack after a dodge (real player).
##   godot --headless --path . --script res://tests/playtest/leg_drive_smoke.gd

var _fail := 0
var _player: Node3D

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _initialize() -> void:
	call_deferred("_run")

func _key_for(action: StringName, fallback: int) -> int:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			return (e as InputEventKey).physical_keycode
	return fallback

func _press(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = pressed
	_player.collector.accept_input_event(ev)

func _tap(code: int) -> void:
	_press(code, true)
	_press(code, false)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

var _shown: Dictionary = {}  # bone -> rotation as of the last skeleton update (what is drawn)

func _record(skel: Skeleton3D, layer: AshPoseLayer) -> void:
	for b in layer._leg_bones.keys():
		_shown[b] = skel.get_bone_pose_rotation(b)

## Largest swing (radians, from the first sample) of any leg bone over `frames`, read as drawn (after the modifiers).
func _leg_motion(skel: Skeleton3D, layer: AshPoseLayer, frames: int) -> float:
	var first: Dictionary = _shown.duplicate()
	var widest := 0.0
	for i in frames:
		await physics_frame
		await process_frame
		for b in _shown.keys():
			if first.has(b):
				widest = maxf(widest, (first[b] as Quaternion).angle_to(_shown[b]))
	return widest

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
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_player)
	CharacterRegistry.apply_to(_player, CharacterRegistry.selected())
	await _frames(20)
	var animators := _player.find_children("*", "SkeletalAnimator", true, false)
	_check(not animators.is_empty(), "player has a skeletal animator")
	if animators.is_empty():
		print("SMOKE_RESULT fail=%d" % (_fail + 1))
		quit(1)
		return
	var anim := animators[0] as SkeletalAnimator
	var layer := anim.pose_layer
	var skel := layer.get_parent() as Skeleton3D
	skel.skeleton_updated.connect(_record.bind(skel, layer))
	var guard_k := _key_for(&"guard", KEY_K)
	var atk_k := _key_for(&"attack_light", KEY_J)
	var dodge_k := _key_for(&"dodge", KEY_F)
	var fwd_k := _key_for(&"move_forward", KEY_W)

	_press(guard_k, true)
	await _frames(20)
	_check(String(_player.get_state_label()) == "guard", "guard label (%s)" % _player.get_state_label())
	_check(layer.leg_target == 0.0 and layer.leg_weight() == 0.0, "guard idle: no leg override, stance planted")
	await _frames(30)
	var still := await _leg_motion(skel, layer, 30)
	_check(still < 0.25, "guard idle: legs do not shuffle (%.3f)" % still)
	_press(fwd_k, true)
	await _frames(25)
	var label := String(_player.get_state_label())
	var moved: float = _player.motor.velocity.length()
	_check(label == "guard" and moved > 0.5, "guard + move keeps guard (%s, speed %.2f)" % [label, moved])
	_check(layer.leg_target == 1.0 and layer.leg_weight() > 0.9, "guard + move: leg override on")
	var walk := await _leg_motion(skel, layer, 45)
	_check(walk > 0.6, "guard + move: legs step (%.2f rad)" % walk)
	_press(guard_k, false)
	await _frames(30)
	var free := await _leg_motion(skel, layer, 45)
	_check(String(_player.get_state_label()) == "idle" or free > 0.0, "reference free walk swing %.2f (label %s)" % [free, _player.get_state_label()])
	_press(fwd_k, false)
	await _frames(40)

	# Dodge then attack.
	_press(fwd_k, true)
	await _frames(5)
	_tap(dodge_k)
	var saw_atk := false
	var atk_legs := 0.0
	var atk_label := ""
	for i in 60:
		await physics_frame
		await process_frame
		if not saw_atk and String(_player.get_state_label()) != "dodge" and i > 3:
			pass
		if String(_player.get_state_label()) == "dodge" and not saw_atk:
			_tap(atk_k)
			saw_atk = true
		if String(_player.get_state_label()).begins_with("attack:"):
			atk_label = String(_player.get_state_label())
			break
	_check(atk_label != "", "attack after dodge starts (%s)" % atk_label)
	if atk_label != "":
		var speed: float = Vector2(_player.motor.velocity.x, _player.motor.velocity.z).length()
		print("attack speed %.2f clip %s weight %.2f" % [speed, anim.current_clip, layer.leg_weight()])
		atk_legs = await _leg_motion(skel, layer, 20)
		_check(speed < AshAnimTuning.LEG_ATTACK_SPEED or layer.leg_target == 1.0, "attack while travelling drives legs (speed %.2f)" % speed)
		_check(speed < AshAnimTuning.LEG_ATTACK_SPEED or atk_legs > 0.3, "attack legs move (%.2f rad)" % atk_legs)
	_press(fwd_k, false)
	await _frames(60)
	_check(layer.leg_target == 0.0, "override released after the attack")
	# A launcher pressed on the tick the walk ends must not keep the frozen stride on the legs.
	var launch_k := _key_for(&"launcher", KEY_L)
	_press(guard_k, true)
	_press(fwd_k, true)
	await _frames(32)
	_check(layer.leg_weight() > 0.9, "walking under guard before the launcher")
	_press(guard_k, false)
	_press(fwd_k, false)
	_tap(launch_k)
	await _frames(24) # the override fades out, then stays out
	_check(String(_player.get_state_label()) == "attack:launcher", "launcher started (%s)" % _player.get_state_label())
	_check(layer.leg_target == 0.0 and layer.leg_weight() == 0.0, "launcher drops the walking stride (weight %.2f)" % layer.leg_weight())
	print("SMOKE_RESULT fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)
