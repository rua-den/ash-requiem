extends SmokeBase
## Regression: checking the ready pose alone missed nearly 90 degrees of relative
## rotation in one combat tick. Observe the real mesh in the live hand's local
## frame, not the direction of the player's body or the procedural arm mount.
const PLAYER := preload("res://game/player/player_combat.tscn")
const SKINS := {&"ronin": &"kane_r4_graphite", &"kagari": &"kagari_r34"}
const STEPS := 220
const MAX_GRIP_SLIP_DEG := 3.0 # allows numerical/import differences, not a spinning handle
const MAX_PALM_ERROR_M := 0.025
const MAX_TIP_ERROR_M := 0.003

func _run() -> void:
	IsolatedUserConfig.begin("sword_grip_motion")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(40, 1, 40)
	collider.shape = shape
	floor_body.position.y = -0.5
	floor_body.add_child(collider)
	root.add_child(floor_body)
	for fighter: StringName in SKINS:
		for weapon: StringName in [&"twin_blades", &"katana"]:
			await _exercise(fighter, weapon)
	floor_body.queue_free()
	IsolatedUserConfig.end()
	_finish("SWORD_GRIP_MOTION")

func _exercise(fighter: StringName, weapon: StringName) -> void:
	var tag := "%s/%s" % [fighter, weapon]
	_check(SkinRegistry.select(CharacterRegistry.get_def(fighter), SKINS[fighter]), tag + " skin")
	var player := PLAYER.instantiate() as Node3D
	root.add_child(player)
	input_target = player
	CharacterRegistry.apply_to(player, fighter)
	var model := player.get_node("Motor/Body/CharModel") as SkeletalCharacterModel
	var def := WeaponRegistry.get_def(weapon) as WeaponDef
	var expected := def.light_chain
	_check(player.set_loadout(WeaponRegistry.build_loadout([weapon])), tag + " equipped")
	player.reset_player()
	await _frames(24)
	await create_timer(0.0).timeout
	var hands: Array[Dictionary] = []
	for left: bool in ([false, true] if weapon == &"twin_blades" else [false]):
		var state := _setup(player, model, weapon, left)
		_check(not state.is_empty(), tag + " physical blade and tip marker")
		if state.is_empty():
			player.queue_free()
			await process_frame
			return
		hands.append(state)
	var count := 0
	var queued := -1
	var seen: Array[StringName] = []
	var phases := {}
	var sim_trace := PackedStringArray()
	var runner: ActionRunner = player.action_runner
	for sample in STEPS:
		var action := runner.current_action
		if sample == 12:
			_tap(KEY_J)
			count = 1
		elif count < expected.size() and action != null and queued != runner.instance_id:
			if runner.elapsed_ticks / 60.0 >= action.startup_seconds + 0.85 * action.active_seconds:
				queued = runner.instance_id
				count += 1
				_tap(KEY_J)
		elif sample == 144:
			_tap(KEY_O)
		await physics_frame
		await create_timer(0.0).timeout # final evaluated bone attachments, even in headless CI
		# The swing into the blow: the blade connects (and hitstop freezes it) on the first active tick.
		var current := runner.current_action
		var from_contact := 0 if current == null else runner.elapsed_ticks - ceili(current.startup_seconds * 60.0 - 1e-6)
		var cutting := current != null and from_contact >= -4 and from_contact <= 1
		var id := runner.current_action_id
		var phase := String(runner.snapshot()["phase"])
		if not id.is_empty():
			if not seen.has(id):
				seen.append(id)
			phases["%s:%s" % [id, phase]] = true
		var motor: Node3D = player.get_node("Motor")
		var pos := Vector3i((motor.global_position * 1000.0).round())
		sim_trace.append("%s:%s:%d:%s:%s" % [id, phase, runner.elapsed_ticks, player.get_state_label(), pos])
		for h: Dictionary in hands:
			_measure(h, model, id, phase, sample, cutting)
	var reached := seen.has(&"launcher")
	for id: StringName in expected:
		reached = reached and seen.has(id) and phases.has("%s:active" % id)
	_check(reached and phases.has("%s:recovery" % expected.back()) and player.get_state_label() == "idle", tag + " full J chain, launcher and return: %s" % [seen])
	print("SWORD_SIM ", tag, " samples=", STEPS, " sha256=", "\n".join(sim_trace).sha256_text())
	for h: Dictionary in hands:
		var hand_tag := tag + (" left" if h["left"] else " right")
		_check(h["tilt_ready"] > 0.60, hand_tag + " points up on return")
		if weapon == &"twin_blades":
			_check(h["out_ready"] > 0.60, hand_tag + " physical cutting edge faces outward on return")
		_check(h["max_gap"] <= MAX_PALM_ERROR_M, hand_tag + " palm center")
		_check(h["max_tip"] <= MAX_TIP_ERROR_M, hand_tag + " trail tip on physical mesh at every sampled pose (%.4f m)" % h["max_tip"])
		_check(h["sweep"] > 0.18, hand_tag + " mesh sweeps through space relative to the body, not frozen")
		_check(h["max_slip"] <= MAX_GRIP_SLIP_DEG, hand_tag + " whole sword retains the same fit in the animated hand (%.2f deg)" % h["max_slip"])
		print("SWORD_POSE ", hand_tag, " peak_step_deg=%.3f max_slip_deg=%.3f worst_tick=%s peak_chain3_step_deg=%.3f max_gap_mm=%.3f tip_error_mm=%.3f sweep_m=%.3f" % [h["max_step"], h["max_slip"], h["worst"], h["third_step"], 1000.0 * h["max_gap"], 1000.0 * h["max_tip"], h["sweep"]])
		if not h["left"]:
			var lead: float = h["lead_sum"] / maxf(0.00001, h["lead_weight"])
			# Require the third cut to read as a cut, not a flat slap. Score the
			# moving primary blade in the six samples around the blow only.
			_check(h["lead_count"] >= 3 and lead > 0.35,
				hand_tag + " cutting edge leads third slash into the blow (%.3f)" % lead)
			print("SWORD_CUT3 ", hand_tag, " active_peak_step_deg=%.3f edge_lead=%.3f positive=%d/%d" % [h["active_step"], lead, h["lead_positive"], h["lead_count"]])
	player.queue_free()
	await process_frame

