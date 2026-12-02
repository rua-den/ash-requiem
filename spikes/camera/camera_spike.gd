extends Node3D

const PROJECTION_ORTHO := "ORTHO"
const PROJECTION_PERSPECTIVE := "PERSPECTIVE"
const YAW_FIXED := "FIXED"
const YAW_LIMITED := "LIMITED"
const FRAME_STATIC := "STATIC"
const FRAME_DYNAMIC := "DYNAMIC"
const OCCLUSION_OFF := "OFF"
const OCCLUSION_BOOM := "BOOM_SHORTEN"

const BASE_YAW_DEG := 45.0
const PITCH_DEG := 52.0
const ORTHO_SIZE := 14.0
const PERSPECTIVE_FOV := 30.0
const CAMERA_DISTANCE := 26.1
const LIMITED_YAW_DEG := 12.0
const YAW_SPEED_DEG := 30.0
const STATIC_FOCUS := Vector3(0.0, 1.2, 0.0)
const DYNAMIC_RESPONSE := 12.0
const MAX_CAMERA_STEP := 0.25
const MIN_BOOM_DISTANCE := 5.0
const BOOM_HIT_BUFFER := 0.35
const OCCLUDER_SIZE := Vector3(4.0, 8.0, 4.0)
const OCCLUDER_RAY_FRACTION := 0.45
const MOTION_SECONDS := 4.0

const SCENARIO_IDS := [
	"CAM-S01-CENTER",
	"CAM-S02-SPREAD",
	"CAM-S03-EDGE",
	"CAM-S04-AIR",
	"CAM-S05-OCCLUSION",
	"CAM-S06-MOTION",
]

const SCENARIO_EXPLANATIONS := {
	"CAM-S01-CENTER": "CENTER — baseline composition with both actors near center",
	"CAM-S02-SPREAD": "SPREAD — actors far apart; watch edge pressure and framing",
	"CAM-S03-EDGE": "EDGE — player/subject near arena edge; watch camera stability",
	"CAM-S04-AIR": "AIR — subject elevated; watch vertical framing",
	"CAM-S05-OCCLUSION": "OCCLUSION — blocker between camera and focus; compare boom shortening",
	"CAM-S06-MOTION": "MOTION — player and subject cross for 4 s; watch framing/yaw jerk",
}

const SCENARIO_WATCH := {
	"CAM-S01-CENTER": "Both actors readable and comfortably inside the safe frame.",
	"CAM-S02-SPREAD": "Both stay visible without excessive empty space or edge clipping.",
	"CAM-S03-EDGE": "Camera should not snap or over-correct near arena boundaries.",
	"CAM-S04-AIR": "Airborne subject remains readable without losing the player.",
	"CAM-S05-OCCLUSION": "With BOOM_SHORTEN, camera moves inward instead of staying blocked.",
	"CAM-S06-MOTION": "During crossing, both stay readable and camera motion stays smooth.",
}

var _projection := PROJECTION_ORTHO
var _yaw_mode := YAW_FIXED
var _framing_mode := FRAME_STATIC
var _occlusion_mode := OCCLUSION_OFF
var _scenario_index := 0
var _scenario_time := 0.0
var _motion_paused := false
var _probe_mode := false
var _yaw_request_override = null
var _current_yaw_offset_deg := 0.0
var _focus_current := STATIC_FOCUS
var _last_occlusion_hit := false
var _last_camera_distance := CAMERA_DISTANCE
var _last_occlusion_hit_distance := CAMERA_DISTANCE
var _hud_visible := true

var _player_marker: Node3D
var _subject_marker: Node3D
var _occluder_body: StaticBody3D
var _occluder_shape: CollisionShape3D
var _occluder_mesh: MeshInstance3D
var _camera: Camera3D
var _hud: Label
var _player_label: Label
var _subject_label: Label


func _ready() -> void:
	_build_scene()
	_set_scenario_internal(SCENARIO_IDS[0])
	_apply_camera(1.0 / 60.0, true)
	_update_hud()


func _physics_process(delta: float) -> void:
	if _probe_mode:
		return
	if not _motion_paused:
		step_simulation(delta)
	else:
		_apply_camera(delta, false)
	_update_hud()


