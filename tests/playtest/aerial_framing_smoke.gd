extends SmokeBase

## P4-F05: sample the displayed camera's projection and the live ground cues during flight.
## This is geometry evidence, not a pixel-visibility, human-readability or render-FPS verdict.
const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const LAUNCHER := preload("res://game/combat/moveset/aerial/launcher.tres")
const GUARD_BAND := 0.08

var _arena: Node3D
var _rig: AshCombatCamera
var _player: Node3D

func _run() -> void:
	IsolatedUserConfig.begin("aerial_framing")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	PlaytestSession.tutorial = false
	PlaytestSession.fixed_seed = 16904
	_arena = ARENA.instantiate() as Node3D
	root.add_child(_arena)
	current_scene = _arena
	_arena.set_physics_process(false) # No lineup spawns. Camera, actors and physics remain real.
	_rig = _arena.camera_rig as AshCombatCamera
	_player = _arena.player as Node3D
	await _frames(30)
	await _flight(false)
	await _flight(true)
	_arena.queue_free()
	await _frames(4)
	IsolatedUserConfig.end()
	_finish("aerial_framing")

# The center case uses the shipped launcher payload; the corner case increases its vertical
# impulse solely to reach the actual configured ceiling. Contacts are injected; input and
# chain reliability belong to aerial_route_20_smoke. Player motion here is an ordinary Jump.
func _flight(corner: bool) -> void:
	var label := "corner, occluded boom" if corner else "center, clear boom"
	var motor := _player.get_node("Motor") as CharacterBody3D
	var origin := Vector3(-9.0, 0.9, -9.0) if corner else Vector3(0.0, 0.9, 0.0)
	motor.global_position = origin
	motor.velocity = Vector3.ZERO
	var target := _arena.spawn_enemy(&"grunt", Vector3(origin.x + 1.3, 0.0, origin.z)) as AshGrunt
	var obstruction: StaticBody3D
	await _frames(80) # Settle the camera after moving the fixture.
	if corner:
		# Intersect the stock camera clearance ray well behind both actors, inside its supported range.
		obstruction = StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(3.0, 3.0, 3.0)
		collider.shape = box
		obstruction.add_child(collider)
		_arena.add_child(obstruction)
		var focus: Vector3 = _rig.get_camera_snapshot()["focus"]
		obstruction.global_position = focus + focus.direction_to(_rig.global_position) * 10.0
	await _frames(6)
	var payload := LAUNCHER.payload.duplicate(true)
	var tuning: AshAerialTuning = target.air.tuning
	if corner:
		payload["launch_velocity_mps"] = Vector3.UP * sqrt(2.0 * tuning.gravity_mps2 * tuning.max_height_m) * 1.25
	target.receiver.apply_damage(payload)
	input_target = _player
	_key(KEY_SPACE, true)
	var airborne_ticks := 0
	var paired_ticks := 0
	var occluded_ticks := 0
	var apex := 0.0
	var min_visible := INF
	var max_visible := 0.0
	var low_cue := Vector2.ZERO
	var high_cue := Vector2.ZERO
	var bad_pose := 0
	var bad_cues := 0
	var bad_bounds := 0
	var hidden_low_ticks := 0
	var seen_air := false
	for tick: int in 140:
		await physics_frame
		if tick == 14:
			_key(KEY_SPACE, false)
		var h := target.air_height()
		var target_marker := target.get_node_or_null(AshGroundMarker.NODE_NAME) as AshGroundMarker
		var player_marker := _player.get_node_or_null(AshGroundMarker.NODE_NAME) as AshGroundMarker
		if not target.is_airborne():
			if seen_air and motor.is_on_floor():
				break
			continue
		seen_air = true
		airborne_ticks += 1
		apex = maxf(apex, h)
		var snapshot := _rig.get_camera_snapshot()
		if snapshot["occlusion_hit"]:
			occluded_ticks += 1
		if not snapshot["pose_valid"]:
			bad_pose += 1
		var in_view := _safe(motor.global_position - Vector3.UP * 0.8) and _safe(motor.global_position + Vector3.UP * 0.8) and _safe(target.global_position) and _safe(target.global_position + Vector3.UP * 1.8)
		if h < tuning.marker_min_height_m:
			hidden_low_ticks += 1
			if target_marker != null and target_marker.is_visible_in_tree():
				bad_cues += 1
		else:
			if not _tracks(target_marker, target.global_position):
				bad_cues += 1
			else:
				in_view = in_view and _safe(target_marker.global_position)
				var mesh := target_marker.get_child(0) as MeshInstance3D
				var tint := mesh.material_override as StandardMaterial3D
				if h < min_visible:
					min_visible = h
					low_cue = Vector2(mesh.scale.x, tint.albedo_color.a)
				if h > max_visible:
					max_visible = h
					high_cue = Vector2(mesh.scale.x, tint.albedo_color.a)
		if _player._aerial.height() >= tuning.marker_min_height_m and _player._aerial.airborne:
			paired_ticks += 1
			if not _tracks(player_marker, motor.global_position):
				bad_cues += 1
			else:
				in_view = in_view and _safe(player_marker.global_position)
		if not in_view:
			bad_bounds += 1
	_key(KEY_SPACE, false)
	var last_marker := target.get_node_or_null(AshGroundMarker.NODE_NAME) as AshGroundMarker
	_check(airborne_ticks > 20 and paired_ticks > 3 and hidden_low_ticks > 0, label + ": sampled both actors airborne plus below-threshold frames")
	_check(occluded_ticks == (airborne_ticks if corner else 0) and bad_pose == 0, label + ": clearance condition active and pose valid throughout")
	_check(bad_bounds == 0, label + ": actor feet/head and visible ground cues stay inside the 8% frame margin")
	_check(bad_cues == 0 and last_marker != null and not last_marker.is_visible_in_tree() and not target.is_airborne(), label + ": ground cues align with horizontal positions and disappear on landing")
	_check(min_visible <= tuning.marker_min_height_m + 0.25 and max_visible == apex, label + ": near-threshold to apex cue coverage")
	_check(low_cue.x > high_cue.x and low_cue.y > high_cue.y and high_cue.y > 0.0, label + ": marker shrinks and fades without disappearing at apex")
	_check(is_equal_approx(apex, tuning.max_height_m) if corner else apex > 1.0 and apex < tuning.max_height_m, label + ": intended ceiling or stock apex reached")
	print("P4_FRAMING ", label, " ticks=", airborne_ticks, " paired=", paired_ticks, " occluded=", occluded_ticks, " min_visible=", min_visible, " apex=", apex, " bad_pose_cues_bounds=", [bad_pose, bad_cues, bad_bounds])
	if obstruction != null:
		obstruction.queue_free()
	_arena.despawn_enemy(target)
	await _frames(8)

func _tracks(marker: AshGroundMarker, actor: Vector3) -> bool:
	return marker != null and marker.is_visible_in_tree() and marker.global_position.distance_to(Vector3(actor.x, AshGroundMarker.GROUND_LIFT, actor.z)) < 0.01

func _safe(point: Vector3) -> bool:
	var camera := _rig.camera
	if camera.is_position_behind(point):
		return false
	var rect := camera.get_viewport().get_visible_rect()
	var uv := (camera.unproject_position(point) - rect.position) / rect.size
	return uv.x >= GUARD_BAND and uv.x <= 1.0 - GUARD_BAND and uv.y >= GUARD_BAND and uv.y <= 1.0 - GUARD_BAND
