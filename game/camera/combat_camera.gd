class_name AshCombatCamera
extends Node3D

const ViewCover := preload("res://game/camera/view_cover.gd")
const VIEW_COVER_REACH := 8.0

const ORTHO_SIZE := 14.0  # legacy framing, kept for reference
## Zoom is the ortho size (bigger = farther). Combat reads it only through is_in_logical_viewport (Lab: ranged shots
## and follow-up targets must be on screen).
const ZOOM_DEFAULT := 16.5
const ZOOM_MIN := 5.0
const ZOOM_MAX := 24.0
const ZOOM_WHEEL_STEP := 1.2
const ZOOM_HOLD_RATE := 9.0  # ortho units per second while a zoom key/button is held
const ZOOM_RESPONSE := 10.0
const ZOOM_SAVE_DELAY := 0.6
const BASE_YAW_DEG := 45.0
const PITCH_DEG := 52.0
const NOMINAL_BOOM := 26.1
const FOCUS_RESPONSE := 8.0
const MAX_ORDINARY_STEP := 0.25
const MIN_BOOM_DISTANCE := 5.0
const HIT_BUFFER := 0.35
const HIT_DISTANCE_TOLERANCE := 0.0001
const SUPPORTED_HIT_DISTANCE := MIN_BOOM_DISTANCE + HIT_BUFFER
const WORLD_MASK := 1
const SHAKE_MAX_OFFSET := 0.35  # world units at 100 % and strength 1.0
const SHAKE_DECAY := 4.0  # strength per second

## Hit presentation asks for a shake here; the camera consumes it (presentation only).
static var _pending_shake := 0.0

static func request_shake(strength: float) -> void:
	_pending_shake = maxf(_pending_shake, strength)

@onready var camera: Camera3D = $Camera3D
var _player_anchor: Node3D
var _subject_anchor: Node3D
var _arena_floor_y := 0.0
var follow_terrain := false
var _focus_current := Vector3.ZERO
var _requested_focus := Vector3.ZERO
var _camera_position := Vector3.ZERO
var _initialized := false
var _verified_pose := false
var _has_verified_display_ever := false
var _boom_distance := NOMINAL_BOOM
var _unsupported_reason := ""
var _last_hit_distance := NOMINAL_BOOM
var _last_clearance := NOMINAL_BOOM
var _last_occlusion_hit := false
var _last_delta := 0.0
## Invisible arena boundary colliders must not count as camera occluders (they are 10 m tall and froze the rig near the S/E walls).
var occlusion_excludes: Array[RID] = []
var _view_covers: Array[ViewCover] = []
var _shake := 0.0
var _shake_time := 0.0
var _zoom_target := ZOOM_DEFAULT
var _zoom_dirty_for := -1.0

func _ready() -> void:
	process_physics_priority = 10
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	InputSettings.register_runtime_actions()
	_zoom_target = GameSettings.camera_zoom()
	camera.size = _zoom_target
	camera.current = true
	_pending_shake = 0.0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP:
			set_zoom_target(_zoom_target - ZOOM_WHEEL_STEP)
		elif button == MOUSE_BUTTON_WHEEL_DOWN:
			set_zoom_target(_zoom_target + ZOOM_WHEEL_STEP)

func _process(delta: float) -> void:
	var held := Input.get_action_strength(InputSettings.ZOOM_OUT_ACTION) - Input.get_action_strength(InputSettings.ZOOM_IN_ACTION)
	if not is_zero_approx(held):
		set_zoom_target(_zoom_target + held * ZOOM_HOLD_RATE * delta)
	step_zoom(delta)

## Clamped zoom request (ortho size); persisted shortly after the last change.
func set_zoom_target(size: float) -> void:
	var clamped := clampf(size, ZOOM_MIN, ZOOM_MAX)
	if is_equal_approx(clamped, _zoom_target):
		return
	_zoom_target = clamped
	_zoom_dirty_for = 0.0

func zoom_target() -> float:
	return _zoom_target

## Smooths camera.size toward the target and flushes the saved choice once it stops changing.
func step_zoom(delta: float) -> void:
	camera.size = lerpf(camera.size, _zoom_target, 1.0 - exp(-ZOOM_RESPONSE * delta))
	if absf(camera.size - _zoom_target) < 0.002:
		camera.size = _zoom_target
	if _zoom_dirty_for >= 0.0:
		_zoom_dirty_for += delta
		if _zoom_dirty_for >= ZOOM_SAVE_DELAY:
			_zoom_dirty_for = -1.0
			GameSettings.set_camera_zoom(_zoom_target)

