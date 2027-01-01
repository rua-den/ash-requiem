extends RefCounted
## Owns the weapon slots and their rigs: building a slot per loadout entry, swapping the visible rig, animation library
## and runner, and forwarding action, hit and charge notifications to the active rigs. It also owns the switch buffer,
## cooldown and legality, the combo carry after a switch-cancel, and the charge hold and release. The player stays the composition root: it owns the
## loadout resource, the signals and every combat transition, and keeps `action_runner`, which this module points at the
## active slot.

const PlayerUltimate = preload("res://game/player/player_ultimate.gd")
const PlayerSkills = preload("res://game/player/player_skills.gd")
const BUILTIN_SWORD_MESHES: Array[String] = ["Grip", "Tsuba", "Blade", "BladeEdge"]
const SWITCH_COOLDOWN_TICKS := 6
const SWITCH_CARRY_TICKS := 24

## Aligned with the loadout slots: Dictionary {def, actions, runner, rig, offhand} or null.
var slots: Array = []
var active_slot: int = 0

## Hold state of a charge action (bow draw): frozen at the end of startup while heavy is held.
var charge_frozen: bool = false
var charge_ticks: int = 0
var charge_level: int = 0

var _p: Object
var _last_switch_tick: int = -1000
var _switch_buffer_tick: int = -1000
var _carry_step: int = 0
var _carry_until: int = -1000
var _carry_pending: StringName = &""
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
	var tuned := WeaponActionTuning.apply(def, AshAerialMoveset.augment(_p._tune_actions(def.actions, def.reach_profiles), def.animation_library, def.opener_id, def.neutral_heavy_id, def.air_dive_pitch_degrees))
	tuned = tuned.duplicate()
	tuned.append(PlayerUltimate.action_for(tuned, def))
	tuned.append_array(PlayerSkills.actions_for(def, _p))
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
	_p.skills.refresh_power()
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


# --- switching

## Cancels a buffered switch press and any pending combo carry (hit, reset or loadout change).
func clear_switch_state() -> void:
	_switch_buffer_tick = -1000
	_carry_step = 0
	_carry_pending = &""


func clear_switch_buffer() -> void:
	_switch_buffer_tick = -1000


func pull_buffer() -> void:
	while _p._consume_edge(&"weapon_switch"):
		if slots.is_empty():
			continue
		if slot_count() < 2:
			_p.weapon_switch_denied.emit("only_one_weapon")
			continue
		_switch_buffer_tick = _p.physics_tick


func step_switch() -> void:
	if _p.physics_tick - _switch_buffer_tick > _p.INPUT_BUFFER_TICKS:
		return
	if switch_legal():
		_switch_buffer_tick = -1000
		_do_switch()


## Neutral / moving / guarding / dodging are instant; recovery opens at a hit-cancel or whiff-cancel point.
func switch_legal() -> bool:
	if slot_count() < 2 or _p._dead or _p._hitstun_left > 0 or _p._issen_left > 0 or _p._zip_left > 0:
		return false
	if _p.physics_tick - _last_switch_tick < SWITCH_COOLDOWN_TICKS:
		return false
	if _p.melee_hitbox != null and _p.melee_hitbox.is_feedback_held():
		return false
	var runner: ActionRunner = _p.action_runner
	if runner == null or runner.current_action == null or charge_frozen:
		return true
	var snap := runner.snapshot()
	var phase := String(snap.get("phase", "neutral"))
	if phase == "neutral" or phase == "terminal":
		return true
	if phase != "recovery":
		return false
	var action: CombatAction = runner.current_action
	if _p._hit_instance_id == int(snap.get("instance_id", 0)):
		return _p._can_interrupt_action()
	var role := WeaponDef.swing_role(action)
	if role == &"heavy" or role == &"dash":
		return false
	return _p._can_interrupt_action()


