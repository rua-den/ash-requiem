extends "res://tests/playtest/support/r2_training_harness.gd"
## Actual prototype casts, actual hit/rail snapshots, and the actual presentation nodes.
## Fixed actor fixtures and a direct draw update synchronize the mesh check to the runner tick, not fabricated casts.

const SEED := 61
const CUE0 := "R2Contact0"
const CUE1 := "R2Contact1"
const SEAM := "R2EpitaphSeam"

func _visible(node: Node3D) -> bool:
	return is_instance_valid(node) and node.is_visible_in_tree()

func _footprint_matches(cue: MeshInstance3D, action: CombatAction, heading: Vector3, index: int) -> bool:
	if not _visible(cue) or not cue.mesh is ArrayMesh or cue.mesh.get_surface_count() != 1:
		return false
	var box: MeleeHitbox = _player.melee_hitbox
	var offsets: Array[Vector3] = box.sample_offsets(action, heading, index)
	var radius: float = box.sample_radius(action, index)
	if offsets.is_empty() or radius <= 0.0:
		return false
	var vertices: PackedVector3Array = cue.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if vertices.is_empty():
		return false
	# Every visible contour vertex must lie within at least one real combat circle. Its total bounds
	# still reach the outer extremes of the sampled union (one angular subdivision tolerance).
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for offset: Vector3 in offsets:
		low = low.min(Vector2(offset.x - radius, offset.z - radius))
		high = high.max(Vector2(offset.x + radius, offset.z + radius))
	var b: AABB = cue.mesh.get_aabb()
	if not Vector2(b.position.x, b.position.z).is_equal_approx(low) and Vector2(b.position.x, b.position.z).distance_to(low) > 0.08:
		return false
	if Vector2(b.end.x, b.end.z).distance_to(high) > 0.08:
		return false
	for v: Vector3 in vertices:
		var inside := false
		for offset: Vector3 in offsets:
			if Vector2(v.x - offset.x, v.z - offset.z).length() <= radius + 0.005:
				inside = true
				break
		if not inside:
			return false
	var motor: Vector3 = _player.motor.global_position
	return Vector2(cue.global_position.x - motor.x, cue.global_position.z - motor.z).length() < 0.02 and cue.global_position.y < motor.y

func _color(cue: MeshInstance3D) -> Color:
	return (cue.material_override as StandardMaterial3D).albedo_color if cue != null and cue.material_override is StandardMaterial3D else Color.TRANSPARENT

