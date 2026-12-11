extends SceneTree

# Bow grip realism on every rigged character: idle/carried and full draw. Reads the world-space result (bone
# attachments and the bow model) after the pose ran: the bow grip sits in the left palm, the limbs stay near
# vertical, the string side faces the body, and the draw hand holds the nocked string.
#   godot --headless --path . --script res://tests/playtest/bow_grip_smoke.gd

const KEY_K := 75
const MAX_TILT_DEG := 12.0
const MAX_GRIP_ERR_M := 0.03
const MAX_STRING_HAND_M := 0.12

var _failures: Array[String] = []
var _checks := 0
var _player: Node
var _arena: Node
var _marks: Dictionary = {}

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

func _mark(sk: Skeleton3D, bone: String) -> Node3D:
	if sk.find_bone(bone) < 0:
		return null
	var at := BoneAttachment3D.new()
	at.bone_name = bone
	sk.add_child(at)
	return at

func _pos(node: Node3D) -> Vector3:
	return node.global_position if node != null else Vector3.ZERO

func _measure(tag: String, character: String, drawn: bool) -> void:
	var model: SkeletalCharacterModel
	for node in _player.find_children("*", "Node3D", true, false):
		if node is SkeletalCharacterModel:
			model = node
	var rig := _player.get_node("Motor/ArmRig/Forearm/Sword/BowRig") as BowRig
	var sk := model.skeleton
	if not _marks.has(character):
		var ue := sk.find_bone("hand_l") >= 0
		_marks[character] = {
			"hand": _mark(sk, "hand_l" if ue else model.offhand_bone),
			"right": _mark(sk, "hand_r" if ue else "handslot.r"),
			"fingers": [_mark(sk, "index_01_l"), _mark(sk, "middle_01_l"), _mark(sk, "ring_01_l"), _mark(sk, "pinky_01_l")] if ue else [],
		}
		await _frames(3)
	var marks: Dictionary = _marks[character]
	var palm := _pos(marks["hand"])
	var fingers: Array = marks["fingers"]
	if not fingers.is_empty():
		var sum := Vector3.ZERO
		for f in fingers:
			sum += _pos(f)
		palm = sum / float(fingers.size())
	var grip := rig.bow.root.global_position
	var limb_axis := rig.bow.root.global_basis.y.normalized()
	var string_side := -rig.bow.root.global_basis.x.normalized()
	var body: Vector3 = (_player.get_node("Motor") as Node3D).global_position
	var to_body := Vector3(body.x - grip.x, 0.0, body.z - grip.z).normalized()
	var tilt := rad_to_deg(acos(clampf(limb_axis.y, -1.0, 1.0)))
	var grip_err := palm.distance_to(grip)
	# Palm estimate is the finger-root mean; the rig puts the grip at 90% of it, so allow that gap.
	_check(grip_err <= MAX_GRIP_ERR_M + (0.012 if not fingers.is_empty() else 0.0), "%s %s: grip at the left palm (%.3f m)" % [character, tag, grip_err])
	_check(tilt <= MAX_TILT_DEG, "%s %s: limbs near vertical (%.1f deg)" % [character, tag, tilt])
	_check(string_side.dot(to_body) > 0.6, "%s %s: string side faces the body (%.2f)" % [character, tag, string_side.dot(to_body)])
	if drawn:
		var motor := _player.get_node("Motor")
		var facing := Vector3(motor.facing.x, 0.0, motor.facing.z).normalized()
		var aim := rig.bow.root.global_basis.x.normalized()
		var nock := rig.bow.root.global_transform * rig.bow.nock_position()
		var right := _pos(marks["right"])
		var right_palm := right
		_check(aim.dot(facing) > 0.95, "%s %s: bow aims along the facing (%.2f)" % [character, tag, aim.dot(facing)])
		_check(right.distance_to(nock) <= MAX_STRING_HAND_M, "%s %s: draw hand holds the nocked string (%.3f m)" % [character, tag, right.distance_to(nock)])
		_check(nock.y > body.y + 0.2 and right_palm.y > body.y, "%s %s: string pulled up to face height" % [character, tag])

func _run() -> void:
	CharacterRegistry.config_path = "user://bow_grip_smoke.cfg"
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	_arena.ready_ok = false
	await _frames(12)
	_player = _arena.player
	for character in ["ronin", "warden"]:
		CharacterRegistry.apply_to(_player, StringName(character))
		_player.set_loadout(WeaponRegistry.build_loadout([&"bow"]))
		_player.reset_player()
		_player.get_node("Motor").global_position = Vector3(0, 0.9, 0)
		await _frames(60)
		await _measure("idle", character, false)
		_key(KEY_K, true)
		await _frames(90)
		await _measure("full draw", character, true)
		_key(KEY_K, false)
		await _frames(40)
	DirAccess.remove_absolute("user://bow_grip_smoke.cfg")
	print("BOW_GRIP_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
