extends SceneTree

# Weapon visuals (CC0 models): every weapon loads on every character, hangs on the hand bone, owns trail
# markers that follow the swing, and references no missing resources.
#   godot --headless --path . --script res://tests/playtest/weapon_visual_smoke.gd

const KEY_J := 74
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
	_check_katana_rotation_fixture()
	_check_orbit_wake()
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	print("WEAPON_VISUAL_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

## Heavy uses two distinct tapered crescent wakes rather than the tiny isolated blade-shaped glows.
func _check_orbit_wake() -> void:
	var rig := WeaponRegistry.get_def(&"twin_blades").offhand_rig_scene.instantiate() as Node3D
	root.add_child(rig)
	var wakes := rig.get_node("OrbitPivot").find_children("*", "MeshInstance3D", true, false).filter(
		func(mesh: Node) -> bool: return not mesh.is_queued_for_deletion())
	_check(wakes.size() == 2, "the orbit draws one fire and one frost wake (%d meshes)" % wakes.size())
	for wake: MeshInstance3D in wakes:
		var mat := wake.material_override as StandardMaterial3D
		_check(wake.mesh is ArrayMesh and mat != null and mat.vertex_color_use_as_albedo,
			"%s is a graduated curved cutting wake, not a spindle" % wake.name)
		if not wake.mesh is ArrayMesh:
			continue
		var arrays: Array = wake.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var extent: AABB = wake.mesh.get_aabb()
		_check(extent.size.z > 0.8 and extent.end.x >= 0.95 and extent.position.x < 0.1,
			"%s spans a substantial curved sweep behind the animated head" % wake.name)
		_check(points.size() == colors.size() and points.size() > 50
			and colors[0].a == 0.0 and colors[-1].a == 0.0,
			"%s has a soft tapered fade rather than a cut-off edge" % wake.name)
		var tinted: bool = false
		var pale_rim: bool = false
		for tint: Color in colors:
			if tint.a > 0.4:
				tinted = tinted or (tint.r > tint.b + 0.25 if wake.name == &"HeatShimmer" else tint.b > tint.r + 0.25)
				pale_rim = pale_rim or (tint.r > 0.65 and tint.g > 0.65 and tint.b > 0.65)
		_check(tinted and pale_rim, "%s has a distinct elemental body and bright cutting edge" % wake.name)
	rig.free()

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
	_check(mesh_node != null and mesh_node.mesh.resource_path == "" and mesh_node.mesh.get_surface_count() == 3, "arrow is the procedural head/shaft/fletching mesh")
	holder.queue_free()

func _check_katana_rotation_fixture() -> void:
	var scene := load("res://game/weapons/katana/katana_rig.tscn") as PackedScene
	var stock := scene.instantiate() as KatanaRig
	var tuned := scene.instantiate() as KatanaRig
	tuned.sword_rotation_degrees = Vector3(13.0, -17.0, 29.0)
	root.add_child(stock)
	root.add_child(tuned)
	var grip: Vector3 = KatanaRig.SPEC["offset"]
	var tuned_basis := Basis.from_euler(tuned.sword_rotation_degrees * (PI / 180.0))
	var stock_tip := stock.model.get_node("Tip") as Marker3D
	var tuned_tip := tuned.model.get_node("Tip") as Marker3D
	var stock_mesh := stock.model.get_node("Mesh") as MeshInstance3D
	var tuned_mesh := tuned.model.get_node("Mesh") as MeshInstance3D
	var stock_base := stock.get_node(stock.trail_base) as Node3D
	var stock_trail_tip := stock.get_node(stock.trail_tip) as Node3D
	var tuned_base := tuned.get_node(tuned.trail_base) as Node3D
	var tuned_trail_tip := tuned.get_node(tuned.trail_tip) as Node3D
	_check(stock.model.transform.is_equal_approx(Transform3D(Basis.IDENTITY, -grip)), "zero Katana rotation preserves stock model pose")
	_check((tuned.model.transform * grip).is_equal_approx(Vector3.ZERO), "tuned Katana rotation keeps the grip pivot fixed")
	_check(tuned.model.transform.basis.is_equal_approx(tuned_basis), "tuned Katana rotation applies to the whole model")
	var stock_mesh_grip := stock_mesh.transform * Vector3(0.0, float(KatanaRig.SPEC["grip_y"]), 0.0)
	var tuned_mesh_grip := tuned_mesh.transform * Vector3(0.0, float(KatanaRig.SPEC["grip_y"]), 0.0)
	_check((stock.model.transform * stock_mesh_grip).is_equal_approx(Vector3.ZERO), "stock mesh grip remains at the rig pivot")
	_check((tuned.model.transform * tuned_mesh_grip).is_equal_approx(Vector3.ZERO), "tuned mesh grip remains at the rig pivot")
	_check(stock_base.position.is_equal_approx((stock.model.transform * stock_tip.position) * KatanaRig.TRAIL_BASE_FRACTION), "stock trail base uses the calibrated tip fraction")
	_check(stock_trail_tip.position.is_equal_approx(stock.model.transform * stock_tip.position), "stock trail tip matches the model tip")
	_check(tuned_base.position.is_equal_approx((tuned.model.transform * tuned_tip.position) * KatanaRig.TRAIL_BASE_FRACTION), "tuned trail base follows the rotated model tip")
	_check(tuned_trail_tip.position.is_equal_approx(tuned.model.transform * tuned_tip.position), "tuned trail tip follows the rotated model tip")
	stock.queue_free()
	tuned.queue_free()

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
	var expected_grip := model.hand_attachment.global_position + grip
	if rig.mounts_at_palm_center() and not model._right_palm.is_zero_approx():
		expected_grip = model.palm_position(false)
	_check(sword.global_position.distance_to(expected_grip) < 0.02, "%s weapon follows the hand anchor" % tag)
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
	# Preserve the authored wrist basis on blades; other rigs still use their
	# calibrated neutral bone basis. Pause writers to detect mount overwrites.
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
	var authored_rotation := Vector3(0.19, -0.47, 0.31)
	if rig.preserves_authored_grip_basis():
		sword.rotation = authored_rotation
	await _frames(6)
	if weapon in [&"katana", &"twin_blades"]:
		_check(sword.rotation.distance_to(authored_rotation) < 0.02, "%s keeps the authored wrist rotation" % tag)
	else:
		var expected_basis := model._hand_transform(model.hand_attachment, model._grip).basis
		_check(sword.global_transform.basis.get_rotation_quaternion().angle_to(expected_basis.get_rotation_quaternion()) < 0.01, "%s keeps the neutral grip basis while mounted" % tag)
	if off_hand != null:
		var off_rotation := Vector3(-0.23, 0.38, -0.17)
		if weapon == &"twin_blades":
			off_hand.rotation = off_rotation
		await _frames(6)
		if weapon == &"twin_blades":
			_check(off_hand.rotation.distance_to(off_rotation) < 0.02, "%s keeps the authored offhand wrist rotation" % tag)
		else:
			var off_expected_basis := model._hand_transform(model.offhand_attachment, model._grip).basis
			_check(off_hand.global_transform.basis.get_rotation_quaternion().angle_to(off_expected_basis.get_rotation_quaternion()) < 0.01, "%s keeps the neutral offhand grip basis while mounted" % tag)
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
	_check(base.global_position.distance_to(tip.global_position) > 0.2, "%s trail markers span the weapon (%.2f m)" % [tag, base.global_position.distance_to(tip.global_position)])
	if weapon == &"katana":
		var blade_tip := rig.get_node_or_null("Model/Tip") as Node3D
		var blade_mesh := rig.get_node_or_null("Model/Mesh") as MeshInstance3D
		_check(blade_tip != null and blade_mesh != null, "%s has an actual blade mesh and tip" % tag)
		if blade_tip != null and blade_mesh != null:
			var mesh_grip := blade_mesh.global_transform * Vector3(0.0, float(KatanaRig.SPEC["grip_y"]), 0.0)
			var local_grip := rig.to_local(mesh_grip)
			var local_tip := rig.to_local(blade_tip.global_position)
			_check(local_grip.is_zero_approx(), "%s actual mesh grip is the mount pivot" % tag)
			_check(local_tip.is_equal_approx(Vector3(float(KatanaRig.SPEC["length"]), 0.0, 0.0)), "%s keeps the authored blade length and axis" % tag)
			_check(mesh_grip.distance_to(sword.global_position) < 0.005, "%s actual mesh grip stays on the hand mount" % tag)
			var expected_base := mesh_grip.lerp(blade_tip.global_position, KatanaRig.TRAIL_BASE_FRACTION)
			_check(base.global_position.distance_to(expected_base) < 0.005, "%s trail base follows the real grip-to-tip axis" % tag)
			_check(tip.global_position.distance_to(blade_tip.global_position) < 0.005, "%s trail tip matches the model" % tag)
	if SWINGS.has(weapon):
		var start := tip.global_position
		var travelled := 0.0
		_key(player, KEY_J, true)
		_key(player, KEY_J, false)
		for i in 24:
			await physics_frame
			travelled = maxf(travelled, tip.global_position.distance_to(start))
		_check(travelled > 0.25, "%s tip moves with the swing (%.2f m)" % [tag, travelled])
	await _frames(20)