func _unhandled_key_input(event: InputEvent) -> void:
	if _probe_mode or not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	match key_event.physical_keycode:
		KEY_1:
			_projection = PROJECTION_ORTHO
		KEY_2:
			_projection = PROJECTION_PERSPECTIVE
		KEY_3:
			_yaw_mode = YAW_FIXED
		KEY_4:
			_yaw_mode = YAW_LIMITED
		KEY_5:
			_framing_mode = FRAME_STATIC
		KEY_6:
			_framing_mode = FRAME_DYNAMIC
		KEY_7:
			_occlusion_mode = OCCLUSION_OFF
		KEY_8:
			_occlusion_mode = OCCLUSION_BOOM
		KEY_BRACKETLEFT:
			set_scenario(SCENARIO_IDS[posmod(_scenario_index - 1, SCENARIO_IDS.size())])
		KEY_BRACKETRIGHT:
			set_scenario(SCENARIO_IDS[(_scenario_index + 1) % SCENARIO_IDS.size()])
		KEY_R:
			set_scenario(SCENARIO_IDS[_scenario_index])
		KEY_SPACE:
			_motion_paused = not _motion_paused
		KEY_F1:
			_hud_visible = not _hud_visible
			_hud.visible = _hud_visible
		_:
			return
	_apply_camera(1.0 / 60.0, true)
	_update_hud()


func set_probe_mode(enabled: bool) -> void:
	_probe_mode = enabled
	set_physics_process(not enabled)
	if _hud != null:
		_hud.visible = not enabled and _hud_visible


func set_motion_paused(paused: bool) -> void:
	_motion_paused = paused


func set_probe_yaw_request_deg(value) -> void:
	_yaw_request_override = value


func clear_probe_yaw_request() -> void:
	_yaw_request_override = null


func get_scenario_ids() -> Array:
	return SCENARIO_IDS.duplicate()


func get_base_variants() -> Array:
	var variants: Array = []
	for projection in [PROJECTION_ORTHO, PROJECTION_PERSPECTIVE]:
		for yaw_mode in [YAW_FIXED, YAW_LIMITED]:
			for framing_mode in [FRAME_STATIC, FRAME_DYNAMIC]:
				variants.append({
					"projection": projection,
					"yaw_mode": yaw_mode,
					"framing_mode": framing_mode,
					"occlusion_mode": OCCLUSION_OFF,
				})
	return variants


func set_variant(projection: String, yaw_mode: String, framing_mode: String, occlusion_mode: String = OCCLUSION_OFF) -> void:
	if projection not in [PROJECTION_ORTHO, PROJECTION_PERSPECTIVE]:
		push_error("P1-F01 unknown projection: %s" % projection)
		return
	if yaw_mode not in [YAW_FIXED, YAW_LIMITED]:
		push_error("P1-F01 unknown yaw mode: %s" % yaw_mode)
		return
	if framing_mode not in [FRAME_STATIC, FRAME_DYNAMIC]:
		push_error("P1-F01 unknown framing mode: %s" % framing_mode)
		return
	if occlusion_mode not in [OCCLUSION_OFF, OCCLUSION_BOOM]:
		push_error("P1-F01 unknown occlusion mode: %s" % occlusion_mode)
		return
	_projection = projection
	_yaw_mode = yaw_mode
	_framing_mode = framing_mode
	_occlusion_mode = occlusion_mode
	_reset_camera_state()
	_apply_camera(1.0 / 60.0, true)


func set_scenario(scenario_id: String) -> void:
	if scenario_id not in SCENARIO_IDS:
		push_error("P1-F01 unknown scenario: %s" % scenario_id)
		return
	_set_scenario_internal(scenario_id)
	_apply_camera(1.0 / 60.0, true)


func get_scenario_id() -> String:
	return SCENARIO_IDS[_scenario_index]


func get_variant_id() -> String:
	return "%s/%s/%s/%s" % [_projection, _yaw_mode, _framing_mode, _occlusion_mode]


func step_simulation(delta: float) -> void:
	if not _motion_paused and get_scenario_id() == "CAM-S06-MOTION":
		_scenario_time = fmod(_scenario_time + delta, MOTION_SECONDS)
		var phase := _scenario_time / MOTION_SECONDS
		var blend := 0.5 - 0.5 * cos(TAU * phase)
		_player_marker.position = Vector3(-5.0, 0.0, 4.0).lerp(Vector3(5.0, 0.0, -4.0), blend)
		_subject_marker.position = Vector3(4.0, 0.0, -3.0).lerp(Vector3(-4.0, 0.0, 3.0), blend)
	_apply_camera(delta, false)


func get_world_state_key() -> String:
	return "%s|P:%s|S:%s|O:%s" % [
		get_scenario_id(),
		_vec3_key(_player_marker.position),
		_vec3_key(_subject_marker.position),
		_vec3_key(_occluder_body.position if _occluder_body.visible else Vector3.ZERO),
	]


