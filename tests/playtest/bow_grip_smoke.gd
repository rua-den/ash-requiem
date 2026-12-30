extends SceneTree

# Bow grip realism on current and archived bodies: idle/carried and full draw. Reads the world-space result (bone
# attachments and the bow model) after the pose ran: the bow grip sits in the left palm, the limbs stay near
# vertical, the string side faces the body, and the draw hand holds the nocked string.
#   godot --headless --path . --script res://tests/playtest/bow_grip_smoke.gd

const KEY_K := 75
const MAX_TILT_DEG := 12.0
const MAX_GRIP_ERR_M := 0.03
const MAX_STRING_HAND_M := 0.12
const BOW_PATH := "Motor/ArmRig/Forearm/Sword/BowRig"
const ARCHIVED_BODIES := {
	&"ronin": [&"ashcroft_plate", &"ronin_chibi"],
	&"kagari": [&"kagari_hood", &"kagari_chibi"],
}

var _failures: Array[String] = []
var _checks := 0
var _player: Node
var _arena: Node

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

func _fingers(skeleton: Skeleton3D, side: String) -> Array[BoneAttachment3D]:
	var fingers: Array[BoneAttachment3D] = []
	for finger: String in ["index", "middle", "ring", "pinky"]:
		var bone := "%s_01_%s" % [finger, side]
		if skeleton.find_bone(bone) >= 0:
			var probe := BoneAttachment3D.new()
			probe.bone_name = bone
			skeleton.add_child(probe)
			fingers.append(probe)
	return fingers

func _palm(hand: BoneAttachment3D, fingers: Array[BoneAttachment3D]) -> Vector3:
	if fingers.is_empty():
		return hand.global_position
	var sum := Vector3.ZERO
	for finger in fingers:
		sum += finger.global_position
	return sum / float(fingers.size())

func _measure(label: String, model: SkeletalCharacterModel, left: Array[BoneAttachment3D],
		right: Array[BoneAttachment3D], drawn: bool) -> void:
	var rig := _player.get_node(BOW_PATH) as BowRig
	var palm := _palm(model.offhand_attachment, left)
	var grip := rig.bow.root.global_position
	var limb_axis := rig.bow.root.global_basis.y.normalized()
	var string_side := -rig.bow.root.global_basis.x.normalized()
	var body: Vector3 = (_player.get_node("Motor") as Node3D).global_position
	var to_body := Vector3(body.x - grip.x, 0.0, body.z - grip.z).normalized()
	var tilt := rad_to_deg(acos(clampf(limb_axis.y, -1.0, 1.0)))
	var grip_err := palm.distance_to(grip)
	# Palm estimate is the finger-root mean; the rig puts the grip at 90% of it, so allow that gap.
	_check(grip_err <= MAX_GRIP_ERR_M + (0.012 if not left.is_empty() else 0.0), "%s: grip at the left palm (%.3f m)" % [label, grip_err])
	_check(tilt <= MAX_TILT_DEG, "%s: limbs near vertical (%.1f deg)" % [label, tilt])
	_check(string_side.dot(to_body) > 0.6, "%s: string side faces the body (%.2f)" % [label, string_side.dot(to_body)])
	if drawn:
		var motor := _player.get_node("Motor")
		var facing := Vector3(motor.facing.x, 0.0, motor.facing.z).normalized()
		var aim := rig.bow.root.global_basis.x.normalized()
		var local_nock := rig.bow.arrow.position
		var nock := rig.bow.root.global_transform * local_nock
		var right_palm := _palm(model.hand_attachment, right)
		var right_slot_error := model.hand_attachment.global_position.distance_to(nock)
		var right_palm_error := right_palm.distance_to(nock)
		_check(rig.bow.arrow.visible and absf(-AshBowMesh.BELLY - BowRig.DRAW_MAX_M - local_nock.x) <= 0.004, "%s: arrow is visible at maximum draw" % label)
		_check(aim.dot(facing) > 0.95, "%s: bow aims along the facing (%.2f)" % [label, aim.dot(facing)])
		_check(right_slot_error <= MAX_STRING_HAND_M, "%s: nocked string is within reach of the draw hand (%.3f m)" % [label, right_slot_error])
		_check(right_palm_error <= MAX_GRIP_ERR_M, "%s: nocked string sits in the draw palm (%.3f m)" % [label, right_palm_error])
		_check(nock.y > body.y + 0.2 and right_palm.y > body.y, "%s: string pulled up to face height" % label)

func _exercise(id: StringName, archived: SkinDef = null) -> void:
	var skin := archived if archived != null else SkinRegistry.get_skin(CharacterRegistry.get_def(id).default_skin)
	CharacterRegistry.apply_to(_player, id, archived)
	var model := _player.get_node_or_null("Motor/Body/CharModel") as SkeletalCharacterModel
	var uses_skin := model != null and model.scene_file_path == skin.model_scene.resource_path and model.bow_pose != null
	_check(uses_skin, "%s wears the rigged bow fixture" % skin.id)
	if not uses_skin:
		return
	var left := _fingers(model.skeleton, "l")
	var right := _fingers(model.skeleton, "r")
	if skin.model_family == SkinDef.FAMILY_QUATERNIUS:
		_check(left.size() == 4 and right.size() == 4, "%s has finger probes for both palms" % skin.id)
	var equipped: bool = _player.set_loadout(WeaponRegistry.build_loadout([&"bow"]))
	_check(equipped and _player.has_node(BOW_PATH), "%s equips a bow" % skin.id)
	if not equipped or not _player.has_node(BOW_PATH):
		return
	_player.reset_player()
	_player.get_node("Motor").global_position = Vector3(0, 0.9, 0)
	await _frames(60)
	_measure("%s idle" % skin.id, model, left, right, false)
	_key(KEY_K, true)
	await _frames(90)
	_measure("%s full draw" % skin.id, model, left, right, true)
	_key(KEY_K, false)
	await _frames(40)

func _run() -> void:
	IsolatedUserConfig.begin("bow_grip_smoke")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	_arena.ready_ok = false
	await _frames(12)
	_player = _arena.player
	for id: StringName in CharacterRegistry.ids():
		await _exercise(id)
		for skin_id: StringName in ARCHIVED_BODIES.get(id, []):
			var skin := SkinRegistry.get_skin(skin_id)
			_check(skin != null, "%s archived fixture is registered" % skin_id)
			if skin != null:
				await _exercise(id, skin)
	IsolatedUserConfig.end()
	print("BOW_GRIP_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