func _setup(player: Node3D, model: SkeletalCharacterModel, weapon: StringName, left: bool) -> Dictionary:
	var mount := player.get_node("Motor/OffhandMount" if left else "Motor/ArmRig/Forearm/Sword")
	var rig: WeaponRig
	for child in mount.get_children():
		if child is WeaponRig and child.is_visible_in_tree() and not child.is_queued_for_deletion():
			rig = child
			break
	if rig == null:
		return {}
	var path := "LArm/LFore/LHand/Blade/Model/Mesh" if left else ("Blade/Model/Mesh" if weapon == &"twin_blades" else "Model/Mesh")
	var mesh := rig.get_node_or_null(path) as MeshInstance3D
	var tip := rig.get_node_or_null(rig.trail_tip) as Node3D
	var bone := model.offhand_attachment if left else model.hand_attachment
	if mesh == null or tip == null or bone == null:
		return {}
	var local_tip := mesh.to_local(tip.global_position)
	var nearest := Vector3.INF
	var nearest_dist := INF
	for surface in mesh.mesh.get_surface_count():
		var pts: PackedVector3Array = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for pt in pts:
			var dist := pt.distance_squared_to(local_tip)
			if dist < nearest_dist:
				nearest_dist = dist
				nearest = pt
	if not nearest.is_finite():
		return {}
	var relative := (bone.global_basis.orthonormalized().inverse() * mesh.global_basis.orthonormalized()).get_rotation_quaternion()
	var motor := player.get_node("Motor") as Node3D
	return {
		"weapon": weapon, "left": left, "mesh": mesh, "tip": tip, "vertex": nearest, "bone": bone,
		"ref": relative, "prev": relative, "motor": motor, "start": motor.to_local(tip.global_position),
		"max_slip": 0.0, "max_step": 0.0, "worst": 0, "max_gap": 0.0, "max_tip": 0.0, "sweep": 0.0,
		"third_step": 0.0, "out_ready": 0.0, "tilt_ready": 0.0, "active_step": 0.0, "prev_axis": Vector3.ZERO,
		"lead_weight": 0.0, "lead_sum": 0.0, "lead_positive": 0, "lead_count": 0,
	}

func _measure(h: Dictionary, model: SkeletalCharacterModel, id: StringName, phase: String, sample: int, cutting: bool) -> void:
	var mesh: MeshInstance3D = h["mesh"]
	var tip: Node3D = h["tip"]
	var bone: BoneAttachment3D = h["bone"]
	var motor: Node3D = h["motor"]
	var relative := (bone.global_basis.orthonormalized().inverse() * mesh.global_basis.orthonormalized()).get_rotation_quaternion()
	var before: Quaternion = h["prev"]
	var reference: Quaternion = h["ref"]
	var step := rad_to_deg(before.angle_to(relative))
	h["max_slip"] = maxf(h["max_slip"], rad_to_deg(reference.angle_to(relative)))
	if step > float(h["max_step"]):
		h["max_step"] = step
		h["worst"] = sample
	if id in [&"twin_blades_light_3", &"light_finish"]:
		h["third_step"] = maxf(h["third_step"], step)
	var tip_axis := (tip.global_position - mesh.global_position).normalized()
	var prior_axis: Vector3 = h["prev_axis"]
	# Signed edge-to-sweep statistic only for the primary moving blade of cut 3.
	# Exclude translation/whole-body lunges, nearly stationary frames and thrusts.
	# This is a description of the authored cut, NOT a rigid world-outward rule.
	if not h["left"] and id in [&"twin_blades_light_3", &"light_finish"] and cutting:
		h["active_step"] = maxf(h["active_step"], step)
		var travel := (tip_axis - prior_axis).slide(tip_axis)
		if travel.length() > 0.06:
			var edge := mesh.global_basis.x.normalized()
			var signed_lead := edge.dot(travel.normalized())
			# Vesper has bevels on both ±X; Ember/Rime retain the identifiable outer +X edge.
			if h["weapon"] == &"katana":
				signed_lead = absf(signed_lead)
			h["lead_sum"] += signed_lead * travel.length()
			h["lead_weight"] += travel.length()
			h["lead_count"] += 1
			h["lead_positive"] += int(signed_lead > 0.0)
	h["prev_axis"] = tip_axis
	h["prev"] = relative
	h["max_tip"] = maxf(h["max_tip"], tip.global_position.distance_to(mesh.to_global(h["vertex"])))
	h["max_gap"] = maxf(h["max_gap"], mesh.global_position.distance_to(model.palm_position(h["left"])))
	h["sweep"] = maxf(h["sweep"], motor.to_local(tip.global_position).distance_to(h["start"]))
	if sample == STEPS - 1:
		h["out_ready"] = mesh.global_basis.x.normalized().dot(motor.global_basis.x.normalized()) * (-1.0 if h["left"] else 1.0)
		h["tilt_ready"] = (tip.global_position - mesh.global_position).normalized().y
