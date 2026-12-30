extends SmokeBase
# The visible body follows the gauntlet chain on a real player: light_1 left punch, light_2 right punch, light_3 right-leg
# high kick, light_4 left-leg spin kick, axe kick = heel raised overhead, uppercut = right arm rising.
# Bones are read as drawn (skeleton_updated, after the pose layer), in skeleton space.
#   godot --headless --path . --script res://tests/playtest/gauntlet_body_smoke.gd

const PLAYER := preload("res://game/player/player_combat.tscn")
const KEY_H_HEAVY := 75
const BONES: Array[String] = ["hand_l", "hand_r", "foot_l", "foot_r", "pelvis"]
const CHIBI_SKINS := {&"ronin": &"ronin_chibi", &"kagari": &"kagari_chibi"}

var _bones: Array[String] = BONES
var _player: Node3D
var _skel: Skeleton3D
var _anim: SkeletalAnimator
var _drawn := {}
var _rest := {}
## Per bone: largest distance from the idle pose, and highest point above it, while the current action runs.
var _reach := {}
var _lift := {}


func _run() -> void:
	IsolatedUserConfig.begin("gauntlet_body")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	_static_checks()
	if await _spawn(&"ronin", &"ashcroft_plate"):
		await _chain_checks()
	await _kaykit_checks()
	IsolatedUserConfig.end()
	_finish("GAUNTLET_BODY_SMOKE")


func _static_checks() -> void:
	var jab := SuperheroAnimator.superhero_spec("gauntlets_light_1")
	var cross := SuperheroAnimator.superhero_spec("gauntlets_light_2")
	_check(jab[0] == "Punch_Jab" and cross[0] == "Punch_Cross", "light_1 / light_2 pick the jab and cross clips")
	for id in [&"gauntlets_light_3", &"gauntlets_light_4", &"gauntlets_chain_axe_kick", &"gauntlets_chain_uppercut"]:
		_check(SkeletalAnimator.CHAIN_POSES.has(id) and SkeletalAnimator.LAUNCH_POSES.has(SkeletalAnimator.CHAIN_POSES[id]), "%s has a body pose style" % id)


func _spawn(fighter: StringName, skin_id: StringName) -> bool:
	if is_instance_valid(_player):
		_player.queue_free()
		await _frames(4)
	_drawn.clear()
	_rest.clear()
	var skin := SkinRegistry.get_skin(skin_id)
	_check(skin != null, "%s fixture is registered" % skin_id)
	if skin == null:
		return false
	_player = PLAYER.instantiate()
	root.add_child(_player)
	CharacterRegistry.apply_to(_player, fighter, skin)
	var equipped: bool = _player.set_loadout(WeaponRegistry.build_loadout([&"gauntlets", &"katana"]))
	_check(equipped, "%s equips gauntlets" % skin_id)
	if not equipped:
		return false
	input_target = _player
	await _frames(12)
	var model := _player.get_node_or_null("Motor/Body/CharModel") as SkeletalCharacterModel
	var uses_fixture := model != null and model.scene_file_path == skin.model_scene.resource_path \
		and model.animator != null and model.skeleton != null
	_check(uses_fixture, "%s wears the rigged fixture" % skin_id)
	if not uses_fixture:
		return false
	_anim = model.animator
	_skel = model.skeleton
	for bone: String in _bones:
		if _skel.find_bone(bone) < 0:
			_check(false, "%s has bone %s" % [skin_id, bone])
			return false
	_skel.skeleton_updated.connect(_record)
	await _frames(20)
	await process_frame
	_rest = _drawn.duplicate()
	return true


func _record() -> void:
	for n in _bones:
		var b := _skel.find_bone(n)
		if b >= 0:
			_drawn[n] = _skel.get_bone_global_pose(b).origin


