extends Node3D
## B01C. Gameplay has already committed the seal before this runs; the scene only shows it and never
## touches the save, so it can be skipped, interrupted or replayed freely. Everything is a function of one
## clock (`seek`), and `finish` puts back whatever the scene borrowed from the arena.
const Layout := preload("res://game/campaign/veyr/terrain/layout.gd")
const BOSS := preload("res://game/campaign/maps/map_two_boss.tscn")
const Pose := preload("res://game/campaign/veyr/seal/pose.gd")
const SealMesh := preload("res://game/campaign/veyr/seal/seal_mesh.gd")
const StillGate := preload("res://game/campaign/veyr/seal/still_gate.gd")
const KNEEL_CLIP := "Kneel"
## Where the baked enemy swords point while the rig idles (rig space); CARRY in enemy_model_bake.gd.
const CARRIED := Vector3(-0.34, 0.74, 0.58)
const LEGS: Array[String] = ["thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r", "ball_l", "ball_r"]
const KANE_KNEEL_CLIP := "Fixing_Kneeling"
const KANE_KNEEL_AT := 2.0

const LENGTH := 9.6
## Beat marks, seconds. The kneel and the falling standard run from 0.
const DRAW_AT := 1.0
const DRAWN_AT := 1.9 ## the seal is in his hand at the chest
const RESTS_AT := 3.5 ## the seal touches the stone
const RELEASE_AT := 4.1 ## his hand starts to leave
const WITHDRAWN_AT := 4.9
const GRASP_AT := 5.6 ## Kane's hand closes on it
const TAKEN_AT := 6.5
const FREEZE_AT := 7.7
const CHAPTER_LINE := "SEAL I   /   Varkhan lowers the standard"

## Staging, metres. SEAL_SPOT is from the standard; the gate stands at the right edge of the court.
const SEAL_SPOT := Vector3(0.0, 0.0, 3.2)
## Clear of the court wall, so the passage is open behind it.
const GATE_SPOT := Vector3(6.6, 0.0, -0.5)
const GATE_YAW := PI * 0.25
const GRIP := 0.17 ## the seal rides this far ahead of his palm, so the fist does not cover it
const BOSS_REACH := 1.12 ## seal ahead of Varkhan's feet
const BOSS_SIDE := 1.05 ## and towards his free (left) hand
const KANE_AHEAD := 0.82
const KANE_SIDE := 0.22
const BOOM := AshCombatCamera.NOMINAL_BOOM

var clock := 0.0
var finished := false
var seal: MeshInstance3D
var captions: CanvasLayer
var chapter: Label
var _blade_axis := Vector3.ZERO ## hand space
var _blade_tip := Vector3.ZERO ## hand space
var _floor := 0.0
var gate: StillGate
var boss: Node3D
var _arena: Node3D
var _hero: CharacterBody3D
var _stone := Vector3.ZERO
var _facing := Vector3.ZERO ## Varkhan towards Kane
var _standard: Node3D
var _standard_tilt := 0.0
var _kane: SkeletalCharacterModel
var _kane_pose: Array[Transform3D] = []
var _borrowed: Array[Array] = [] ## [object, property, value] restored by finish()
var _camera_size := 0.0

