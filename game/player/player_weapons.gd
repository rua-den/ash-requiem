extends RefCounted
## Owns the weapon slots and their rigs: building a slot per loadout entry, swapping the visible rig, animation library
## and runner, and forwarding action, hit and charge notifications to the active rigs. The player stays the composition
## root: it owns the loadout resource, the signals and every combat transition, and keeps `action_runner`, which this
## module points at the active slot.

const BUILTIN_SWORD_MESHES: Array[String] = ["Grip", "Tsuba", "Blade", "BladeEdge"]

## Aligned with the loadout slots: Dictionary {def, actions, runner, rig, offhand} or null.
var slots: Array = []
var active_slot: int = 0

var _p: Object
var _swap_flick: CPUParticles3D
var _offhand_mount: Node3D


func _init(player: Object) -> void:
	_p = player


func active_def() -> WeaponDef:
	if slots.is_empty() or active_slot < 0 or active_slot >= slots.size() or slots[active_slot] == null:
		return null
	return (slots[active_slot] as Dictionary).def as WeaponDef


func slot_count() -> int:
	var count := 0
	for slot in slots:
		if slot != null:
			count += 1
	return count


## Removes every slot rig; the loadout resource itself stays with the player.
func teardown() -> void:
	# Stop the clips first: they target the rig nodes that are about to be removed (else "couldn't resolve track" warnings).
	var clip_player := _p.get_node_or_null(_p.action_animation_player_path) as AnimationPlayer
	if clip_player != null:
		clip_player.stop()
		if clip_player.has_animation_library(&""):
			clip_player.remove_animation_library(&"")  # apply_library re-adds the new weapon's library
		clip_player.clear_caches()
	for slot in slots:
		if slot == null:
			continue
		for key in ["rig", "offhand"]:
			var node: Node = slot.get(key)
			if is_instance_valid(node):
				if node is WeaponRig:
					(node as WeaponRig).on_unequipped()
				if node.get_parent() != null:
					node.get_parent().remove_child(node)
				node.queue_free()
	slots.clear()
	active_slot = 0


## One runner + tuned action list + rig per loadout entry, in loadout order.
func build_slots(defs: Array) -> void:
	for def in defs:
		slots.append(build_slot(def) if def != null else null)


func build_slot(def: WeaponDef) -> Dictionary:
	def = SkillRuntime.weapon_def(def)
	var tuned := WeaponActionTuning.apply(def, AshAerialMoveset.augment(_p._tune_actions(def.actions, def.reach_profiles), def.animation_library, def.opener_id, def.neutral_heavy_id))
	var runner := ActionRunner.new()
	var errors := runner.configure(tuned, def.animation_library, def.opener_id)
	if not errors.is_empty():
		push_warning("weapon %s action set invalid: %s" % [def.id, errors])
	runner.neutral_heavy_id = def.neutral_heavy_id
	AshAerialMoveset.configure_runner(runner)
	runner.buffer_ticks = _p.INPUT_BUFFER_TICKS
	var slot := {"def": def, "actions": tuned, "runner": runner, "rig": null, "offhand": null}
	var sword := _p.get_node_or_null("Motor/ArmRig/Forearm/Sword") as Node3D
	if def.rig_scene != null and sword != null:
		var rig := def.rig_scene.instantiate() as Node3D
		if rig != null:
			rig.visible = false
			sword.add_child(rig)
			slot["rig"] = rig
	if def.offhand_rig_scene != null:
		var mount := _ensure_offhand_mount()
		var off := def.offhand_rig_scene.instantiate() as Node3D
		if mount != null and off != null:
			off.visible = false
			mount.add_child(off)
			slot["offhand"] = off
	return slot


func _ensure_offhand_mount() -> Node3D:
	if _offhand_mount != null and is_instance_valid(_offhand_mount):
		return _offhand_mount
	var motor: Node3D = _p.motor
	if motor == null:
		return null
	_offhand_mount = motor.get_node_or_null("OffhandMount") as Node3D
	if _offhand_mount == null:
		_offhand_mount = Node3D.new()
		_offhand_mount.name = "OffhandMount"
		_offhand_mount.position = Vector3(-0.28, 0.5, -0.05)
		motor.add_child(_offhand_mount)
	return _offhand_mount


