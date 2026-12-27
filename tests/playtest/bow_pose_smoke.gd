extends SceneTree

# Bow pose coherence: in every state the bow-holding hand, the bow grip and the draw hand move as one posture.
# Samples a light shot (press, release, recovery), a full draw, running and a dodge for each rigged fighter and
# fails when the left palm leaves the bow grip, the draw hand teleports, or an arm is raised while the bow hangs low.
#   godot --headless --path . --script res://tests/playtest/bow_pose_smoke.gd

const KEY_J := 74
const KEY_K := 75
const KEY_D := 68
const KEY_SPACE := 32
const MAX_GRIP_ERR_M := 0.05
const MAX_RIBBON_ANCHOR_ERR_M := 0.001
const MAX_SPEED := 24.0  # m/s relative to the body: a teleport (old bow placed 1.26 m off in one tick, about 75 m/s) fails; a shot raise peaks near 14-16 and the frame time jitters under CPU load, so the limit is loose
const MAX_LOW_BOW_M := 0.35  # bow grip may not trail the left palm by more than this vertically

var _failures: Array[String] = []
var _checks := 0
var _player: Node
var _arena: Node
var _marks: Dictionary = {}
var _verbose := false

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if _verbose or not condition:
		print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

## Fires after every other node processed (the frame's final pose); `process_frame` itself fires before them.
class Probe extends Node:
	signal done
	var delta := 1.0 / 60.0
	func _process(p_delta: float) -> void:
		delta = p_delta
		done.emit()

var _probe: Probe

func _tick() -> void:
	await physics_frame
	await _probe.done

func _mark(sk: Skeleton3D, bone: String) -> Node3D:
	var at := BoneAttachment3D.new()
	at.bone_name = bone
	sk.add_child(at)
	return at

func _sample(character: String) -> Dictionary:
	var model: SkeletalCharacterModel
	for node in _player.find_children("*", "Node3D", true, false):
		if node is SkeletalCharacterModel:
			model = node
	var rig := _player.get_node("Motor/ArmRig/Forearm/Sword/BowRig") as BowRig
	var sk := model.skeleton
	if not _marks.has(character):
		var ue := sk.find_bone("hand_l") >= 0
		_marks[character] = {
			"l": _mark(sk, "hand_l" if ue else model.offhand_bone),
			"r": _mark(sk, "hand_r" if ue else "handslot.r"),
			"fingers": [_mark(sk, "index_01_l"), _mark(sk, "middle_01_l"), _mark(sk, "ring_01_l"), _mark(sk, "pinky_01_l")] if ue else [],
		}
		await _tick()
	var marks: Dictionary = _marks[character]
	var palm := (marks["l"] as Node3D).global_position
	var fingers: Array = marks["fingers"]
	if not fingers.is_empty():
		palm = Vector3.ZERO
		for f in fingers:
			palm += (f as Node3D).global_position
		palm /= float(fingers.size())
	var base := rig.get_node_or_null(rig.trail_base) as Marker3D
	var tip := rig.get_node_or_null(rig.trail_tip) as Marker3D
	var trail := _player.get_node("SwordTrail") as SwordTrail
	var bound := base != null and tip != null and base.get_parent() == rig.bow.root and tip.get_parent() == rig.bow.root and trail._base == base and trail._tip == tip
	var anchor_error := INF
	if bound:
		anchor_error = maxf(base.global_position.distance_to(rig.bow.root.to_global(AshBowMesh.BOTTOM)),
			tip.global_position.distance_to(rig.bow.root.to_global(AshBowMesh.TOP)))
	return {
		"ribbon_bound": bound,
		"ribbon_anchor_error": anchor_error,
		"body": (_player.get_node("Motor") as Node3D).global_position,
		"l": palm,
		"r": (marks["r"] as Node3D).global_position,
		"grip": rig.bow.root.global_position,
		"draw": rig._draw_w,
	}

## Runs `ticks` ticks and checks the bow hand tracks the grip and nothing jumps between ticks.
func _watch(label: String, character: String, ticks: int) -> void:
	var prev: Dictionary = {}
	var worst_err := 0.0
	var worst_jump := 0.0
	var worst_low := 0.0
	var worst_ribbon_anchor := 0.0
	var live_binding := true
	for i in ticks:
		await _tick()
		var s: Dictionary = await _sample(character)
		var err := (s["l"] as Vector3).distance_to(s["grip"])
		worst_err = maxf(worst_err, err)
		worst_ribbon_anchor = maxf(worst_ribbon_anchor, float(s["ribbon_anchor_error"]))
		live_binding = live_binding and bool(s["ribbon_bound"])
		if not prev.is_empty():
			var shift: Vector3 = (s["body"] as Vector3) - (prev["body"] as Vector3)
			for k in ["l", "r", "grip"]:
				worst_jump = maxf(worst_jump, ((s[k] as Vector3) - (prev[k] as Vector3) - shift).length() / maxf(_probe.delta, 0.001))
		if _verbose:
			print("  %s %s l=%s r=%s grip=%s body=%s w=%.2f" % [character, label, s["l"], s["r"], s["grip"], s["body"], s["draw"]])
		prev = s
	_check(worst_err <= MAX_GRIP_ERR_M, "%s %s: bow grip stays at the left hand (worst %.3f m)" % [character, label, worst_err])
	_check(worst_jump <= MAX_SPEED, "%s %s: hands and bow move continuously (worst %.1f m/s)" % [character, label, worst_jump])
	_check(worst_low <= MAX_LOW_BOW_M, "%s %s: bow never hangs low (%.3f)" % [character, label, worst_low])
	_check(live_binding and worst_ribbon_anchor <= MAX_RIBBON_ANCHOR_ERR_M,
		"%s %s: both sampled ribbon markers ride the actual rendered bow (worst %.6f m)" % [character, label, worst_ribbon_anchor])