func play(arena: Node3D, terrain: Layout, opponent: Node3D, skip_prompt: String = "") -> void:
	_arena = arena
	_caption(skip_prompt)
	var anchor := terrain.point("banner")
	_floor = anchor.y
	_stone = anchor + SEAL_SPOT + Vector3.UP * (SealMesh.HALF_HEIGHT + 0.02)
	var right := Vector3(1, 0, -1).normalized() # screen right under the fixed combat camera
	var near := Vector3(1, 0, 1).normalized()
	_facing = (-right + near * 0.05).normalized()
	var left := Vector3.UP.cross(_facing)
	_hero = arena.player.motor
	_borrow(arena.player, "process_mode")
	arena.player.process_mode = Node.PROCESS_MODE_DISABLED
	_hero.velocity = Vector3.ZERO
	var kane_at := _stone + _facing * KANE_AHEAD - Vector3.UP.cross(-_facing) * KANE_SIDE
	_hero.global_position = Vector3(kane_at.x, anchor.y + 0.91, kane_at.z)
	_borrow(_hero, "rotation")
	_hero.rotation = Vector3(0, atan2(_facing.x, _facing.z), 0)
	_hero.reset_physics_interpolation()
	for path: String in ["ArmRig", "OffhandMount"]: # the blade is put away to take the seal
		var rig := _hero.get_node_or_null(path) as Node3D
		if rig != null:
			_borrow(rig, "visible")
			rig.visible = false
	_kane = _hero.get_node_or_null("Body/" + CharacterRegistry.MODEL_NODE) as SkeletalCharacterModel
	if _kane != null and _kane.skeleton != null:
		_borrow(_kane.visual, "rotation")
		_kane.visual.rotation = Vector3(0, PI, 0)
		for bone in _kane.skeleton.get_bone_count():
			_kane_pose.append(_kane.skeleton.get_bone_pose(bone))
	boss = opponent
	if not is_instance_valid(boss):
		boss = BOSS.instantiate()
		add_child(boss)
		boss.get_node("Hurtbox").collision_layer = 0
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	var at := _stone - _facing * BOSS_REACH - left * BOSS_SIDE
	boss.global_position = Vector3(at.x, anchor.y, at.z)
	boss.rotation = Vector3(0, atan2(-_facing.x, -_facing.z), 0)
	boss.reset_physics_interpolation()
	var model: AshEnemyModel = boss.model
	_hide_combat_marks(boss, model)
	for surface in model.body_materials:
		surface.mat.set_shader_parameter("hit_energy", 0.0)
	if model.animator.pose_layer != null:
		model.animator.pose_layer.cancel()
	model.animation_player.stop()
	_measure_blade(model)
	for part: Node in terrain.get_node("Geometry").get_children():
		if part is Node3D and part.scene_file_path == Layout.STANDARD.resource_path and part.position.is_equal_approx(anchor):
			_standard = part
			_standard_tilt = _standard.rotation.z
	seal = SealMesh.build()
	add_child(seal)
	gate = StillGate.new()
	add_child(gate)
	gate.build(FREEZE_AT)
	gate.global_position = anchor + GATE_SPOT
	gate.rotation.y = GATE_YAW
	if arena.hud != null:
		_borrow(arena.hud, "visible")
		arena.hud.visible = false
	if arena.souls != null: # still awarded, only not drawn: his own soul would sit beside the seal
		for child: Node in arena.souls.get_children():
			_hide_soul(child)
		arena.souls.child_entered_tree.connect(_hide_soul) # his is spawned after this call
	_borrow(arena.camera_rig, "process_mode")
	arena.camera_rig.process_mode = Node.PROCESS_MODE_DISABLED
	_camera_size = arena.camera_rig.camera.size
	_borrow(arena.camera_rig.camera, "h_offset")
	_borrow(arena.camera_rig.camera, "v_offset")
	arena.camera_rig.camera.h_offset = 0.0
	arena.camera_rig.camera.v_offset = 0.0
	seek(0.0)
	arena.camera_rig.reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	if finished or boss == null or clock >= LENGTH or covered():
		return
	var before := clock
	seek(minf(clock + delta, LENGTH))
	_sound(before)

## A loading cover still hides the arena (reload straight into the ending): nothing may play under it.
func covered() -> bool:
	return _arena.get_children().any(func(child: Node) -> bool:
		return child is CanvasLayer and child.visible and not child.is_queued_for_deletion() \
			and child.get_children().any(func(screen: Node) -> bool: return screen is AshLoadingScreen))

func _hide_soul(node: Node) -> void:
	if node is AshSoulPickup:
		_borrow(node, "visible")
		(node as AshSoulPickup).visible = false

