extends SmokeBase
## Visible equipped gear follows the Warden's animated anatomy through attack and weapon swaps.

const PLAYER := preload("res://game/player/player_combat.tscn")
const MAIN_MOUNT := "Motor/ArmRig/Forearm/Sword"
const OFF_MOUNT := "Motor/OffhandMount"
const FIT_TOLERANCE_M := 0.025

var _player: Node3D
var _model: SkeletalCharacterModel
var _probes: Dictionary = {}

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position.y = -0.5
	root.add_child(floor_body)
	_player = PLAYER.instantiate() as Node3D
	root.add_child(_player)
	input_target = _player
	CharacterRegistry.apply_to(_player, &"warden")
	_model = _player.get_node_or_null("Motor/Body/CharModel") as SkeletalCharacterModel
	_check(_model != null and _model.skeleton.find_bone("calf_l") >= 0, "test uses the rigged Warden")
	if _model == null:
		_finish("GEAR_FIT_SMOKE")
		return
	for bone: String in ["hand_r", "hand_l", "calf_r", "calf_l", "foot_r", "foot_l"]:
		var probe := BoneAttachment3D.new()
		probe.bone_name = bone
		_model.skeleton.add_child(probe)
		_probes[bone] = probe
	_check(_player.set_loadout(WeaponRegistry.build_loadout([&"katana"])), "equip original Katana")
	await _settle(8)
	_check_katana_grip("idle")
	_tap(KEY_J)
	await _settle(13)
	_check_katana_grip("light attack")
	await _settle(35)
	_check_katana_grip("after attack")
	_check(_player.set_loadout(WeaponRegistry.build_loadout([&"twin_blades", &"gauntlets"])), "equip both paired weapons")
	await _settle(8)
	_check_blades("idle")
	_tap(KEY_J)
	await _settle(13)
	_check_blades("light attack")
	await _settle(35)
	_tap(KEY_K)
	await _settle(18)
	_check_blades("heavy orbit")
	var off: WeaponRig = _active_rig(OFF_MOUNT)
	_check(off != null and (off.get_node("OrbitPivot") as Node3D).visible, "authored heavy keeps its spectral orbit")
	if off != null:
		_check(off.get_node_or_null("OrbitPivot/OrbitFire/Blade/Model") == null, "orbit has no detached solid dagger")
	await _settle(85)
	_check(off != null and not (off.get_node("OrbitPivot") as Node3D).visible, "ordinary actions clear the orbit")

	_tap(KEY_TAB)
	await _settle(8)
	_check_gloves("after switching")
	_tap(KEY_J)
	await _settle(12)
	_check_gloves("during a punch")
	_key(KEY_A, true)
	await _settle(28)
	_check_gloves("moving left")
	_key(KEY_A, false)
	_key(KEY_D, true)
	await _settle(25)
	_check_gloves("moving right")
	_key(KEY_D, false)
	await _settle(35)
	_tap(KEY_TAB)
	await _settle(8)
	_check_blades("after switching back")
	_key(KEY_A, true)
	await _settle(20)
	_check_blades("twin blades moving left")
	_key(KEY_A, false)
	_key(KEY_D, true)
	await _settle(20)
	_check_blades("twin blades moving right")
	_key(KEY_D, false)
	_player.queue_free()
	floor_body.queue_free()
	await process_frame
	_finish("GEAR_FIT_SMOKE")

func _settle(count: int) -> void:
	await _frames(count)
	await create_timer(0.0).timeout # Read the presented pose after physics and visual processing.

func _active_rig(path: String) -> WeaponRig:
	for child: Node in _player.get_node(path).get_children():
		if child is WeaponRig and (child as WeaponRig).is_visible_in_tree():
			return child as WeaponRig
	return null

func _palm(side: String) -> Vector3:
	var skeleton: Skeleton3D = _model.skeleton
	var hand: int = skeleton.find_bone("hand_" + side)
	var local: Vector3 = SkeletalBowPose.palm_local(skeleton, hand, side)
	return (_probes["hand_" + side] as BoneAttachment3D).global_transform * local

func _bone_origin(bone_name: String) -> Vector3:
	return (_probes[bone_name] as BoneAttachment3D).global_position

## The Claymore's wrapped handle (DarkBrown + Black surfaces) measured on the real mesh: its middle must be the pivot.
func _handle_center_y() -> float:
	var mesh := AshWeaponModel.load_mesh(String(KatanaRig.SPEC["mesh"]))
	var lo := INF
	var hi := -INF
	for i in mesh.get_surface_count():
		var material := mesh.surface_get_material(i)
		if material == null or not String(material.resource_name) in ["DarkBrown", "Black"]:
			continue
		for v: Vector3 in mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			lo = minf(lo, v.y)
			hi = maxf(hi, v.y)
	return (lo + hi) * 0.5 if lo < hi else NAN