func _run() -> void:
	IsolatedUserConfig.begin("bow_pose_smoke")
	_verbose = OS.get_cmdline_user_args().has("verbose")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	_arena.ready_ok = false
	_probe = Probe.new()
	_probe.process_priority = 100000
	root.add_child(_probe)
	for i in 12:
		await _tick()
	_player = _arena.player
	for id in CharacterRegistry.ids():
		var character := String(id)
		CharacterRegistry.apply_to(_player, StringName(character))
		_player.set_loadout(WeaponRegistry.build_loadout([&"bow"]))
		_player.reset_player()
		_player.set("_invuln_left", 100000)
		_player.get_node("Motor").global_position = Vector3(0, 0.9, 0)
		for i in 60:
			await _tick()
		await _watch("idle", character, 20)
		_key(KEY_J, true)
		_key(KEY_J, false)
		await _watch("light shot", character, 40)
		for i in 30:
			await _tick()
		_key(KEY_K, true)
		await _watch("draw", character, 60)
		_key(KEY_K, false)
		await _watch("release", character, 30)
		for i in 30:
			await _tick()
		_key(KEY_D, true)
		await _watch("run", character, 60)
		_key(KEY_D, false)
		_key(KEY_SPACE, true)
		_key(KEY_SPACE, false)
		await _watch("dodge", character, 40)
	await _carry_switch()
	await _display_anchors()
	IsolatedUserConfig.end()
	print("BOW_POSE_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)


func _carry_switch() -> void:
	_player.set_loadout(WeaponRegistry.build_loadout([&"bow", &"katana"]))
	_player.reset_player()
	_player.get_node("Motor").global_position = Vector3(0.0, 0.9, 0.0)
	var model := _player.get_node("Motor/Body/CharModel") as SkeletalCharacterModel
	for i: int in 8:
		await _tick()
	_check(_player.active_weapon().id == &"bow" and model.bow_pose.carry, "equipped Bow poses the carry arm")
	var bow := _player.get_node("Motor/ArmRig/Forearm/Sword/BowRig") as BowRig
	var ribbon := _player.get_node("SwordTrail") as SwordTrail
	var original_base := bow.get_node_or_null(bow.trail_base) as Marker3D
	var original_tip := bow.get_node_or_null(bow.trail_tip) as Marker3D
	_check(ribbon._base == original_base and ribbon._tip == original_tip, "equipped bow binds the existing moved markers exactly once")
	var bow_palm_x := model.skeleton.to_local(model.palm_position(true)).x
	_key(KEY_TAB, true)
	_key(KEY_TAB, false)
	for i: int in 22:
		await _tick()
	_check(_player.active_weapon().id == &"katana" and not model.bow_pose.carry and not model.bow_pose.active, "hidden Bow never reattaches its carry pose after a slot switch")
	_check(ribbon._base != original_base and ribbon._tip != original_tip, "different weapon releases both bow marker references")
	var relaxed_x := model.skeleton.to_local(model.palm_position(true)).x
	_check(bow_palm_x - relaxed_x > 0.08, "actual bow carry shifts the whole hand clear of the body (%.3f skeleton units)" % (bow_palm_x - relaxed_x))
	_key(KEY_TAB, true)
	_key(KEY_TAB, false)
	for i: int in 8:
		await _tick()
	_check(_player.active_weapon().id == &"bow" and model.bow_pose.carry, "switching back to Bow resumes its carry pose")
	_check(ribbon._base == original_base and ribbon._tip == original_tip, "re-equipping resolves the same two bow-model anchors")

func _display_anchors() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var display := preload("res://game/weapons/bow/bow_rig.tscn").instantiate() as BowRig
	holder.add_child(display)
	display.prepare_for_display()
	holder.position = Vector3(1.0, 2.0, 0.3)
	holder.rotation_degrees = Vector3(15.0, -40.0, 25.0)
	await _tick()
	var base := display.get_node_or_null(display.trail_base) as Marker3D
	var tip := display.get_node_or_null(display.trail_tip) as Marker3D
	_check(base != null and tip != null and base.get_parent() == display.bow.root and tip.get_parent() == display.bow.root
		and base.global_position.distance_to(display.bow.root.to_global(AshBowMesh.BOTTOM)) <= MAX_RIBBON_ANCHOR_ERR_M
		and tip.global_position.distance_to(display.bow.root.to_global(AshBowMesh.TOP)) <= MAX_RIBBON_ANCHOR_ERR_M,
		"stationary armory turntable markers share the actual displayed bow under rotation")
	holder.queue_free()