## Poses every participant and the camera for second `time`.
func seek(time: float) -> void:
	if finished:
		return
	clock = time
	chapter.modulate.a = 1.0 - _ramp(time, 2.4, 3.1)
	_pose_boss(time)
	_pose_kane(time)
	_place_seal(time)
	gate.flow(minf(time, FREEZE_AT))
	if _standard != null:
		_standard.rotation.z = lerpf(_standard_tilt, -1.32, _ramp(time, 0.35, 2.4))
	_frame(time)

## Ends or skips the scene. Safe to call twice and on the very first frame.
func finish() -> void:
	if finished:
		return
	finished = true
	set_physics_process(false)
	captions.hide()
	seal.hide()
	gate.hide()
	if _kane != null and is_instance_valid(_kane):
		for bone in _kane_pose.size():
			var pose := _kane_pose[bone]
			_kane.skeleton.set_bone_pose_position(bone, pose.origin)
			_kane.skeleton.set_bone_pose_rotation(bone, pose.basis.get_rotation_quaternion())
			_kane.skeleton.set_bone_pose_scale(bone, pose.basis.get_scale())
	if _arena.souls != null and _arena.souls.child_entered_tree.is_connected(_hide_soul):
		_arena.souls.child_entered_tree.disconnect(_hide_soul)
	if is_instance_valid(_standard):
		_standard.rotation.z = _standard_tilt
	for entry: Array in _borrowed:
		if is_instance_valid(entry[0]):
			(entry[0] as Object).set(entry[1], entry[2])
	_borrowed.clear()
	_arena.camera_rig.camera.size = _camera_size
	_arena.camera_rig.teleport_to_floor(_hero.global_position.y - 0.91)

func _borrow(object: Object, property: String) -> void:
	_borrowed.append([object, property, object.get(property)])

## The chapter line leaves with the standard; only a small skip prompt stays.
func _caption(skip_prompt: String) -> void:
	captions = CanvasLayer.new()
	add_child(captions)
	chapter = _line(CHAPTER_LINE, 17, 27.0)
	_line("%s to skip" % skip_prompt, 14, 52.0)

func _line(text: String, size: int, top: float) -> Label:
	var label := Label.new()
	captions.add_child(label)
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("#ffe5b5"))
	label.add_theme_constant_override("outline_size", 5)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.offset_top = top
	return label

func _measure_blade(model: AshEnemyModel) -> void:
	var skeleton := model.skeleton
	Pose.sample(skeleton, model.animation_player, SkeletalAnimator.IDLE, 0.0)
	var held := skeleton.get_bone_global_pose(skeleton.find_bone("hand_r")).basis.orthonormalized()
	_blade_axis = held.inverse() * CARRIED.normalized()
	_blade_tip = Pose.held_tip(skeleton, skeleton.get_node("Body") as MeshInstance3D, "r", _blade_axis)

## World position of the sword's point, for staging checks.
func blade_tip() -> Vector3:
	var skeleton: Skeleton3D = (boss.model as AshEnemyModel).skeleton
	return skeleton.global_transform * (skeleton.get_bone_global_pose(skeleton.find_bone("hand_r")) * _blade_tip)

## Health bar, nameplate, rings and fight tells would read as HUD inside the scene.
func _hide_combat_marks(node: Node, model: Node) -> void:
	for child: Node in node.get_children():
		if child == model:
			continue
		if child is GeometryInstance3D or (child is Node3D and child.name == "BladeFan"):
			(child as Node3D).hide()
		_hide_combat_marks(child, model)

static func _ramp(time: float, from: float, to: float) -> float:
	return smoothstep(from, to, time)

