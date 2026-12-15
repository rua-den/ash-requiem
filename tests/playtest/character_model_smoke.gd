extends SceneTree

# Rigged character models: skeleton + AnimationPlayer, every mapped clip, weapon on the hand
# bone, animation follows state, and combat timing is identical with and without a model.
#   godot --headless --path . --script res://tests/playtest/character_model_smoke.gd

const KEY_J := 74
const KEY_W := 87
const CFG := "user://character_model_smoke.cfg"
const ACTION_IDS: Array[String] = [
	"light_opener", "light_follow", "light_finish", "heavy_neutral", "heavy_finish", "dash_attack",
	"launcher", "slam", "air_light_1", "air_light_2", "air_light_3", "air_finisher",
	"gauntlets_light_3", "gauntlets_heavy_dive", "twin_blades_light_5", "twin_blades_heavy_orbit",
	"chain_whip_light_2", "chain_whip_heavy_spin", "gauntlets_counter", "unknown_action",
]

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _key(player: Node, code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	player.collector.accept_input_event(event)

func _spawn() -> Node3D:
	var player := (load("res://game/player/player_combat.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(player)
	return player

## Physics ticks from a light press until the attack state ends.
func _attack_ticks(player: Node3D) -> int:
	player.reset_player()
	await _frames(3)
	_key(player, KEY_J, true)
	_key(player, KEY_J, false)
	var ticks := 0
	var started := false
	while ticks < 120:
		await physics_frame
		ticks += 1
		var label := String(player.get_state_label())
		if label.begins_with("attack:"):
			started = true
		elif started:
			break
	return ticks

func _run() -> void:
	CharacterRegistry.config_path = CFG
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)

	var baseline := _spawn()
	await _frames(6)
	var baseline_ticks := await _attack_ticks(baseline)
	_check(baseline_ticks > 5 and baseline_ticks < 120, "baseline attack ran (%d ticks)" % baseline_ticks)
	baseline.queue_free()

	var player := _spawn()
	await _frames(6)
	var required := SkeletalAnimator.required_clips()
	var combos: Array[Array] = []
	for def in CharacterRegistry.all():
		for skin_id in def.skins:
			combos.append([def.id, skin_id])
	for combo in combos:
		var id := "%s/%s" % combo
		SkinRegistry.select(CharacterRegistry.get_def(combo[0]), combo[1])
		CharacterRegistry.apply_to(player, combo[0])
		await _frames(4)
		var model := player.get_node_or_null("Motor/Body/CharModel") as SkeletalCharacterModel
		_check(model != null, "%s has a rigged model" % id)
		if model == null:
			continue
		_check(model.skeleton != null and model.animation_player != null, "%s skeleton + AnimationPlayer" % id)
		var superhero := model.animator is SuperheroAnimator
		for clip in (SuperheroAnimator.superhero_clips() if superhero else required):
			_check(model.animation_player.has_animation(clip), "%s clip %s" % [id, clip])
		for action_id in ACTION_IDS:
			var spec := SuperheroAnimator.superhero_spec(action_id) if superhero else SkeletalAnimator.attack_spec(action_id)
			_check(model.animation_player.has_animation(spec[0]), "%s action %s -> %s" % [id, action_id, spec[0]])
		for clip in (SuperheroAnimator.S_LOOPED if superhero else SkeletalAnimator.LOOPED):
			if model.animation_player.has_animation(clip):
				_check(model.animation_player.get_animation(clip).loop_mode == Animation.LOOP_LINEAR, "%s %s loops" % [id, clip])
		_check(model.hand_attachment != null and model.hand_attachment.get_parent() == model.skeleton, "%s BoneAttachment3D on skeleton" % id)
		_check(model.hand_attachment != null and model.hand_attachment.bone_name == model.hand_bone and model.skeleton.find_bone(model.hand_bone) >= 0, "%s hand bone %s" % [id, model.hand_bone])
		var sword := player.get_node("Motor/ArmRig/Forearm/Sword") as Node3D
		var weapon_shown := (sword.get_node("Blade") as Node3D).visible
		for child in sword.get_children():
			if child is WeaponRig:
				weapon_shown = true
		_check(weapon_shown, "%s weapon (built-in blade or rig) still under Sword" % id)
		await _frames(2)
		await process_frame
		var grip := model.hand_attachment.global_transform.basis.orthonormalized() * model.grip_position
		var expected := model.hand_attachment.global_position + grip
		for child: Node in sword.get_children():
			if child is KatanaRig and (child as KatanaRig).is_visible_in_tree() and not model._right_palm.is_zero_approx():
				expected = model.palm_position(false)
				break
		_check(sword.global_position.distance_to(expected) < 0.02, "%s sword follows hand anchor (%.3f m off)" % [id, sword.global_position.distance_to(expected)])
		_check(sword.get_node("BladeBase").global_position.distance_to(sword.get_node("BladeTip").global_position) > 1.0, "%s trail markers keep blade length" % id)
		_check(not (player.get_node("Motor/ArmRig/UpperArm") as Node3D).visible, "%s procedural arm hidden" % id)
		for prop in model.skeleton.get_children():
			if prop is BoneAttachment3D and String(prop.name).begins_with("handslot"):
				for p in prop.get_children():
					_check(not (p as Node3D).visible, "%s pack prop %s hidden" % [id, p.name])
		_check(model.animator.current_clip == (SuperheroAnimator.S_IDLE if superhero else SkeletalAnimator.IDLE), "%s idles (%s)" % [id, model.animator.current_clip])

	# State -> clip on the last KayKit character (the Quaternius one has its own smoke).
	SkinRegistry.select(CharacterRegistry.get_def(&"nokori"), &"nokori_chibi")
	CharacterRegistry.apply_to(player, &"nokori")
	await _frames(4)
	var model := player.get_node("Motor/Body/CharModel") as SkeletalCharacterModel
	var animator := model.animator
	_key(player, KEY_W, true)
	await _frames(40)
	_check(animator.current_clip == SkeletalAnimator.RUN or animator.current_clip == SkeletalAnimator.WALK, "moving plays locomotion (%s)" % animator.current_clip)
	_key(player, KEY_W, false)
	await _frames(30)
	player.reset_player()
	player.motor.velocity = Vector3.ZERO
	await _frames(20)
	_check(animator.current_clip == SkeletalAnimator.IDLE, "stopped returns to idle (%s)" % animator.current_clip)
	player.emit_signal("landed", 6.0)
	await _frames(3)
	_check(animator.current_clip == SkeletalAnimator.LAND, "landing plays Jump_Land (%s)" % animator.current_clip)
	await _frames(30)
	_check(animator.current_clip == SkeletalAnimator.IDLE, "landing returns to idle (%s)" % animator.current_clip)
	_key(player, KEY_J, true)
	_key(player, KEY_J, false)
	var swing_clip := ""
	for i in 30:
		await physics_frame
		if String(player.get_state_label()).begins_with("attack:"):
			swing_clip = animator.current_clip
			break
	_check(swing_clip == SkeletalAnimator.SLICE_H[0], "light opener swings %s (got %s)" % [SkeletalAnimator.SLICE_H[0], swing_clip])
	await _frames(40)

	# Combat timing is identical with a rigged model on.
	var ticks := await _attack_ticks(player)
	_check(ticks == baseline_ticks, "attack length unchanged by model (%d vs %d ticks)" % [ticks, baseline_ticks])

	# Reactions and death.
	player.reset_player()
	await _frames(10)
	player.receive_enemy_attack({"damage": 1.0, "attacker_position": Vector3(0, 0, 4), "attacker_id": 0})
	await _frames(3)
	_check(String(player.get_state_label()) == "hitstun" and animator.current_clip == SkeletalAnimator.HIT, "hit reaction (%s / %s)" % [player.get_state_label(), animator.current_clip])
	player.reset_player()
	await _frames(10)
	player.receive_enemy_attack({"damage": 99999.0, "attacker_position": Vector3(0, 0, 4), "attacker_id": 0})
	await _frames(6)
	_check(String(player.get_state_label()) == "dead" and animator.current_clip == SkeletalAnimator.DEATH, "death clip (%s / %s)" % [player.get_state_label(), animator.current_clip])
	player.reset_player()
	await _frames(10)
	_check(animator.current_clip == SkeletalAnimator.IDLE, "respawn returns to idle (%s)" % animator.current_clip)

	# Swapping back to nothing restores the primitive arm.
	var arm_mesh := player.get_node("Motor/ArmRig/UpperArm") as Node3D
	model.get_parent().remove_child(model)
	model.free()
	_check(arm_mesh.visible, "freeing the model restores the procedural arm")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	print("CHARACTER_MODEL_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