## Runs `action_id` to its end and records reach / lift of every bone relative to idle around its strike window.
func _watch(action_id: StringName, queue_key := -1) -> bool:
	_reach.clear()
	_lift.clear()
	var seen := false
	var queued := queue_key < 0
	for i in 90:
		await physics_frame
		await process_frame
		var action: CombatAction = _player.action_runner.current_action
		var now := action != null and action.action_id == action_id
		if now:
			seen = true
			if not queued and float(_player.action_runner.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND >= action.startup_seconds + action.active_seconds * 0.5:
				queued = true
				_tap(queue_key)
			var t := float(_player.action_runner.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND
			var in_strike := t >= action.startup_seconds * 0.6 and t <= action.startup_seconds + action.active_seconds + 0.08
			for n in _bones:
				if in_strike and _drawn.has(n) and _rest.has(n):
					var d: Vector3 = (_drawn[n] as Vector3) - (_rest[n] as Vector3)
					_reach[n] = maxf(float(_reach.get(n, 0.0)), d.length())
					_lift[n] = maxf(float(_lift.get(n, 0.0)), d.y)
		elif seen:
			break
	return seen


func _chain_checks() -> void:
	_tap(KEY_J)
	_check(await _watch(&"gauntlets_light_1", KEY_J), "light_1 ran")
	_check(float(_reach["hand_l"]) > float(_reach["hand_r"]) + 0.1 and _reach["hand_l"] > 0.25, "light_1 punches with the LEFT hand (l %.2f, r %.2f)" % [_reach["hand_l"], _reach["hand_r"]])
	_tap(KEY_J)
	_check(await _watch(&"gauntlets_light_2", KEY_J), "light_2 ran")
	_check(float(_reach["hand_r"]) > float(_reach["hand_l"]) + 0.1 and _reach["hand_r"] > 0.25, "light_2 punches with the RIGHT hand (l %.2f, r %.2f)" % [_reach["hand_l"], _reach["hand_r"]])
	_tap(KEY_J)
	_check(await _watch(&"gauntlets_light_3", KEY_J), "light_3 ran")
	_check(float(_lift["foot_r"]) > 0.45 and float(_lift["foot_l"]) < 0.2, "light_3 high kick: right foot up %.2f, left planted %.2f" % [_lift["foot_r"], _lift["foot_l"]])
	_check(_anim.pose_layer.launcher_leg == Vector3.ZERO, "kick pose released after light_3")
	_tap(KEY_J)
	_check(await _watch(&"gauntlets_light_4"), "light_4 ran")
	_check(float(_reach["foot_l"]) > 0.4 and float(_lift["foot_r"]) < 0.2, "light_4 spin kick: left foot swings %.2f, right planted %.2f" % [_reach["foot_l"], _lift["foot_r"]])
	await _frames(90)
	# axe kick: J J J H
	for id in [&"gauntlets_light_1", &"gauntlets_light_2", &"gauntlets_light_3"]:
		_tap(KEY_J)
		await _wait_strike(id)
	_tap(KEY_H_HEAVY)
	_check(await _watch(&"gauntlets_chain_axe_kick"), "axe kick ran")
	_check(float(_lift["foot_r"]) > 0.8 and float(_lift["foot_l"]) < 0.2, "axe kick: right heel raised overhead %.2f, left planted %.2f" % [_lift["foot_r"], _lift["foot_l"]])
	await _frames(90)
	# uppercut: J J H
	for id in [&"gauntlets_light_1", &"gauntlets_light_2"]:
		_tap(KEY_J)
		await _wait_strike(id)
	_tap(KEY_H_HEAVY)
	_check(await _watch(&"gauntlets_chain_uppercut"), "uppercut ran")
	_check(float(_lift["hand_r"]) > 0.35, "uppercut: right hand rises %.2f" % _lift["hand_r"])
	_check(float(_lift["foot_r"]) < 0.2 and float(_lift["foot_l"]) < 0.2, "uppercut keeps both feet down")


func _wait_strike(action_id: StringName) -> void:
	for i in 60:
		await physics_frame
		var action: CombatAction = _player.action_runner.current_action
		if action != null and action.action_id == action_id:
			var elapsed := float(_player.action_runner.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND
			if elapsed >= action.startup_seconds + action.active_seconds * 0.5:
				return


## The chibi (KayKit) skins open with the same hands as the reference body: left jab, then right cross.
func _kaykit_checks() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_bones = ["hand.l", "hand.r"]
	for fighter: StringName in CHIBI_SKINS:
		var skin_id: StringName = CHIBI_SKINS[fighter]
		if not await _spawn(fighter, skin_id):
			continue
		_tap(KEY_J)
		for row: Array in [[&"gauntlets_light_1", "hand.l", "hand.r"], [&"gauntlets_light_2", "hand.r", "hand.l"]]:
			var ran := await _watch(row[0], KEY_J if row[0] == &"gauntlets_light_1" else -1)
			_check(ran and float(_reach.get(row[1], 0.0)) > float(_reach.get(row[2], 0.0)) + 0.1, "%s %s leads with %s (%.2f vs %.2f)" % [skin_id, row[0], row[1], _reach.get(row[1], 0.0), _reach.get(row[2], 0.0)])
		await _frames(60)