func _solid(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	_arena.add_child(body)
	body.global_position = at
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

func _melee_case(weapon: StringName, blocked: bool = false) -> void:
	var selected: StringName = AshR2SkillCatalog.alternate_id(weapon)
	var loadout_ids: Array[StringName] = [weapon]
	if weapon == &"katana":
		loadout_ids.append(&"bow")
	await _open_prototype(loadout_ids, {weapon: selected}, SEED, true)
	_place_player(Vector3.ZERO)
	if weapon == &"katana":
		_spawn_prototype_enemy(&"elite", Vector3(0, 0, -1.15))
		if blocked:
			_solid(Vector3(0, 1, -0.7), Vector3(3, 2, 0.08))
	await _frames(3)
	var fx := _player.get_node("SkillFx") as AshSkillFx
	var skill: AshSkillDef = AshR2SkillCatalog.load_alternate(WeaponRegistry.get_def(weapon))
	_tap(KEY_SEMICOLON if AshR2SkillCatalog.alternate_slot(weapon) == 0 else KEY_P)
	var saw_preview := false
	var saw_active: Array[bool] = [false, false]
	var exact := true
	var hidden := true
	var preview_alpha := 0.0
	var active_alpha := 0.0
	var saw_recovery := false
	var saw_seam := false
	var seam_truth := true
	var cast_seen := false
	for tick: int in 115:
		await physics_frame
		fx._process(0.0)
		var runner: ActionRunner = _player.action_runner
		var action: CombatAction = runner.current_action
		var first: MeshInstance3D = fx.get_node_or_null(CUE0) as MeshInstance3D
		var second: MeshInstance3D = fx.get_node_or_null(CUE1) as MeshInstance3D
		var seam: MeshInstance3D = fx.get_node_or_null(SEAM) as MeshInstance3D
		var snap: Dictionary = _player.skills.r2_seam_snapshot()
		seam_truth = seam_truth and (_visible(seam) == (not snap.is_empty()))
		if not snap.is_empty():
			saw_seam = true
			if seam != null:
				var target: Vector3 = snap.target_position
				var axis: Vector3 = snap.axis
				seam_truth = seam_truth and Vector2(seam.global_position.x-target.x, seam.global_position.z-target.z).length() < 0.03 \
					and absf(seam.global_basis.z.normalized().dot(axis.normalized())) > 0.98
		if action == null or action.action_id != skill.action.action_id:
			if cast_seen:
				hidden = hidden and not _visible(first) and not _visible(second)
			continue
		cast_seen = true
		var elapsed: float = float(runner.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND
		var heading: Vector3 = _player.skills.r2_cast_facing()
		var open: Array = ActionWindows.sample(action, elapsed).open_hit_window_indices
		if elapsed < action.startup_seconds:
			saw_preview = true
			exact = exact and _footprint_matches(first, action, heading, 0)
			preview_alpha = maxf(preview_alpha, _color(first).a)
			if weapon == &"twin_blades":
				exact = exact and _footprint_matches(second, action, heading, 1) and _color(first).r > _color(first).b and _color(second).b > _color(second).r
		elif not open.is_empty():
			var index: int = int(open[0])
			saw_active[index] = true
			var active: MeshInstance3D = first if index == 0 else second
			var other: MeshInstance3D = second if index == 0 else first
			exact = exact and _footprint_matches(active, action, heading, index) and not _visible(other)
			active_alpha = maxf(active_alpha, _color(active).a)
			exact = exact and not _visible(fx.get_node_or_null("R2Rail0") as Node3D) and not fx._reach.visible and not fx._streak.visible
		else:
			saw_recovery = saw_recovery or elapsed >= action.startup_seconds + action.active_seconds
			hidden = hidden and not _visible(first) and not _visible(second)
	_check(cast_seen and saw_preview and saw_active[0] and (weapon != &"twin_blades" or saw_active[1]), "%s actual windup/active window witnesses" % weapon)
	_check(exact and active_alpha > preview_alpha and preview_alpha > 0.0, "%s real contact footprint, accurate active color and geometry" % weapon)
	_check(saw_recovery and hidden, "%s gaps/recovery/neutral hide all contact threat cues" % weapon)
	if weapon == &"katana":
		_check(seam_truth and saw_seam != blocked, "Epitaph real snapshot alone controls marked target and orientation (blocked=%s)" % blocked)
		if not blocked and not _player.skills.r2_seam_snapshot().is_empty():
			_tap(KEY_TAB)
			await _frames(10)
			fx._process(0.0)
			_check(_player.active_weapon().id == &"bow" and _player.skills.r2_seam_snapshot().is_empty() and not _visible(fx.get_node_or_null(SEAM) as Node3D),
				"accepted swap clears real Epitaph seam cue")
	await _close_arena()

func _rail_matches(node: MeshInstance3D, at: Vector3, direction: Vector3) -> bool:
	if not _visible(node):
		return false
	var line := -node.global_basis.z.normalized()
	var start := node.global_position - line * node.global_basis.get_scale().z * 0.5
	return line.dot(direction.normalized()) > 0.99 and start.distance_to(at) < 0.025

func _bow_case(blocked: bool) -> void:
	await _open_prototype([&"bow"], {&"bow": &"bow_twin_rail"}, SEED, true)
	_place_player(Vector3.ZERO)
	if blocked:
		_solid(Vector3(-0.93,1.2,-0.7), Vector3(0.1,0.5,0.2))
	await _frames(12)
	var shooter: BowShooter = _player._weapons.slots[_player._active_slot].rig.shooter
	var fx := _player.get_node("SkillFx") as AshSkillFx
	_tap(KEY_SEMICOLON)
	var preview_seen := false
	var release_seen := false
	var exact := true
	var preview_alpha := 0.0
	var release_alpha := 0.0
	var hidden := true
	for tick: int in 75:
		await physics_frame
		fx._process(0.0)
		var r: ActionRunner = _player.action_runner
		var a: CombatAction = r.current_action
		var rails: Array[MeshInstance3D] = [fx.get_node_or_null("R2Rail0") as MeshInstance3D, fx.get_node_or_null("R2Rail1") as MeshInstance3D]
		if a == null or a.action_id != &"bow_skill_twin_rail_r2":
			hidden = hidden and not _visible(rails[0]) and not _visible(rails[1])
			continue
		var snap: Dictionary = shooter.parallel_snapshot()
		var elapsed: float = float(r.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND
		if elapsed >= a.startup_seconds + a.active_seconds:
			hidden = hidden and not _visible(rails[0]) and not _visible(rails[1])
			continue
		if snap.is_empty():
			continue
		var dir: Vector3 = snap.rail_direction
		if not snap.released:
			preview_seen = true
			exact = exact and snap.rail_origins.size() == 2 and _rail_matches(rails[0], snap.rail_origins[0], dir) and _rail_matches(rails[1], snap.rail_origins[1], dir)
			preview_alpha = maxf(preview_alpha, _color(rails[0]).a)
		else:
			release_seen = true
			var indices: Array = snap.rail_indices
			exact = exact and indices.size() == (1 if blocked else 2) and int(snap.arrows) == indices.size()
			for i: int in range(2):
				var j: int = indices.find(i)
				if j >= 0:
					exact = exact and _rail_matches(rails[i], snap.rail_spawned[j], dir)
					release_alpha = maxf(release_alpha, _color(rails[i]).a)
				else:
					exact = exact and i in snap.rail_blocked and not _visible(rails[i])
	_check(preview_seen and release_seen and exact and release_alpha > preview_alpha and preview_alpha > 0.0 and hidden,
		"Twin Rail actual planned and spawned-only short cues; no blocked phantom or recovery trail (blocked=%s)" % blocked)
	await _close_arena()

func _original() -> void:
	await _open_prototype([&"katana"], {}, SEED, true)
	_place_player(Vector3.ZERO)
	var fx := _player.get_node("SkillFx") as AshSkillFx
	_tap(KEY_P)
	var legacy := false
	var no_r2 := true
	for tick: int in 75:
		await physics_frame
		fx._process(0.0)
		legacy = legacy or fx._reach.visible or fx._streak.visible or fx._ring.visible
		for path: String in [CUE0, CUE1, SEAM, "R2Rail0", "R2Rail1"]:
			no_r2 = no_r2 and not _visible(fx.get_node_or_null(path) as Node3D)
	_check(legacy and no_r2, "ordinary Vesper Single Point retains legacy presentation and never R2 cues")
	await _close_arena()

func _run() -> void:
	IsolatedUserConfig.begin("r2_alternate_cue")
	InputSettings.reset_to_defaults()
	_check(SkeletalAnimator.attack_spec("katana_skill_epitaph_r2") == SkeletalAnimator.SLICE_D
		and SkeletalAnimator.attack_spec("gauntlets_skill_anvil_gate_r2") == SkeletalAnimator.HEAVY_CHOP
		and SkeletalAnimator.attack_spec("chain_whip_skill_reave_line_r2") == SkeletalAnimator.SLICE_H
		and SkeletalAnimator.attack_spec("twin_blades_skill_cross_weave_r2") == SkeletalAnimator.SLICE_D,
		"structural new-ID pose choice: deliberate diagonal, chop, frontal whip and existing Twin cut")
	_check(SkeletalAnimator.attack_spec("heavy_neutral") == SkeletalAnimator.HEAVY_CHOP
		and SkeletalAnimator.attack_spec("chain_whip_light_2") == SkeletalAnimator.SLICE_D
		and SkeletalAnimator.attack_spec("twin_blades_light_1") == SkeletalAnimator.SLICE_H
		and WeaponRegistry.get_def(&"bow").rig_drives_attack, "old body clips and bow-owned pose unchanged")
	for weapon: StringName in [&"katana", &"gauntlets", &"twin_blades", &"chain_whip"]:
		await _melee_case(weapon)
	await _melee_case(&"katana", true)
	await _bow_case(false)
	await _bow_case(true)
	await _original()
	IsolatedUserConfig.end()
	_finish("R2_ALTERNATE_CUE")