## Swaps every visual and the action runner to the given slot in the same tick.
func activate(index: int) -> void:
	var slot: Dictionary = slots[index]
	var def: WeaponDef = slot.def
	active_slot = index
	_p.action_runner = slot.runner
	apply_library(slot)
	var sword := _p.get_node_or_null("Motor/ArmRig/Forearm/Sword") as Node3D
	if sword != null:
		for mesh_name in BUILTIN_SWORD_MESHES:
			var mesh := sword.get_node_or_null(mesh_name) as Node3D
			if mesh != null:
				mesh.visible = def.rig_scene == null
	for i in slots.size():
		var other: Variant = slots[i]
		if other == null:
			continue
		for key in ["rig", "offhand"]:
			var node: Node3D = (other as Dictionary).get(key) as Node3D
			if node != null and is_instance_valid(node):
				node.visible = i == index
	var presenter: Node = _p.get_node_or_null("WeaponPresenter")
	if presenter != null and presenter.has_method("set_pose_overrides"):
		presenter.call("set_pose_overrides", def.pose_overrides)
	var trail := _p.get_node_or_null("SwordTrail") as SwordTrail
	if trail != null:
		trail.apply_style(def.trail, slot.get("rig") as WeaponRig)
	for key in ["rig", "offhand"]:
		var rig := slot.get(key) as WeaponRig
		if rig != null:
			rig.on_equipped(_p)


func apply_library(slot: Dictionary) -> void:
	var def: WeaponDef = slot.def
	var player_node := _p.get_node_or_null(_p.action_animation_player_path) as AnimationPlayer
	if player_node == null or def.animation_library == null:
		return
	if not player_node.has_animation_library(&"") or player_node.get_animation_library(&"") != def.animation_library:
		# stop() on a player whose library was already removed raises "Animation not found" (the clip stays assigned).
		if player_node.has_animation_library(&""):
			player_node.stop()
			player_node.remove_animation_library(&"")
		player_node.add_animation_library(&"", def.animation_library)
		player_node.clear_caches()
	if _p.animation_driver == null:
		_p.animation_driver = PlayerAnimationDriver.new()
		_p.add_child(_p.animation_driver)
	_p.animation_driver.configure(player_node, def.animation_library, slot.actions)


## Plays the swap spark on the forearm (no-op before ensure_swap_flick found a forearm).
func play_swap_flick() -> void:
	if _swap_flick != null:
		_swap_flick.restart()
		_swap_flick.emitting = true


func ensure_swap_flick() -> void:
	if _swap_flick != null and is_instance_valid(_swap_flick):
		return
	var forearm := _p.get_node_or_null("Motor/ArmRig/Forearm") as Node3D
	if forearm == null:
		return
	_swap_flick = CPUParticles3D.new()
	_swap_flick.name = "SwapFlick"
	_swap_flick.position = Vector3(0.45, 0.0, 0.0)
	_swap_flick.one_shot = true
	_swap_flick.emitting = false
	_swap_flick.amount = 14
	_swap_flick.lifetime = 0.3
	_swap_flick.explosiveness = 1.0
	_swap_flick.direction = Vector3.UP
	_swap_flick.spread = 75.0
	_swap_flick.initial_velocity_min = 0.8
	_swap_flick.initial_velocity_max = 2.4
	_swap_flick.gravity = Vector3(0.0, -2.0, 0.0)
	_swap_flick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	quad.material = material
	_swap_flick.mesh = quad
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.8, 0.35, 1.0))
	ramp.set_color(1, Color(0.9, 0.2, 0.03, 0.0))
	_swap_flick.color_ramp = ramp
	forearm.add_child(_swap_flick)


## Calls a WeaponRig hook on the active slot's main and offhand rigs.
func rigs_call(method: String, args: Array) -> void:
	var slot: Variant = slots[active_slot] if active_slot < slots.size() else null
	if slot == null:
		return
	for key in ["rig", "offhand"]:
		var rig := (slot as Dictionary).get(key) as WeaponRig
		if rig != null and is_instance_valid(rig):
			rig.callv(method, args)


func notify_action(snapshot: Dictionary) -> void:
	if slots.is_empty():
		return
	rigs_call("on_action", [StringName(snapshot.get("action_id", &"")), String(snapshot.get("phase", "neutral")), float(snapshot.get("elapsed_seconds", 0.0))])
