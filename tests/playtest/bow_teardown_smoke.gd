extends SmokeBase
## Real arena Restart and return to Menu while carrying/drawing Bow, plus a late
## skeleton signal after the old view detached but its nodes are still alive.

class TransformErrors extends Logger:
	var count: int = 0
	func _log_error(function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array) -> void:
		if error_type != Logger.ERROR_TYPE_WARNING and function == "get_global_transform" and (code + rationale).contains("is_inside_tree"):
			count += 1

var _errors := TransformErrors.new()

func _run() -> void:
	OS.add_logger(_errors)
	IsolatedUserConfig.begin("bow_teardown")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	for fighter: StringName in [&"ronin", &"kagari"]:
		for slots: Array in [[&"bow", &"katana"], [&"katana", &"bow"]]:
			await _trial(fighter, slots)
	_check(_errors.count == 0, "no detached global-transform reads in Bow lifecycle (%d errors)" % _errors.count)
	IsolatedUserConfig.end()
	OS.remove_logger(_errors)
	_finish("bow_teardown")

func _trial(fighter: StringName, slots: Array) -> void:
	var tag := "%s %s" % [fighter, slots]
	CharacterRegistry.select(fighter)
	_check(WeaponRegistry.save_loadout(slots), "%s persisted isolated fixture loadout" % tag)
	change_scene_to_file(PlaytestSession.ARENA_SCENE)
	await scene_changed
	await _frames(12)
	var arena: Node = current_scene
	var rig: BowRig = await _equip_bow(slots)
	var model: SkeletalCharacterModel = rig._model if rig != null else null
	_check(_attached(rig), "%s Bow live at its palm before restart" % tag)
	if not is_instance_valid(model):
		return
	# Real late notification over Skeleton3D's existing subscription. No rig methods called
	# by this fixture: the off-hand pivot and whole body leave in two independent transitions.
	var skeleton: Skeleton3D = model.skeleton
	var palm: BoneAttachment3D = model.offhand_attachment
	var before: int = _errors.count
	skeleton.remove_child(palm)
	skeleton.skeleton_updated.emit()
	_check(_errors.count == before, "%s detached palm cannot be read by skeleton callback" % tag)
	skeleton.add_child(palm)
	await _frames(5)
	var body: Node = model.get_parent()
	before = _errors.count
	body.remove_child(model)
	skeleton.skeleton_updated.emit()
	_check(_errors.count == before, "%s detached skeleton cannot be read by a late update" % tag)
	body.add_child(model)
	await _frames(28)
	_check(_attached(rig), "%s live Bow reattaches after the model returns" % tag)

	_key(KEY_K, true)
	await _frames(18)
	_check(rig._draw_w > 0.5, "%s restart while actively drawing" % tag)
	before = _errors.count
	arena.call("restart")
	await scene_changed
	_check(current_scene != arena and current_scene.scene_file_path == PlaytestSession.ARENA_SCENE, "%s real restart loads fresh arena" % tag)
	await _frames(12)
	rig = await _equip_bow(slots)
	_check(_attached(rig), "%s Bow palm fit restored in the restarted arena" % tag)
	_check(_errors.count == before, "%s restart produces no detached transforms" % tag)

	_tap(KEY_TAB)
	await _frames(25)
	model = current_scene.player.get_node("Motor/Body/CharModel") as SkeletalCharacterModel
	_check(current_scene.player.active_weapon().id == &"katana" and not model.bow_pose.carry, "%s inactive Bow does not drive the pose" % tag)
	_tap(KEY_TAB)
	await _frames(12)
	_check(_attached(rig), "%s switching back refits Bow" % tag)
	before = _errors.count
	current_scene.call("_to_menu")
	await scene_changed
	await _frames(6)
	_check(current_scene.scene_file_path == PlaytestSession.MENU_SCENE and _errors.count == before, "%s real return to Menu has no detached transforms" % tag)

func _equip_bow(slots: Array) -> BowRig:
	input_target = current_scene.player
	if slots[0] != &"bow":
		_tap(KEY_TAB)
		await _frames(12)
	return input_target.find_child("BowRig", true, false) as BowRig

static func _attached(rig: BowRig) -> bool:
	return rig != null and rig.is_visible_in_tree() and rig._bow_local_valid and is_instance_valid(rig._model) and rig.bow.root.global_position.distance_to(rig._model.palm_position(true)) < 0.007