func _exit_tree() -> void:
	_restore_view_covers()
	if _zoom_dirty_for >= 0.0:
		_zoom_dirty_for = -1.0
		GameSettings.set_camera_zoom(_zoom_target)  # flush a pending debounced save

func bind_anchors(player_anchor: Node3D, relevant_subject: Node3D = null, arena_floor_y: float = 0.0) -> void:
	_player_anchor = player_anchor
	_subject_anchor = relevant_subject
	_arena_floor_y = arena_floor_y
	_collect_view_covers()
	reset_pose()

func follow_floor(y: float) -> void:
	_arena_floor_y = y

## Soft camera framing toward a locked enemy (no pose reset); null clears it.
func set_subject(subject: Node3D) -> void:
	_subject_anchor = subject

func clear_subject() -> void:
	_subject_anchor = null

## Explicit discontinuities (fall recovery or a new checkpoint) cannot be
## smoothed through walls or several rooms of empty space.
func teleport_to_floor(y: float) -> void:
	_arena_floor_y = y
	_has_verified_display_ever = false
	_subject_anchor = null
	reset_pose()

func reset_pose() -> void:
	_restore_view_covers()
	var preserve_display := _has_verified_display_ever
	var focus := _desired_focus()
	_requested_focus = focus
	if not preserve_display:
		_focus_current = focus
		_boom_distance = NOMINAL_BOOM
		_camera_position = _nominal_position(focus)
	global_position = _camera_position
	_set_fixed_basis()
	reset_physics_interpolation()
	_initialized = true
	_verified_pose = false
	_unsupported_reason = "unverified_until_first_ray"
	_last_hit_distance = NOMINAL_BOOM
	_last_clearance = NOMINAL_BOOM
	_last_occlusion_hit = false

func _physics_process(delta: float) -> void:
	_step_pose(delta)
	apply_shake(delta)

## Screen shake as a view-only offset on the camera (never touches the rig pose or combat state).
func apply_shake(delta: float) -> void:
	var percent := GameSettings.shake_percent()
	if percent <= 0:
		_pending_shake = 0.0
		_shake = 0.0
	else:
		_shake = maxf(_shake, _pending_shake)
		_pending_shake = 0.0
	if _shake <= 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		return
	_shake_time += delta
	var amp := _shake * _shake * SHAKE_MAX_OFFSET * float(percent) / 100.0
	camera.h_offset = amp * sin(_shake_time * 71.0)
	camera.v_offset = amp * sin(_shake_time * 83.0 + 1.3)
	_shake = maxf(_shake - SHAKE_DECAY * delta, 0.0)

## Same step, returning the diagnostics snapshot (tests and the arena read it).
func step_camera(delta: float) -> Dictionary:
	_step_pose(delta)
	return get_camera_snapshot()