func _check_katana_grip(tag: String) -> void:
	var main := _active_rig(MAIN_MOUNT) as KatanaRig
	_check(main != null, "%s uses the active Katana" % tag)
	if main == null:
		return
	var mesh := main.get_node_or_null("Model/Mesh") as MeshInstance3D
	_check(mesh != null, "%s has a real Katana mesh" % tag)
	if mesh == null:
		return
	var center := _handle_center_y()
	_check(not is_nan(center) and absf(float(KatanaRig.SPEC["grip_y"]) - center) * mesh.transform.basis.get_scale().y < 0.01, "%s rotation pivot is the middle of the handle (mesh y %.2f vs pivot %.2f)" % [tag, center, float(KatanaRig.SPEC["grip_y"])])
	_check_weapon_scale(mesh, 1.25, "%s Katana" % tag)
	var grip := mesh.global_transform * Vector3(0.0, float(KatanaRig.SPEC["grip_y"]), 0.0)
	var distance := grip.distance_to(_palm("r"))
	_check(distance < FIT_TOLERANCE_M, "%s actual Katana handle is in the palm (%.3f m)" % [tag, distance])

func _check_blades(tag: String) -> void:
	var main: WeaponRig = _active_rig(MAIN_MOUNT)
	var off: WeaponRig = _active_rig(OFF_MOUNT)
	_check(main is TwinRig and off is TwinRig, "%s uses the active paired rigs" % tag)
	if not main is TwinRig or not off is TwinRig:
		return
	var right := main.get_node("Blade/Model") as Node3D
	var left := off.get_node("LArm/LFore/LHand/Blade/Model") as Node3D
	_check_weapon_scale(right.get_node("Mesh") as MeshInstance3D, 0.8, tag + " right blade")
	_check_weapon_scale(left.get_node("Mesh") as MeshInstance3D, 0.8, tag + " left blade")
	_check_at_palm(right, "r", tag + " right blade")
	_check_at_palm(left, "l", tag + " left blade")
	_check_blade_axis(main as TwinRig, right, tag + " right")
	_check_blade_axis(off as TwinRig, left, tag + " left")

## The whole weapon (handle included) must stay in proportion with the ~1.7 m rigged body.
func _check_weapon_scale(mesh: MeshInstance3D, max_length_m: float, label: String) -> void:
	var full := mesh.mesh.get_aabb().size.y * mesh.transform.basis.get_scale().y
	_check(full <= max_length_m, "%s is in proportion with the body (%.2f m <= %.2f m)" % [label, full, max_length_m])

func _check_blade_axis(rig: TwinRig, visual: Node3D, tag: String) -> void:
	var mesh_tip := visual.get_node_or_null("Tip") as Node3D
	var trail_base := rig.get_node_or_null(rig.trail_base) as Node3D
	var trail_tip := rig.get_node_or_null(rig.trail_tip) as Node3D
	_check(mesh_tip != null and trail_base != null and trail_tip != null, "%s has mesh and trail markers" % tag)
	if mesh_tip == null or trail_base == null or trail_tip == null:
		return
	var blade_axis := (mesh_tip.global_position - visual.global_position).normalized()
	var trail_axis := (trail_tip.global_position - trail_base.global_position).normalized()
	_check(mesh_tip.global_position.distance_to(trail_tip.global_position) < 0.005, "%s trail tip matches the model" % tag)
	_check(blade_axis.dot(trail_axis) > 0.999, "%s trail axis follows the blade" % tag)
	var blade := visual.get_parent() as Node3D
	var model := _player.get_node("Motor/Body/CharModel") as SkeletalCharacterModel
	if model.is_neutral_carry_pose():
		var grip := model.weapon_grip_basis(rig.get_parent().name == &"OffhandMount")
		_check(blade_axis.dot(grip.x) > 0.999, "%s neutral blade follows the actual wrist slot" % tag)
	else:
		_check(blade.transform.basis.is_equal_approx(Basis.IDENTITY), "%s retains authored blade basis during guard and attack" % tag)

func _check_gloves(tag: String) -> void:
	var main: WeaponRig = _active_rig(MAIN_MOUNT)
	var off: WeaponRig = _active_rig(OFF_MOUNT)
	_check(main is GauntletRig and off is GauntletRig, "%s uses active gauntlets" % tag)
	if not main is GauntletRig or not off is GauntletRig:
		return
	_check_at_palm(main.get_node("FistModel") as Node3D, "r", tag + " right glove")
	_check_at_palm(off.get_node("LArm/LFore/LHand/FistModel") as Node3D, "l", tag + " left glove")
	for side: String in ["l", "r"]:
		var shin := off.get_node("Greave%s/ShinShell" % side.to_upper()) as Node3D
		var foot := off.get_node("Greave%s/FootShell" % side.to_upper()) as Node3D
		_check(shin.global_position.distance_to(_bone_origin("calf_" + side)) < FIT_TOLERANCE_M, "%s %s greave follows the calf" % [tag, side])
		_check(foot.global_position.distance_to(_bone_origin("foot_" + side)) < FIT_TOLERANCE_M, "%s %s boot plate articulates at the ankle" % [tag, side])

func _check_at_palm(piece: Node3D, side: String, label: String) -> void:
	var distance: float = piece.global_position.distance_to(_palm(side))
	_check(piece.is_visible_in_tree() and distance < FIT_TOLERANCE_M, "%s is visible at the palm (%.3f m)" % [label, distance])