func _pose_boss(time: float) -> void:
	var model: AshEnemyModel = boss.model
	var skeleton := model.skeleton
	var kneel := model.animation_player.get_animation(KNEEL_CLIP).length
	Pose.sample(skeleton, model.animation_player, KNEEL_CLIP, minf(time, kneel))
	var into := skeleton.global_transform.affine_inverse()
	var metres := into.basis # world-metre offsets to skeleton space
	var ahead := _facing
	var up := Vector3.UP
	var side := up.cross(ahead).normalized() # his left
	var axis := (metres * side).normalized()
	var pole_left := metres * (side + up * 0.3 - ahead * 0.4)
	var pole_right := metres * (-side + up * 0.2 - ahead)
	var from_left := Pose.joint(skeleton, "hand_l")
	var from_right := Pose.joint(skeleton, "hand_r")
	# He bows over the stone, then straightens again once the seal rests.
	var bow := _ramp(time, 1.9, RESTS_AT) * (1.0 - 0.85 * _ramp(time, RELEASE_AT, 5.4))
	# Hips tip forward (the legs are turned back so the knee and sole stay put), then the back and head.
	for part: Array in [["pelvis", 0.34], ["thigh_l", -0.34], ["thigh_r", -0.34], ["spine_01", 0.42], ["spine_02", 0.36],
			["spine_03", 0.16], ["neck_01", -0.55]]:
		Pose.turn(skeleton, part[0], Quaternion(axis, part[1] * bow))
	# And the giving shoulder dips towards the stone.
	var roll_axis := (metres * ahead).normalized()
	for part: Array in [["spine_02", -0.22], ["spine_03", -0.18], ["neck_01", 0.3]]:
		Pose.turn(skeleton, part[0], Quaternion(roll_axis, part[1] * bow))
	var draw := _ramp(time, DRAW_AT, DRAWN_AT)
	if draw > 0.0:
		var chest := Pose.joint(skeleton, "spine_03") + metres * (ahead * 0.85 + side * 0.4 - up * 0.2)
		var stone := into * (_stone + up * 0.075)
		var lower := _ramp(time, DRAWN_AT, RESTS_AT)
		# The wrist sits back from the palm, so aim it behind and above the seal.
		var wrist := stone + metres * (up * 0.14 - ahead * 0.3)
		var over := chest.lerp(wrist, 0.5) + metres * (ahead * 0.6 + up * 0.35)
		var target := chest.lerp(over, lower).lerp(over.lerp(wrist, lower), lower)
		target = from_left.lerp(target, draw)
		# Withdrawn, the free hand comes to rest on his raised knee.
		var away := _ramp(time, RELEASE_AT, WITHDRAWN_AT)
		var knee := Pose.joint(skeleton, "calf_l") + metres * (up * 0.22)
		target = target.lerp(knee, away) + metres * (up * sin(away * PI) * 0.35)
		Pose.reach(skeleton, "l", target, pole_left)
		Pose.point_hand(skeleton, "l", metres * (ahead - up * 0.25), _ramp(time, DRAWN_AT, RESTS_AT) * (1.0 - away))
		# The palm is what carries the seal: close the remaining gap with the wrist.
		var full := _ramp(time, RESTS_AT - 0.5, RESTS_AT) * (1.0 - _ramp(time, RELEASE_AT, RELEASE_AT + 0.25))
		if full > 0.0:
			var gap := stone - metres * (ahead * GRIP) - into * Pose.palm(skeleton, "l")
			Pose.reach(skeleton, "l", Pose.joint(skeleton, "hand_l") + gap * full, pole_left)
	_ground_sword(skeleton, time, from_right, pole_right, metres * side, metres * ahead, into)