## Advances the boom one tick without building a snapshot (the per-tick caller never reads it).
func _step_pose(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		_verified_pose = false
		_unsupported_reason = "invalid_camera_step"
		return
	if not _has_valid_player():
		_verified_pose = false
		_unsupported_reason = "missing_player_anchor"
		return
	_last_delta = delta
	if not _initialized:
		reset_pose()
	var target_focus := _desired_focus()
	var candidate_focus := _bounded_focus(_focus_current, target_focus, delta)
	_requested_focus = target_focus
	var direction := _boom_direction()
	var nominal := candidate_focus + direction * NOMINAL_BOOM
	var ray := PhysicsRayQueryParameters3D.create(candidate_focus, nominal)
	ray.collision_mask = WORLD_MASK
	ray.exclude = occlusion_excludes
	ray.collide_with_areas = false
	ray.collide_with_bodies = true
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(ray)
	var obstructing: Array[ViewCover] = []
	# A marked solid cover is close to the fighter, often much closer than the
	# wide orthographic lens can safely retract. Skip only its RID on this
	# camera query, then check every further ordinary world obstruction as before.
	if follow_terrain and not _view_covers.is_empty():
		while not hit.is_empty():
			var cover := _cover_for(hit.rid)
			if cover == null: break
			obstructing.append(cover)
			var exclusions := ray.exclude
			exclusions.append(cover.body.get_rid())
			ray.exclude = exclusions
			hit = space.intersect_ray(ray)
	_last_occlusion_hit = not hit.is_empty()
	_last_hit_distance = NOMINAL_BOOM
	_last_clearance = NOMINAL_BOOM
	_unsupported_reason = ""
	var desired_boom := NOMINAL_BOOM
	if not hit.is_empty():
		_last_hit_distance = candidate_focus.distance_to(hit["position"])
		_last_clearance = _last_hit_distance - HIT_BUFFER
		if follow_terrain:
			# Orthographic projection retains scale even inside the normal Lab boom.
			desired_boom = clampf(_last_clearance, 0.4, NOMINAL_BOOM)
		else:
			if _last_hit_distance < SUPPORTED_HIT_DISTANCE - HIT_DISTANCE_TOLERANCE:
				_unsupported_reason = "world_hit_inside_supported_envelope"
				return
			desired_boom = MIN_BOOM_DISTANCE if _last_hit_distance <= SUPPORTED_HIT_DISTANCE + HIT_DISTANCE_TOLERANCE else clampf(_last_clearance, MIN_BOOM_DISTANCE, NOMINAL_BOOM)
	_focus_current = candidate_focus
	var moving_inward := desired_boom < _boom_distance
	if moving_inward and _last_occlusion_hit:
		_boom_distance = desired_boom
	else:
		var focus_only_origin := _focus_current + direction * _boom_distance
		var residual := maxf(0.0, MAX_ORDINARY_STEP - focus_only_origin.distance_to(_camera_position))
		_boom_distance = move_toward(_boom_distance, desired_boom, residual)
	_camera_position = _focus_current + direction * _boom_distance
	global_position = _camera_position
	_set_fixed_basis()
	_update_view_covers(space, direction, obstructing, delta)
	_verified_pose = true
	_has_verified_display_ever = true
	return

## Explicitly paired visuals only, within our own arena. Lab has no such opt-ins.
func _collect_view_covers() -> void:
	_restore_view_covers()
	_view_covers.clear()
	if not follow_terrain: return
	var arena := get_parent()
	for node: Node in get_tree().get_nodes_in_group(ViewCover.GROUP):
		if node is StaticBody3D and arena.is_ancestor_of(node):
			var cover := ViewCover.new()
			if cover.prepare(node):
				_view_covers.append(cover)

func _restore_view_covers() -> void:
	for cover: ViewCover in _view_covers:
		cover.restore()

func _cover_for(rid: RID) -> ViewCover:
	for cover: ViewCover in _view_covers:
		if cover.valid() and cover.body.get_rid() == rid: return cover
	return null

func _update_view_covers(space: PhysicsDirectSpaceState3D, direction: Vector3, obstruction: Array[ViewCover], delta: float) -> void:
	if _view_covers.is_empty(): return
	if not follow_terrain:
		_restore_view_covers()
		return
	# The focus is not necessarily the actual hero or locked enemy (lerp).
	# Check two parallel orthographic rays at each real silhouette as well.
	var protected: Array[Vector3] = [_player_anchor.global_position - Vector3.UP * 0.35,
		_player_anchor.global_position + Vector3.UP * 0.60]
	if is_instance_valid(_subject_anchor) and _subject_anchor.is_inside_tree() and _subject_anchor.global_position.is_finite():
		protected.append(_subject_anchor.global_position + Vector3.UP * 0.35)
		protected.append(_subject_anchor.global_position + Vector3.UP * 1.05)
	for point: Vector3 in protected:
		var nearby := false
		for cover: ViewCover in _view_covers:
			if cover.valid() and point.distance_to(cover.body.global_position) < VIEW_COVER_REACH:
				nearby = true
				break
		if not nearby: continue
		# End on the actual lens plane, rather than searching behind the camera.
		var length := (_camera_position - point).dot(direction)
		if length <= 0.0: continue
		var ray := PhysicsRayQueryParameters3D.create(point, point + direction * length, WORLD_MASK, occlusion_excludes)
		var hit := space.intersect_ray(ray)
		if not hit.is_empty():
			var cover := _cover_for(hit.rid)
			if cover != null and not obstruction.has(cover): obstruction.append(cover)
	for cover: ViewCover in _view_covers:
		cover.update(obstruction.has(cover), delta)

func get_camera_snapshot() -> Dictionary:
	return {"position": _camera_position, "focus": _focus_current, "requested_focus": _requested_focus, "requested_boom": NOMINAL_BOOM, "actual_boom": _boom_distance, "first_hit_distance": _last_hit_distance, "clearance": _focus_current.distance_to(_camera_position) if not _last_occlusion_hit else _last_hit_distance - _boom_distance, "occlusion_hit": _last_occlusion_hit, "unsupported_reason": _unsupported_reason, "pose_valid": _verified_pose and _unsupported_reason.is_empty(), "display_verified_ever": _has_verified_display_ever, "yaw_deg": BASE_YAW_DEG, "pitch_deg": PITCH_DEG, "ortho_size": camera.size, "last_delta": _last_delta}

func get_diagnostics() -> Dictionary:
	return get_camera_snapshot()

func is_layout_supported() -> bool:
	return _unsupported_reason.is_empty()

func get_viewport_observation(world_position: Vector3) -> Dictionary:
	var viewport_size := get_viewport().get_visible_rect().size
	var behind := camera.is_position_behind(world_position)
	var pixel := camera.unproject_position(world_position) if not behind else Vector2(-1.0, -1.0)
	var normalized := Vector2(pixel.x / viewport_size.x if viewport_size.x > 0.0 else -1.0, pixel.y / viewport_size.y if viewport_size.y > 0.0 else -1.0)
	var on_screen := not behind and normalized.x >= 0.0 and normalized.x <= 1.0 and normalized.y >= 0.0 and normalized.y <= 1.0
	return {"pixel": pixel, "normalized": normalized, "behind": behind, "on_screen": on_screen, "safe": on_screen and normalized.x >= 0.08 and normalized.x <= 0.92 and normalized.y >= 0.08 and normalized.y <= 0.92}

## Combat visibility for follow-ups: use the same lens and viewport as the display, but the
## underlying node transform instead of Camera3D's offset (shake) transform.
func is_in_logical_viewport(world_position: Vector3) -> bool:
	var size := get_viewport().get_visible_rect().size
	if not world_position.is_finite() or size.x <= 0.0 or size.y <= 0.0:
		return false
	var local := camera.global_transform.orthonormalized().affine_inverse() * world_position
	if -local.z < camera.near:
		return false
	var clip := camera.get_camera_projection() * Vector4(local.x, local.y, local.z, 1.0)
	return clip.w > 0.0 and absf(clip.x) <= clip.w and absf(clip.y) <= clip.w

func _has_valid_player() -> bool:
	return is_instance_valid(_player_anchor) and _player_anchor.is_inside_tree() and _player_anchor.global_position.is_finite()

func _desired_focus() -> Vector3:
	if not _has_valid_player():
		return _focus_current
	var player := _player_anchor.global_position
	var focus := player
	var subject_height := 0.0
	if is_instance_valid(_subject_anchor) and _subject_anchor.is_inside_tree() and _subject_anchor.global_position.is_finite():
		var subject := _subject_anchor.global_position
		focus = player.lerp(subject, 0.4)
		subject_height = maxf(0.0, subject.y - _arena_floor_y)
	focus.y = _arena_floor_y + clampf(1.2 + 0.35 * subject_height, 1.2, 2.6)
	return focus

func _nominal_position(focus: Vector3) -> Vector3:
	return focus + _boom_direction() * NOMINAL_BOOM

func _boom_direction() -> Vector3:
	var yaw := deg_to_rad(BASE_YAW_DEG)
	var pitch := deg_to_rad(PITCH_DEG)
	return Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)).normalized()

func _set_fixed_basis() -> void:
	camera.global_rotation = Vector3(-deg_to_rad(PITCH_DEG), deg_to_rad(BASE_YAW_DEG), 0.0)

func _bounded_focus(current: Vector3, target: Vector3, delta: float) -> Vector3:
	var response := 1.0 - exp(-FOCUS_RESPONSE * delta)
	return _bounded_point(current, current.lerp(target, response))

func _bounded_point(current: Vector3, target: Vector3) -> Vector3:
	var difference := target - current
	if difference.length() <= MAX_ORDINARY_STEP:
		return target
	return current + difference.normalized() * MAX_ORDINARY_STEP