func get_camera_snapshot() -> Dictionary:
	return {
		"position": _vec3_array(_camera.global_position),
		"rotation_deg": _vec3_array(_camera.rotation_degrees),
		"yaw_offset_deg": snappedf(_current_yaw_offset_deg, 0.000001),
		"focus": _vec3_array(_focus_current),
		"camera_distance": snappedf(_last_camera_distance, 0.000001),
		"occlusion_hit": _last_occlusion_hit,
		"occlusion_hit_distance": snappedf(_last_occlusion_hit_distance, 0.000001),
	}


func get_metric_sample() -> Dictionary:
	var player_screen := _screen_sample(_player_marker.global_position)
	var subject_screen := _screen_sample(_subject_marker.global_position)
	return {
		"player": player_screen,
		"subject": subject_screen,
		"camera": get_camera_snapshot(),
	}


func get_camera_parameters() -> Dictionary:
	return {
		"projection": _projection,
		"ortho_size": ORTHO_SIZE if _projection == PROJECTION_ORTHO else 0.0,
		"perspective_fov_deg": PERSPECTIVE_FOV if _projection == PROJECTION_PERSPECTIVE else 0.0,
		"intended_distance": CAMERA_DISTANCE,
		"pitch_deg": PITCH_DEG,
		"base_yaw_deg": BASE_YAW_DEG,
		"yaw_mode": _yaw_mode,
		"framing_mode": _framing_mode,
		"occlusion_mode": _occlusion_mode,
	}


func _build_scene() -> void:
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "ArenaFloor"
	var floor_box := BoxMesh.new()
	floor_box.size = Vector3(18.0, 0.2, 14.0)
	floor_mesh.mesh = floor_box
	floor_mesh.position = Vector3(0.0, -0.1, 0.0)
	floor_mesh.material_override = _material(Color(0.14, 0.16, 0.20))
	add_child(floor_mesh)

	_player_marker = Node3D.new()
	_player_marker.name = "PlayerAnchor"
	_player_marker.add_child(_capsule_mesh(Color(0.2, 0.75, 1.0)))
	add_child(_player_marker)

	_subject_marker = Node3D.new()
	_subject_marker.name = "RelevantSubject"
	_subject_marker.add_child(_capsule_mesh(Color(1.0, 0.45, 0.25)))
	add_child(_subject_marker)

	_occluder_body = StaticBody3D.new()
	_occluder_body.name = "Occluder"
	_occluder_body.collision_layer = 1
	_occluder_body.collision_mask = 0
	_occluder_shape = CollisionShape3D.new()
	var wall_shape := BoxShape3D.new()
	wall_shape.size = OCCLUDER_SIZE
	_occluder_shape.shape = wall_shape
	_occluder_body.add_child(_occluder_shape)
	_occluder_mesh = MeshInstance3D.new()
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = OCCLUDER_SIZE
	_occluder_mesh.mesh = wall_mesh
	_occluder_mesh.material_override = _material(Color(0.38, 0.34, 0.30))
	_occluder_body.add_child(_occluder_mesh)
	add_child(_occluder_body)

	_camera = Camera3D.new()
	_camera.name = "SpikeCamera"
	_camera.near = 0.05
	_camera.far = 200.0
	_camera.current = true
	add_child(_camera)

	var canvas := CanvasLayer.new()
	canvas.name = "DebugHUD"
	_hud = Label.new()
	_hud.position = Vector2(16.0, 16.0)
	_hud.add_theme_font_size_override("font_size", 16)
	canvas.add_child(_hud)

	_player_label = Label.new()
	_player_label.text = "PLAYER (BLUE)"
	_player_label.add_theme_font_size_override("font_size", 14)
	canvas.add_child(_player_label)

	_subject_label = Label.new()
	_subject_label.text = "SUBJECT (ORANGE)"
	_subject_label.add_theme_font_size_override("font_size", 14)
	canvas.add_child(_subject_label)

	add_child(canvas)