## The sword is lowered until its point rests on the stone beside him: a yielded blade, not one held at Kane.
func _ground_sword(skeleton: Skeleton3D, time: float, from_right: Vector3, pole: Vector3, side: Vector3, ahead: Vector3, into: Transform3D) -> void:
	var down := _ramp(time, 0.3, 1.5)
	var planted := Pose.joint(skeleton, "upperarm_r") + (skeleton.global_basis.inverse() * (skeleton.global_basis * -side).normalized()) * 0.6 \
		+ skeleton.global_basis.inverse() * (Vector3.DOWN * 1.3 + _facing * 0.25)
	Pose.reach(skeleton, "r", from_right.lerp(planted, down), pole)
	var hand := skeleton.find_bone("hand_r")
	var pose := skeleton.get_bone_global_pose(hand)
	var now := (pose.basis * _blade_tip).normalized()
	# Aim the point at a spot on the floor, out to his side and a little behind. Solved in skeleton space:
	# the rig is wider than tall, so lengths are only constant there.
	var floor_y := (into * Vector3(boss.global_position.x, _floor + 0.025, boss.global_position.z)).y
	var drop := clampf((pose.origin.y - floor_y) / (pose.basis * _blade_tip).length(), 0.0, 1.0)
	var flat := into.basis * ((skeleton.global_basis * -side).normalized() * -0.2 + _facing * 0.95)
	flat.y = 0.0
	var rest := flat.normalized() * sqrt(1.0 - drop * drop) + Vector3.DOWN * drop
	Pose.turn(skeleton, "hand_r", Quaternion(now, now.slerp(rest, down).normalized()))

func _pose_kane(time: float) -> void:
	if _kane == null or _kane.skeleton == null:
		return
	var skeleton := _kane.skeleton
	var player := _kane.animation_player
	var down := _ramp(time, 4.4, 5.4) - 0.45 * _ramp(time, GRASP_AT + 0.15, TAKEN_AT)
	var breath := fmod(time, player.get_animation(SkeletalAnimator.IDLE).length)
	Pose.sample(skeleton, player, SkeletalAnimator.IDLE, breath, KANE_KNEEL_CLIP,
		minf(KANE_KNEEL_AT, player.get_animation(KANE_KNEEL_CLIP).length), down)
	_stand_square(skeleton, 1.0 - clampf(down * 2.0, 0.0, 1.0))
	# Standing he watches Varkhan; kneeling he turns to the seal.
	var to_boss := boss.global_position - _hero.global_position
	var to_seal := _stone - _hero.global_position
	_hero.rotation.y = lerp_angle(atan2(-to_boss.x, -to_boss.z), atan2(-to_seal.x, -to_seal.z), _ramp(time, 4.3, 5.2))
	var into := skeleton.global_transform.affine_inverse()
	var ahead := (into.basis * -_hero.global_basis.z).normalized()
	var up := Vector3.UP
	var side := up.cross(ahead).normalized()
	var lean := _ramp(time, 4.7, GRASP_AT) * (1.0 - 0.8 * _ramp(time, GRASP_AT + 0.1, TAKEN_AT))
	for part: Array in [["pelvis", 0.45], ["thigh_l", -0.45], ["thigh_r", -0.45], ["spine_01", 0.45], ["spine_02", 0.35],
			["neck_01", -0.45]]:
		Pose.turn(skeleton, part[0], Quaternion(side, part[1] * lean))
	var out := _ramp(time, 4.8, GRASP_AT)
	if out > 0.0:
		var rest := Pose.joint(skeleton, "hand_r")
		var stone := into * (_stone + Vector3.UP * 0.07)
		var held := Pose.joint(skeleton, "spine_03") + ahead * 0.27 - side * 0.13 - up * 0.06
		var lift := _ramp(time, GRASP_AT + 0.1, TAKEN_AT)
		var target := rest.lerp(stone - ahead * 0.07 + up * 0.03, out).lerp(held, lift)
		Pose.reach(skeleton, "r", target, -side - ahead * 0.5 + up * 0.2)
		if lift == 0.0:
			var gap := stone - into * Pose.palm(skeleton, "r")
			Pose.reach(skeleton, "r", Pose.joint(skeleton, "hand_r") + gap * _ramp(time, GRASP_AT - 0.35, GRASP_AT),
				-side - ahead * 0.5 + up * 0.2)
	# The hand opens on the way down, then closes over the seal.
	Pose.curl(skeleton, "r", _ramp(time, GRASP_AT - 0.1, GRASP_AT + 0.25), _ramp(time, 4.8, GRASP_AT - 0.3))