func _do_switch() -> void:
	var from_index := active_slot
	var loadout: WeaponLoadout = _p.weapon_loadout
	var to_index := loadout.other() if loadout != null else active_slot
	if to_index == from_index or to_index >= slots.size() or slots[to_index] == null:
		return
	var old: Dictionary = slots[from_index]
	var incoming: Dictionary = slots[to_index]
	var old_runner: ActionRunner = old.runner
	var new_runner: ActionRunner = incoming.runner
	var cancel := old_runner.current_action != null
	var carry := 0
	var pending: StringName = &""
	if cancel and _p._hit_instance_id == old_runner.instance_id:
		var found: int = (old.def as WeaponDef).light_chain.find(old_runner.current_action_id)
		if found >= 0:
			carry = found + 1
			pending = old_runner.get_buffered_action()
	var state_before: String = _p.get_state_label()
	for key in ["rig", "offhand"]:
		var rig := old.get(key) as WeaponRig
		if rig != null:
			rig.on_unequipped()
	old_runner.reset("weapon_switch")
	if _p.melee_hitbox != null:
		_p.melee_hitbox.reset()
	reset_charge()
	new_runner.instance_id = maxi(new_runner.instance_id, old_runner.instance_id)
	new_runner.reset("weapon_switch")
	_p._hit_instance_id = -1
	_p._latched_facing_instance = 0
	_p._lunge_speed = 0.0
	if loadout != null:
		loadout.active = to_index
	_p.skills.clear_buffered_press()
	activate(to_index)
	_last_switch_tick = _p.physics_tick
	_switch_buffer_tick = -1000
	_carry_step = carry
	_carry_pending = pending
	_carry_until = _p.physics_tick + SWITCH_CARRY_TICKS
	play_swap_flick()
	_p.weapon_switched.emit(to_index, incoming.def, cancel)
	_p.weapon_log.emit("weapon_switch", {"from": String((old.def as WeaponDef).id), "to": String((incoming.def as WeaponDef).id), "cancel": cancel, "carry_step": carry, "player_state": state_before})


## After a switch-cancel, the next attack within SWITCH_CARRY_TICKS continues the combo on the new weapon.
func try_carry() -> void:
	if _carry_step <= 0:
		return
	var runner: ActionRunner = _p.action_runner
	if _p.physics_tick > _carry_until or runner == null or runner.current_action != null:
		_carry_step = 0
		_carry_pending = &""
		return
	var def := active_def()
	if def == null:
		return
	var kind := _carry_pending
	_carry_pending = &""
	if kind == &"":
		for pending in _p.collector.peek_edges():
			if pending["edge"] == "pressed" and pending["action"] in ["attack", "heavy_attack"]:
				var edge: Dictionary = _p.collector.consume_edge(StringName(pending["action"]), "pressed", int(pending["tick"]), int(pending["tick"]))
				if not edge.is_empty():
					kind = StringName(edge["action"])
					break
	if kind == &"":
		return
	var target_id: StringName = &""
	if kind == &"attack" and not def.light_chain.is_empty():
		target_id = def.light_chain[mini(_carry_step, def.light_chain.size() - 1)]
	elif kind == &"heavy_attack":
		target_id = def.heavy_by_step[_carry_step] if _carry_step < def.heavy_by_step.size() else def.neutral_heavy_id
	_carry_step = 0
	if target_id != &"" and runner.has_action(target_id):
		runner.force_start(target_id)


# --- charge

func reset_charge() -> void:
	var had := charge_level != 0 or charge_frozen or charge_ticks != 0
	charge_frozen = false
	charge_ticks = 0
	charge_level = 0
	if had:
		_p.charge_changed.emit(0, 0.0)
		rigs_call("on_charge", [0, 0.0])


## Holds the charge action at the end of its startup while heavy is held; release starts the level's follow-up.
func step_charge(snapshot: Dictionary) -> Dictionary:
	var def := active_def()
	var runner: ActionRunner = _p.action_runner
	if def == null or def.charge_action_id == &"" or runner == null:
		return snapshot
	if runner.current_action == null or runner.current_action_id != def.charge_action_id:
		reset_charge()
		return snapshot
	var hold_tick := maxi(ceili(runner.current_action.startup_seconds * float(ActionRunner.TICKS_PER_SECOND) - 1e-6) - 1, 0)
	if runner.elapsed_ticks < hold_tick:
		return snapshot
	if _p.collector.get_held(&"heavy_attack"):
		runner.elapsed_ticks = hold_tick
		charge_frozen = true
		charge_ticks += 1
		var thresholds := def.charge_level_ticks
		var level := 0
		for i in thresholds.size():
			if charge_ticks >= thresholds[i]:
				level = i
		var top := float(maxi(thresholds[thresholds.size() - 1], 1)) if thresholds.size() > 0 else 1.0
		var ratio := clampf(float(charge_ticks) / top, 0.0, 1.0)
		charge_level = level
		_p.charge_changed.emit(level, ratio)
		rigs_call("on_charge", [level, ratio])
		return runner.snapshot()
	var released_level := charge_level
	reset_charge()
	if def.charge_release_ids.is_empty():
		return snapshot
	var release_id := def.charge_release_ids[clampi(released_level, 0, def.charge_release_ids.size() - 1)]
	var release_dir: Vector3 = _p._release_facing()
	_p.motor.facing = release_dir
	_p._dash_dir = release_dir # movement actions (the dive) travel along _dash_dir, which was left over from the last dodge
	if runner.force_start(release_id):
		_p._hit_instance_id = -1
		_p.weapon_log.emit("weapon_charge_release", {"weapon": String(def.id), "level": released_level})
		return runner.snapshot()
	return snapshot
