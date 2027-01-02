extends "res://tests/playtest/support/r2_training_harness.gd"
## Inspect real cast meshes, not VFX status flags. Actual input, stock skill runner and native receiver.
const WEAPONS: Array[StringName] = [&"katana", &"gauntlets", &"twin_blades", &"chain_whip", &"bow"]
const SEED_VALUE := 61
var _receipts: Array[Dictionary] = []

func _record(_action: CombatAction, events: Array[Dictionary]) -> void:
	for event: Dictionary in events:
		if float(event.get("health_before", 0.0)) > float(event.get("health_after", 0.0)):
			_receipts.append(event)

func _visible_mesh(fx: Node3D, path: String) -> MeshInstance3D:
	var mesh: MeshInstance3D = fx.get_node_or_null(path) as MeshInstance3D
	return mesh if is_instance_valid(mesh) and mesh.is_visible_in_tree() and mesh.mesh != null else null

func _case(weapon: StringName, slot: int, alt: bool, target: bool = false) -> void:
	var choices: Dictionary = {weapon: AshR2SkillCatalog.alternate_id(weapon)} if alt else {}
	await _open_prototype([weapon], choices, SEED_VALUE, true)
	_place_player(Vector3.ZERO)
	var foe: Node3D
	if target:
		foe = _spawn_prototype_enemy(&"elite", Vector3(0, 0, -1.0))
	await _frames(3)
	var fx: Node3D = _player.get_node("SkillFx")
	var skill: AshSkillDef = _player.skills.skill(slot)
	_receipts.clear()
	_player.melee_hits_confirmed.connect(_record)
	var saw_cast := false
	var saw_cue := false
	var no_floor := true
	var at_hand := true
	var no_phantom := true
	var reached_contact := false
	var clean_exit := true
	_tap(KEY_SEMICOLON if slot == 0 else KEY_P)
	for tick: int in 105:
		await physics_frame
		fx.call("_process", 0.0)
		var cast: AshSkillDef = _player.skills.casting()
		var is_cast: bool = cast != null and cast.id == skill.id
		var hand: MeshInstance3D = _visible_mesh(fx, "SkillHand0")
		var rail: MeshInstance3D = _visible_mesh(fx, "R2Rail0")
		var contact: MeshInstance3D = _visible_mesh(fx, "SkillContact")
		var motor_position: Vector3 = _player.motor.global_position
		if contact != null:
			reached_contact = true
			no_phantom = no_phantom and not _receipts.is_empty() and is_instance_valid(foe)
			if is_instance_valid(foe):
				no_phantom = no_phantom and contact.global_position.distance_to(foe.global_position) < 1.65
		if not is_cast:
			if saw_cast:
				clean_exit = clean_exit and hand == null and rail == null
			continue
		saw_cast = true
		saw_cue = saw_cue or hand != null or rail != null
		if hand != null:
			at_hand = at_hand and hand.global_position.distance_to(motor_position) < 2.3 and hand.global_position.y > motor_position.y - 0.4
		# Floor contours authoritatively fail on the old product (torus, strip or flat ArrayMesh).
		for child: Node in fx.get_children():
			var mesh: MeshInstance3D = child as MeshInstance3D
			if mesh != null and mesh.is_visible_in_tree() and mesh.mesh != null:
				no_floor = no_floor and not mesh.mesh is TorusMesh and mesh.global_position.y > motor_position.y - 0.6
	var label: String = "%s %s" % [skill.id, "hit" if target else "whiff"]
	_check(saw_cast, "%s actual equipped cast" % label)
	_check(no_floor, "%s never shows a floor reach, strip or sample contour" % label)
	_check(saw_cue and at_hand and clean_exit, "%s visible weapon/muzzle-bound cue, no stale mesh" % label)
	_check(no_phantom and reached_contact == target and (not _receipts.is_empty()) == target, "%s contact accent only after actual positive damage" % label)
	await _close_arena()

## The style selection is weapon-owned authored data, not shared weapon identity switches.
func _check_authored_gestures() -> void:
	var paired_tints: Array[Color] = [Color(1.0, 0.38, 0.12), Color(0.22, 0.78, 1.0)]
	for i: int in WEAPONS.size():
		var def: WeaponDef = WeaponRegistry.get_def(WEAPONS[i])
		var authored: Variant = def.get("skill_gesture")
		var tints: Variant = def.get("skill_gesture_tints")
		var expected_tints: Array[Color] = []
		if i == 2:
			expected_tints = paired_tints
		_check(authored is int and int(authored) == i and tints is Array and tints == expected_tints,
			"%s has its own authored gesture and tints, defaults only where intended" % def.id)
		var copy: WeaponDef = def.duplicate() as WeaponDef
		_check(copy.get("skill_gesture") == authored and copy.get("skill_gesture_tints") == tints,
			"%s presentation survives resource copy" % def.id)

func _run() -> void:
	IsolatedUserConfig.begin("w5_skill_visual_cue")
	InputSettings.reset_to_defaults()
	_check_authored_gestures()
	for weapon: StringName in WEAPONS:
		await _case(weapon, 0, false)
		await _case(weapon, 1, false)
		await _case(weapon, AshR2SkillCatalog.alternate_slot(weapon), true)
	await _case(&"gauntlets", 1, false, true)
	IsolatedUserConfig.end()
	_finish("W5_SKILL_VISUAL_CUE")