## The idle clip's staggered fighting feet read as a stair step from above: straighten the legs under him.
static func _stand_square(skeleton: Skeleton3D, weight: float) -> void:
	for bone_name: String in LEGS:
		var bone := skeleton.find_bone(bone_name)
		if bone >= 0:
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(
				skeleton.get_bone_rest(bone).basis.get_rotation_quaternion(), weight * 0.9))
	var pelvis := skeleton.find_bone("pelvis")
	skeleton.set_bone_pose_position(pelvis, skeleton.get_bone_pose_position(pelvis).lerp(skeleton.get_bone_rest(pelvis).origin, weight * 0.9))
	skeleton.set_bone_pose_rotation(pelvis, skeleton.get_bone_pose_rotation(pelvis).slerp(
		skeleton.get_bone_rest(pelvis).basis.get_rotation_quaternion(), weight * 0.7))

## The seal rides in whichever palm holds it and lies flat on the stone in between.
func _place_seal(time: float) -> void:
	seal.visible = time >= DRAWN_AT - 0.35
	var at := _stone
	var tilt := 0.0
	if time < RESTS_AT:
		var skeleton: Skeleton3D = (boss.model as AshEnemyModel).skeleton
		var settle := _ramp(time, RESTS_AT - 0.5, RESTS_AT)
		at = (Pose.palm(skeleton, "l") + _facing * GRIP - Vector3.UP * 0.075).lerp(_stone, settle)
		tilt = (1.0 - settle) * 0.45
	elif time > GRASP_AT and _kane != null and _kane.skeleton != null:
		var lift := _ramp(time, GRASP_AT, GRASP_AT + 0.3)
		at = _stone.lerp(Pose.palm(_kane.skeleton, "r") + Vector3.UP * 0.035, lift)
		tilt = _ramp(time, GRASP_AT, TAKEN_AT) * 0.7
	seal.global_transform = Transform3D(Basis(Vector3(1, 0, -1).normalized(), tilt), at)

## The fixed combat angle, only panned and zoomed: two-shot, the hand and stone, the gate, the held grain.
func _frame(time: float) -> void:
	var pair := _stone + Vector3.UP * 0.85 - _facing * 0.35
	var hand := _stone + Vector3.UP * 0.9
	var mouth := gate.to_global(Vector3(0, 1.6, 0.6))
	var held := gate.to_global(StillGate.GRAIN)
	var focus := pair.lerp(hand, _ramp(time, 1.6, 3.2))
	var size := lerpf(7.6, 5.4, _ramp(time, 1.6, 3.4))
	var pan := _ramp(time, TAKEN_AT, FREEZE_AT - 0.4)
	focus = focus.lerp(mouth, pan)
	size = lerpf(size, 5.6, pan)
	var close := _ramp(time, FREEZE_AT - 0.1, LENGTH - 0.5)
	focus = focus.lerp(held, close)
	size = lerpf(size, 2.3, close)
	var rig: AshCombatCamera = _arena.camera_rig
	rig.global_position = focus + rig._boom_direction() * BOOM
	rig._set_fixed_basis()
	rig.camera.size = size

func _sound(before: float) -> void:
	var audio := get_tree().root.get_node_or_null("AudioDirector")
	if audio == null:
		return
	for cue: Array in [[RESTS_AT, "hit_armored_clank", {"pitch": 0.6}], [TAKEN_AT - 0.6, "ui_confirm", {"pitch": 0.6}],
			[FREEZE_AT, "issen_ring", {"pitch": 0.65}]]:
		if before < cue[0] and clock >= cue[0]:
			audio.call("play", cue[1], cue[2])