func _capsule_mesh(color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.45
	mesh.height = 1.8
	node.mesh = mesh
	node.position = Vector3(0.0, 0.9, 0.0)
	node.material_override = _material(color)
	return node


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _set_scenario_internal(scenario_id: String) -> void:
	_scenario_index = SCENARIO_IDS.find(scenario_id)
	_scenario_time = 0.0
	_yaw_request_override = null
	match scenario_id:
		"CAM-S01-CENTER":
			_player_marker.position = Vector3(-2.0, 0.0, 2.0)
			_subject_marker.position = Vector3(2.0, 0.0, -2.0)
		"CAM-S02-SPREAD":
			_player_marker.position = Vector3(-6.0, 0.0, 3.0)
			_subject_marker.position = Vector3(5.0, 0.0, -3.0)
		"CAM-S03-EDGE":
			_player_marker.position = Vector3(7.0, 0.0, 5.0)
			_subject_marker.position = Vector3(3.0, 0.0, 1.0)
		"CAM-S04-AIR":
			_player_marker.position = Vector3(0.0, 0.0, 2.0)
			_subject_marker.position = Vector3(0.0, 3.5, -1.0)
		"CAM-S05-OCCLUSION":
			_player_marker.position = Vector3(-2.0, 0.0, 2.0)
			_subject_marker.position = Vector3(2.0, 0.0, -2.0)
		"CAM-S06-MOTION":
			_player_marker.position = Vector3(-5.0, 0.0, 4.0)
			_subject_marker.position = Vector3(4.0, 0.0, -3.0)
	_reset_camera_state()
	_update_occluder()


func _reset_camera_state() -> void:
	_current_yaw_offset_deg = 0.0
	_focus_current = _desired_focus()
	_last_occlusion_hit = false
	_last_camera_distance = CAMERA_DISTANCE
	_last_occlusion_hit_distance = CAMERA_DISTANCE


func _desired_focus() -> Vector3:
	if _framing_mode == FRAME_STATIC:
		return STATIC_FOCUS
	var player := _player_marker.position
	var subject := _subject_marker.position
	var mixed := player * 0.6 + subject * 0.4
	mixed.y = clamp(1.2 + 0.35 * subject.y, 1.2, 2.6)
	return mixed


func _desired_yaw_offset_deg() -> float:
	if _yaw_mode == YAW_FIXED:
		return 0.0
	if _yaw_request_override != null:
		return clamp(float(_yaw_request_override), -LIMITED_YAW_DEG, LIMITED_YAW_DEG)
	var delta := _subject_marker.position - _player_marker.position
	var subject_yaw := rad_to_deg(atan2(delta.x, delta.z))
	var relative := wrapf(subject_yaw - BASE_YAW_DEG + 180.0, 0.0, 360.0) - 180.0
	return clamp(relative, -LIMITED_YAW_DEG, LIMITED_YAW_DEG)


func _apply_camera(delta: float, snap: bool) -> void:
	var focus_target := _desired_focus()
	var yaw_target := _desired_yaw_offset_deg()
	if snap:
		_focus_current = focus_target
		_current_yaw_offset_deg = yaw_target
	else:
		var weight := 1.0 - exp(-DYNAMIC_RESPONSE * delta) if _framing_mode == FRAME_DYNAMIC else 1.0
		_focus_current = _focus_current.lerp(focus_target, weight)
		_current_yaw_offset_deg = move_toward(_current_yaw_offset_deg, yaw_target, YAW_SPEED_DEG * delta)

	if _projection == PROJECTION_ORTHO:
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.size = ORTHO_SIZE
	else:
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = PERSPECTIVE_FOV

	var yaw_rad := deg_to_rad(BASE_YAW_DEG + _current_yaw_offset_deg)
	var pitch_rad := deg_to_rad(PITCH_DEG)
	var horizontal := CAMERA_DISTANCE * cos(pitch_rad)
	var intended := _focus_current + Vector3(sin(yaw_rad) * horizontal, CAMERA_DISTANCE * sin(pitch_rad), cos(yaw_rad) * horizontal)
	var final_position := intended
	_last_occlusion_hit = false
	_last_camera_distance = CAMERA_DISTANCE
	_last_occlusion_hit_distance = CAMERA_DISTANCE
	if _occlusion_mode == OCCLUSION_BOOM and get_scenario_id() == "CAM-S05-OCCLUSION":
		var query := PhysicsRayQueryParameters3D.create(_focus_current, intended)
		query.collision_mask = 1
		query.collide_with_areas = false
		query.collide_with_bodies = true
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var direction := (intended - _focus_current).normalized()
			var hit_distance := _focus_current.distance_to(hit.position)
			var boom_distance: float = clampf(hit_distance - BOOM_HIT_BUFFER, MIN_BOOM_DISTANCE, CAMERA_DISTANCE)
			final_position = _focus_current + direction * boom_distance
			_last_occlusion_hit = true
			_last_occlusion_hit_distance = hit_distance
	if not snap:
		var camera_delta := final_position - _camera.global_position
		if camera_delta.length() > MAX_CAMERA_STEP:
			final_position = _camera.global_position + camera_delta.normalized() * MAX_CAMERA_STEP
	_camera.global_position = final_position
	_last_camera_distance = _focus_current.distance_to(final_position)
	_camera.look_at(_focus_current, Vector3.UP)


func _update_occluder() -> void:
	var enabled := get_scenario_id() == "CAM-S05-OCCLUSION"
	_occluder_mesh.visible = enabled
	_occluder_shape.disabled = not enabled
	_occluder_body.visible = enabled
	if not enabled:
		_occluder_body.position = Vector3.ZERO
		return
	var yaw_rad := deg_to_rad(BASE_YAW_DEG)
	var pitch_rad := deg_to_rad(PITCH_DEG)
	var horizontal := CAMERA_DISTANCE * cos(pitch_rad)
	var intended := STATIC_FOCUS + Vector3(sin(yaw_rad) * horizontal, CAMERA_DISTANCE * sin(pitch_rad), cos(yaw_rad) * horizontal)
	_occluder_body.position = STATIC_FOCUS.lerp(intended, OCCLUDER_RAY_FRACTION)


func _screen_sample(world_position: Vector3) -> Dictionary:
	var viewport_size := get_viewport().get_visible_rect().size
	var behind := _camera.is_position_behind(world_position)
	var pixel := _camera.unproject_position(world_position) if not behind else Vector2(-1.0, -1.0)
	var normalized := Vector2(
		pixel.x / viewport_size.x if viewport_size.x > 0.0 else -1.0,
		pixel.y / viewport_size.y if viewport_size.y > 0.0 else -1.0
	)
	var on_screen := not behind and normalized.x >= 0.0 and normalized.x <= 1.0 and normalized.y >= 0.0 and normalized.y <= 1.0
	var safe := not behind and normalized.x >= 0.08 and normalized.x <= 0.92 and normalized.y >= 0.08 and normalized.y <= 0.92
	return {
		"x": snappedf(normalized.x, 0.000001),
		"y": snappedf(normalized.y, 0.000001),
		"behind": behind,
		"on_screen": on_screen,
		"safe": safe,
	}


func _update_hud() -> void:
	if _hud == null:
		return
	var metric := get_metric_sample()
	var camera: Dictionary = metric["camera"]
	var player: Dictionary = metric["player"]
	var subject: Dictionary = metric["subject"]
	var parameters := get_camera_parameters()
	var scenario_id := get_scenario_id()
	var projection_detail := "Ortho size %0.1f" % parameters["ortho_size"] if _projection == PROJECTION_ORTHO else "Perspective FOV %0.1f deg" % parameters["perspective_fov_deg"]
	var focus: Array = camera["focus"]
	_hud.text = "P1-F01 CAMERA SPIKE\nScenario: %s\nVariant: %s\nBLUE = PLAYER   ORANGE = SUBJECT\nWHAT TO WATCH: %s\n\n%s   Pitch %0.1f deg   Base yaw %0.1f deg\nFocus %0.2f,%0.2f,%0.2f   Yaw offset %+0.2f deg\nPlayer %0.3f,%0.3f  on:%s safe:%s   Subject %0.3f,%0.3f  on:%s safe:%s\nBoom %0.2f   Occlusion hit:%s   hit distance:%0.2f\n\nKeys: 1/2 projection  3/4 yaw  5/6 framing  7/8 occlusion  [/] scenario  Space pause  R reset" % [
		SCENARIO_EXPLANATIONS[scenario_id],
		get_variant_id(),
		SCENARIO_WATCH[scenario_id],
		projection_detail,
		parameters["pitch_deg"],
		parameters["base_yaw_deg"],
		focus[0], focus[1], focus[2],
		camera["yaw_offset_deg"],
		player["x"], player["y"], str(player["on_screen"]), str(player["safe"]),
		subject["x"], subject["y"], str(subject["on_screen"]), str(subject["safe"]),
		camera["camera_distance"],
		str(camera["occlusion_hit"]),
		camera["occlusion_hit_distance"],
	]
	_update_actor_labels()


func _update_actor_labels() -> void:
	if _camera == null or _player_label == null or _subject_label == null:
		return
	var player_behind := _camera.is_position_behind(_player_marker.global_position)
	var subject_behind := _camera.is_position_behind(_subject_marker.global_position)
	_player_label.visible = _hud_visible and not player_behind
	_subject_label.visible = _hud_visible and not subject_behind
	if not player_behind:
		_player_label.position = _camera.unproject_position(_player_marker.global_position) + Vector2(16.0, -28.0)
	if not subject_behind:
		_subject_label.position = _camera.unproject_position(_subject_marker.global_position) + Vector2(16.0, -28.0)


func _vec3_key(value: Vector3) -> String:
	return "%0.4f,%0.4f,%0.4f" % [value.x, value.y, value.z]


func _vec3_array(value: Vector3) -> Array:
	return [snappedf(value.x, 0.000001), snappedf(value.y, 0.000001), snappedf(value.z, 0.000001)]
