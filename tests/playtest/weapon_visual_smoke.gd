extends SceneTree

# Weapon visuals (CC0 models): every weapon loads on every character, hangs on the hand bone, owns trail
# markers that follow the swing, and references no missing resources.
#   godot --headless --path . --script res://tests/playtest/weapon_visual_smoke.gd

const KEY_J := 74
const KEY_A := 65
const KEY_L := 76
const CFG := "user://weapon_visual_smoke.cfg"
const MANIFEST := "res://docs/asset_manifest.csv"
const THIRD_PARTY := "game/weapons/third_party/"
const WEAPONS: Array[StringName] = [&"katana", &"gauntlets", &"twin_blades", &"chain_whip", &"bow"]
## Weapons whose rig has a visible blade/fist that must travel with the swing.
const SWINGS: Array[StringName] = [&"katana", &"gauntlets", &"twin_blades", &"chain_whip"]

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

func _run() -> void:
	CharacterRegistry.config_path = CFG
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_check_imported_files()
	_check_arrow_visual()
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	var player := (load("res://game/player/player_combat.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(player)
	await _frames(6)
	for character in CharacterRegistry.ids():
		CharacterRegistry.apply_to(player, character)
		await _frames(4)
		for weapon in WEAPONS:
			await _check_weapon(player, character, weapon)
	await _check_chibi_katana_fallback(player)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	print("WEAPON_VISUAL_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

## Every third-party row of the manifest exists and every mesh in it loads with surfaces.
func _check_imported_files() -> void:
	var file := FileAccess.open(MANIFEST, FileAccess.READ)
	_check(file != null, "asset manifest readable")
	if file == null:
		return
	var rows := 0
	while not file.eof_reached():
		var path := file.get_csv_line()[0]
		if not path.begins_with(THIRD_PARTY):
			continue
		rows += 1
		_check(FileAccess.file_exists("res://" + path), "manifest file exists: %s" % path)
		if path.get_extension() == "obj" or path.get_extension() == "glb":
			var mesh := AshWeaponModel.load_mesh("res://" + path)
			_check(mesh != null and mesh.get_surface_count() > 0, "mesh loads: %s" % path)
	_check(rows >= 8, "manifest lists the imported weapon files (%d)" % rows)

func _check_arrow_visual() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var model := AshArrowVisual.attach(holder, 1.0)
	var mesh_node := model.get_child(0) as MeshInstance3D
	_check(mesh_node != null and mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0, "arrow model has a mesh")
	_check(mesh_node != null and mesh_node.mesh.resource_path.begins_with("res://" + THIRD_PARTY), "arrow uses the CC0 mesh")
	holder.queue_free()

func _meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for found in node.find_children("*", "MeshInstance3D", true, false):
		out.append(found as MeshInstance3D)
	return out

## No mesh without geometry, no surface without a material, no shader material without a shader.
func _resources_ok(rig: Node) -> bool:
	for mi in _meshes(rig):
		if mi.mesh == null:
			return false
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			if mat == null:
				return false
			if mat is ShaderMaterial and (mat as ShaderMaterial).shader == null:
				return false
	return true

func _check_weapon(player: Node3D, character: StringName, weapon: StringName) -> void:
	var tag := "%s/%s" % [character, weapon]
	player.set_loadout(WeaponRegistry.build_loadout([weapon]))
	player.reset_player()
	player.get_node("Motor").global_position = Vector3.ZERO
	await _frames(6)
	var model := player.get_node_or_null("Motor/Body/CharModel") as SkeletalCharacterModel
	var sword := player.get_node("Motor/ArmRig/Forearm/Sword") as Node3D
	var rig: WeaponRig = null
	for child in sword.get_children():
		if child is WeaponRig and child.visible and not child.is_queued_for_deletion():
			rig = child
	_check(model != null and rig != null, "%s rig mounted on a rigged body" % tag)
	if model == null or rig == null:
		return
	for builtin in ["Grip", "Tsuba", "Blade", "BladeEdge"]:
		_check(not (sword.get_node(builtin) as Node3D).visible, "%s built-in %s hidden" % [tag, builtin])
	_check(rig.visible and _meshes(rig).size() > 0 and _resources_ok(rig), "%s visual has meshes and materials (visible=%s meshes=%d ok=%s)" % [tag, rig.visible, _meshes(rig).size(), _resources_ok(rig)])
	# Mounted on the hand bone (the mount runs in _process, so sample right after a process frame).
	await process_frame
	var grip := model.hand_attachment.global_transform.basis.orthonormalized() * model.grip_position
	_check(sword.global_position.distance_to(model.hand_attachment.global_position + grip) < 0.02, "%s weapon follows the hand bone" % tag)
	if weapon == &"bow":
		_check(model.bow_pose != null, "%s archery pose available" % tag)
		var bow_rig := rig as BowRig
		_check(bow_rig != null and bow_rig.bow.arrow != null and not bow_rig.bow.arrow.visible, "%s arrow hidden until drawn" % tag)
		bow_rig.bow.set_pull(0.3)
		_check(bow_rig.bow.arrow.visible, "%s arrow nocked while drawn" % tag)
		bow_rig.bow.set_pull(0.0)
	var off := player.get_node_or_null("Motor/OffhandMount") as Node3D
	var live_off: Node3D = null
	if off != null:
		for child in off.get_children():
			if child is WeaponRig and child.visible and not child.is_queued_for_deletion():
				live_off = child
	var off_hand := live_off.find_child("LHand", true, false) as Node3D if live_off != null else null
	var def := WeaponRegistry.get_def(weapon)
	if def.offhand_rig_scene != null:
		_check(off_hand != null and model.offhand_attachment != null, "%s offhand rig present" % tag)
		if off_hand != null and model.offhand_attachment != null:
			var off_grip := model.offhand_attachment.global_transform.basis.orthonormalized() * model.grip_position
			_check(off_hand.global_position.distance_to(model.offhand_attachment.global_position + off_grip) < 0.02, "%s offhand follows the left hand bone" % tag)
			_check(_resources_ok(live_off), "%s offhand visual has meshes and materials" % tag)
	# The skeletal mount owns the neutral hand basis and position while authored action
	# clips own their active pose. With all other writers paused, hold neutral for several
	# frames to catch frame-to-frame transform feedback and stale basis writes.
	var animation_was_active := model.animation_player.active
	var animation_process_mode := model.animation_player.process_mode
	model.animation_player.active = false
	model.animation_player.stop()
	model.animation_player.process_mode = Node.PROCESS_MODE_DISABLED
	var root_animation := player.get_node_or_null("AnimationPlayer") as AnimationPlayer
	var root_animation_was_active := root_animation != null and root_animation.active
	var root_animation_process_mode := root_animation.process_mode if root_animation != null else Node.PROCESS_MODE_INHERIT
	if root_animation != null:
		root_animation.active = false
		root_animation.stop()
		root_animation.process_mode = Node.PROCESS_MODE_DISABLED
	var animator_was_physics := model.animator != null and model.animator.is_physics_processing()
	var animator_process_mode := model.animator.process_mode if model.animator != null else Node.PROCESS_MODE_INHERIT
	if model.animator != null:
		model.animator.set_physics_process(false)
		model.animator.process_mode = Node.PROCESS_MODE_DISABLED
	var presenter := player.get_node_or_null("WeaponPresenter") as Node
	var presenter_was_physics := presenter != null and presenter.is_physics_processing()
	var presenter_process_mode := presenter.process_mode if presenter != null else Node.PROCESS_MODE_INHERIT
	if presenter != null:
		presenter.set_physics_process(false)
		presenter.process_mode = Node.PROCESS_MODE_DISABLED
	var guard_presenter := player.get_node_or_null("GuardPresenter") as Node
	var guard_presenter_was_process := guard_presenter != null and guard_presenter.is_processing()
	var guard_presenter_process_mode := guard_presenter.process_mode if guard_presenter != null else Node.PROCESS_MODE_INHERIT
	if guard_presenter != null:
		guard_presenter.set_process(false)
		guard_presenter.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(6)
	var expected_basis := model._hand_transform(model.hand_attachment, model._grip).basis
	_check(sword.global_transform.basis.get_rotation_quaternion().angle_to(expected_basis.get_rotation_quaternion()) < 0.01, "%s keeps the neutral grip basis while mounted" % tag)
	if off_hand != null:
		await _frames(6)
		var off_expected_basis := model._hand_transform(model.offhand_attachment, model._grip).basis
		_check(off_hand.global_transform.basis.get_rotation_quaternion().angle_to(off_expected_basis.get_rotation_quaternion()) < 0.01, "%s keeps the neutral offhand grip basis while mounted" % tag)
		if weapon == &"twin_blades":
			var off_base := live_off.get_node_or_null(live_off.trail_base) as Node3D
			var off_tip := live_off.get_node_or_null(live_off.trail_tip) as Node3D
			var off_axis := (off_tip.global_position - off_base.global_position).normalized() if off_tip != null and off_base != null else Vector3.ZERO
			_check(off_tip != null and off_base != null and off_axis.y > 0.75, "%s neutral offhand blade has readable elevation (y=%.3f)" % [tag, off_axis.y])
	if presenter != null:
		presenter.set_physics_process(presenter_was_physics)
		presenter.process_mode = presenter_process_mode
	if guard_presenter != null:
		guard_presenter.set_process(guard_presenter_was_process)
		guard_presenter.process_mode = guard_presenter_process_mode
	if model.animator != null:
		model.animator.set_physics_process(animator_was_physics)
		model.animator.process_mode = animator_process_mode
	model.animation_player.process_mode = animation_process_mode
	model.animation_player.active = animation_was_active
	if root_animation != null:
		root_animation.process_mode = root_animation_process_mode
		root_animation.active = root_animation_was_active
	# Trail markers: present, a real blade length apart, and carried by the swing.
	var base := rig.get_node_or_null(rig.trail_base) as Node3D
	var tip := rig.get_node_or_null(rig.trail_tip) as Node3D
	_check(base != null and tip != null, "%s trail markers exist" % tag)
	if base == null or tip == null:
		return
	_check(base.global_position.distance_to(tip.global_position) > 0.25, "%s trail markers span the weapon (%.2f m)" % [tag, base.global_position.distance_to(tip.global_position)])
	if weapon == &"twin_blades":
		var trail_axis := (tip.global_position - base.global_position).normalized()
		_check(trail_axis.y > 0.75, "%s neutral blade has readable elevation (trail y=%.3f)" % [tag, trail_axis.y])
	var katana := rig as KatanaRig
	if katana != null:
		await _presented_frame()
		_check_katana_hold(katana, base, tip, tag + " idle")
	if SWINGS.has(weapon):
		var start := tip.global_position
		var travelled := 0.0
		var seen_katana_phases: Dictionary = {}
		var kept_authored_pose: bool = true
		var trail_sampled: bool = false
		var trail_kept_authored_pose: bool = true
		var sword_trail := player.get_node_or_null("SwordTrail") as SwordTrail
		var blended_in_windup: bool = false
		var outgoing_angle: float = katana._blade_pose.basis.get_rotation_quaternion().angle_to(Quaternion.IDENTITY) if katana != null else 0.0
		_key(player, KEY_J, true)
		_key(player, KEY_J, false)
		for i in 24:
			await physics_frame
			if katana != null:
				await _presented_frame()
			travelled = maxf(travelled, tip.global_position.distance_to(start))
			if katana != null and player.get_state_label().begins_with("attack:"):
				var phase: String = player.action_runner.snapshot().phase
				seen_katana_phases[phase] = true
				var pose := katana._blade_pose.transform
				if phase == "startup":
					var angle := pose.basis.get_rotation_quaternion().angle_to(Quaternion.IDENTITY)
					blended_in_windup = blended_in_windup or (angle > 0.01 and angle < outgoing_angle - 0.01)
				else:
					kept_authored_pose = kept_authored_pose and pose.is_equal_approx(katana._authored_pose)
				if sword_trail != null and sword_trail._emitting:
					trail_sampled = true
					trail_kept_authored_pose = trail_kept_authored_pose and pose.is_equal_approx(katana._authored_pose)
		_check(travelled > 0.25, "%s tip moves with the swing (%.2f m)" % [tag, travelled])
		if katana != null:
			_check(blended_in_windup, "%s eases out of the fist fit during wind-up" % tag)
			_check(seen_katana_phases.has("active") and seen_katana_phases.has("recovery") and kept_authored_pose,
				"%s active/recovery keep the authored blade pose" % tag)
			_check(trail_sampled and trail_kept_authored_pose, "%s trail starts on the authored pose" % tag)
	await _frames(20)
	if katana == null:
		return
	await _presented_frame()
	_check(player.get_state_label() == "idle", "%s settles back to idle after attacking" % tag)
	_check_katana_hold(katana, base, tip, tag + " post-attack idle")
	if character == &"ronin":
		_check_fisted_handle(katana)
		_key(player, KEY_A, true)
		await _frames(12)
		await _presented_frame()
		_check(player.get_state_label() == "move", "%s movement sampled on the other heading" % tag)
		_check_katana_hold(katana, base, tip, tag + " move left")
		_key(player, KEY_A, false)
		await _frames(12)
		await _presented_frame()
		_check_katana_hold(katana, base, tip, tag + " idle after left turn")
		_key(player, KEY_L, true)
		await _frames(10)
		await _presented_frame()
		_check(player.get_state_label() == "guard" and katana._blade_pose.transform.is_equal_approx(katana._authored_pose),
			"%s guard keeps the authored blade pose" % tag)
		_key(player, KEY_L, false)
		await _frames(12)

func _presented_frame() -> void:
	# The process_frame signal fires before the visual hand mount and blade pose.
	await process_frame
	await create_timer(0.0).timeout

func _check_katana_hold(rig: KatanaRig, base: Node3D, tip: Node3D, tag: String) -> void:
	var model := rig._character_model
	var skeleton := model.skeleton
	var thumb := (_bone_point(skeleton, &"thumb_02_r") - _bone_point(skeleton, &"thumb_03_r")).normalized()
	var index := _bone_point(skeleton, &"index_01_r")
	var pinky := _bone_point(skeleton, &"pinky_01_r")
	var knuckle_edge := (index - pinky).slide(thumb).normalized()
	var mesh_tip := rig.model.get_node("Tip") as Node3D
	var mesh := rig.model.get_node("Mesh") as MeshInstance3D
	var grip_y: float = KatanaRig.SPEC["grip_y"]
	var grip := mesh.to_global(Vector3(0.0, grip_y, 0.0))
	var long_dot := mesh.global_basis.y.normalized().dot(thumb)
	var edge_dot := mesh.global_basis.x.normalized().dot(knuckle_edge)
	_check(long_dot > 0.99, "%s actual blade exits on the right thumb-base line (dot %.3f)" % [tag, long_dot])
	_check(edge_dot > 0.99, "%s actual blade roll follows projected right knuckles (dot %.3f)" % [tag, edge_dot])
	_check(grip.distance_to(model.palm_position(false)) < 0.05, "%s grip stays in the hand" % tag)
	_check(mesh_tip.global_position.distance_to(tip.global_position) < 0.001 and tip.global_position.distance_to(base.global_position) > 0.25, "%s trail shares the blade" % tag)

func _check_fisted_handle(rig: KatanaRig) -> void:
	var blade := rig.model.get_node("Mesh") as MeshInstance3D
	var before := rig._source_mesh
	var after := blade.mesh
	_check(after != before and after.get_surface_count() == before.get_surface_count(),
		"skeletal fist uses a fitted handle mesh with the original material slots")
	var unchanged_elsewhere := true
	var changed_wrap := false
	var radius_m := 0.0
	for surface in before.get_surface_count():
		var original: PackedVector3Array = before.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		var fitted: PackedVector3Array = after.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		if original.size() != fitted.size():
			unchanged_elsewhere = false
			continue
		for vertex in original.size():
			var a := original[vertex]
			var b := fitted[vertex]
			unchanged_elsewhere = unchanged_elsewhere and is_equal_approx(a.y, b.y)
			if not KatanaRig._inside_handle(a.y):
				unchanged_elsewhere = unchanged_elsewhere and a.is_equal_approx(b)
				continue
			changed_wrap = changed_wrap or not a.is_equal_approx(b)
			radius_m = maxf(radius_m, (blade.global_basis * Vector3(b.x, 0.0, b.z)).length())
	_check(changed_wrap and radius_m > 0.015 and radius_m < 0.033,
		"fingers can close around a fitted handle (diameter %.3f m)" % (2.0 * radius_m))
	_check(unchanged_elsewhere, "handle fit does not alter guard, blade, pommel or axial length")

func _bone_point(skeleton: Skeleton3D, bone: StringName) -> Vector3:
	return skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin)

func _check_chibi_katana_fallback(player: Node3D) -> void:
	var def := CharacterRegistry.get_def(&"ronin")
	SkinRegistry.select(def, &"ronin_chibi")
	CharacterRegistry.apply_to(player, &"ronin")
	player.set_loadout(WeaponRegistry.build_loadout([&"katana"]))
	player.reset_player()
	await _frames(12)
	await _presented_frame()
	var rig := player.get_node("Motor/ArmRig/Forearm/Sword").find_child("KatanaRig", false, false) as KatanaRig
	_check(rig != null and rig._grip_bones.is_empty() and rig._blade_pose.transform.is_equal_approx(rig._authored_pose),
		"chibi fallback leaves the authored grip transform intact without finger bones")
