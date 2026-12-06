extends Node3D

const LAYOUTS := ["Center", "Spread", "Edge", "Air", "Occlusion", "Motion"]
const PLAYER_POSITIONS := [Vector3(-2, 0.9, 2), Vector3(-6, 0.9, 3), Vector3(7, 0.9, 5), Vector3(0, 0.9, 2), Vector3(-2, 0.9, 2), Vector3(-5, 0.9, 4)]
const SUBJECT_POSITIONS := [Vector3(2, 0.9, -2), Vector3(5, 0.9, -3), Vector3(3, 0.9, 1), Vector3(0, 4.4, -1), Vector3(2, 0.9, -2), Vector3(4, 0.9, -3)]
const MAX_LOG_LINES := 12000

@onready var player: Node3D = $Player
@onready var motor: CharacterBody3D = $Player/Motor
@onready var subject: Node3D = $Subject
@onready var blocker: StaticBody3D = $OcclusionBlocker
@onready var rig: AshCombatCamera = $CombatCamera
@onready var status: Label = $CanvasLayer/Panel/Status
var layout := 0
var player_only := false
var bound_player_only := false
var diagnostics := false
var held_keys: Dictionary = {}
var replay := false
var replay_tick := 0
var render_frame := 0
var log_lines := 0
var log_file: FileAccess
var log_path := ""
var requested_log_name := "manual"
var last_camera_position := Vector3.ZERO

func _ready() -> void:
	process_physics_priority = 100
	trig_disable_camera_process()
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): args = OS.get_cmdline_args()
	replay = "--p2-f03-replay" in args
	diagnostics = "--p2-f03-diagnostics" in args
	requested_log_name = "replay" if replay else "manual"
	for arg in args:
		var text := String(arg)
		if text.begins_with("--p2-f03-log-name="): requested_log_name = text.trim_prefix("--p2-f03-log-name=")
	requested_log_name = _safe_name(requested_log_name)
	if replay or diagnostics: _open_log(requested_log_name)
	if replay: player.set_physics_process(false)
	_emit({"event":"begin", "seed":20261206, "physics_hz":Engine.physics_ticks_per_second, "viewport":_viewport_size(), "renderer":ProjectSettings.get_setting("rendering/renderer/rendering_method", "unknown"), "layouts":LAYOUTS, "log_path":log_path})
	_apply_layout(true)
	last_camera_position = rig.global_position

func trig_disable_camera_process() -> void:
	rig.set_physics_process(false)

func _physics_process(delta: float) -> void:
	replay_tick += 1
	if replay:
		_apply_replay_route()
	_bind_camera()
	var snapshot := rig.step_camera(delta)
	var step := rig.global_position.distance_to(last_camera_position)
	last_camera_position = rig.global_position
	if replay or diagnostics:
		_emit_physics(snapshot, step, delta)
	if replay and replay_tick >= 1800:
		_emit({"event":"done", "physics_ticks":replay_tick, "render_frames":render_frame})
		_close_log()
		get_tree().quit()

func _process(delta: float) -> void:
	render_frame += 1
	if not replay: _handle_keys()
	var d := rig.get_diagnostics()
	status.text = "ASH REQUIEM — P2-F03 CAMERA LAB\n1-6 layouts | P player-only | R reset | F2 diagnostics\nLayout: %s   Subject: %s" % [LAYOUTS[layout], "OFF" if player_only else "ON"]
	if diagnostics:
		status.text += "\nBoom: %.2f m   Hit: %.2f m   Supported: %s\nFocus: %s" % [d.actual_boom, d.first_hit_distance, d.pose_valid, _vec(d.focus)]
	if replay or diagnostics: _emit_render(d, delta)

func _apply_layout(force_bind := false) -> void:
	motor.reset_motion()
	motor.position = PLAYER_POSITIONS[layout]
	subject.position = SUBJECT_POSITIONS[layout]
	subject.visible = not player_only
	blocker.visible = layout == 4
	blocker.collision_layer = 1 if layout == 4 else 0
	_bind_camera(force_bind)
	_emit({"event":"marker", "marker":"layout_reset", "layout":LAYOUTS[layout], "tick":replay_tick})

func _apply_replay_route() -> void:
	if replay_tick <= 1200:
		if (replay_tick - 1) % 240 == 0:
			layout = (replay_tick - 1) / 240
			player_only = false
			_apply_layout(true)
		return
	if replay_tick == 1201 or replay_tick == 1501:
		layout = 5
		player_only = replay_tick >= 1501
		_apply_layout(true)
	var cycle_tick := (replay_tick - 1201) if replay_tick < 1501 else (replay_tick - 1501)
	var cycle_t := fmod(float(cycle_tick), 240.0) / 240.0
	var ease_t := 0.5 - 0.5 * cos(TAU * cycle_t)
	motor.position = PLAYER_POSITIONS[5].lerp(Vector3(5, 0.9, -4), ease_t)
	subject.position = SUBJECT_POSITIONS[5].lerp(Vector3(-4, 0.9, 3), ease_t)
func _bind_camera(force := false) -> void:
	if force or player_only != bound_player_only:
		if player_only: rig.clear_subject()
		else: rig.bind_anchors(motor, subject, 0.0)
		bound_player_only = player_only

func _handle_keys() -> void:
	for key in range(KEY_1, KEY_6 + 1):
		if Input.is_key_pressed(key) and not held_keys.get(key, false):
			layout = key - KEY_1
			_apply_layout(true)
		held_keys[key] = Input.is_key_pressed(key)
	if Input.is_key_pressed(KEY_P) and not held_keys.get(KEY_P, false):
		player_only = not player_only
		_apply_layout(true)
	held_keys[KEY_P] = Input.is_key_pressed(KEY_P)
	if Input.is_key_pressed(KEY_F2) and not held_keys.get(KEY_F2, false):
		diagnostics = not diagnostics
		if diagnostics and log_file == null: _open_log(requested_log_name)
	held_keys[KEY_F2] = Input.is_key_pressed(KEY_F2)
	if Input.is_key_pressed(KEY_R) and not held_keys.get(KEY_R, false):
		player.reset_player()
		_apply_layout(true)
	held_keys[KEY_R] = Input.is_key_pressed(KEY_R)
	if Input.is_key_pressed(KEY_ESCAPE):
		_close_log()
		get_tree().quit()

func _emit_physics(snapshot: Dictionary, step: float, delta: float) -> void:
	var camera := rig.camera
	_emit({"event":"physics", "marker":"obstruction" if layout == 4 else "ordinary", "tick":replay_tick, "timestamp_usec":Time.get_ticks_usec(), "layout":LAYOUTS[layout], "player_only":player_only, "player":_vec(motor.global_position), "subject":_vec(subject.global_position), "camera":_vec(snapshot.position), "focus":_vec(snapshot.focus), "boom":snapshot.actual_boom, "hit":snapshot.first_hit_distance, "clearance":snapshot.clearance, "valid":snapshot.pose_valid, "unsupported":snapshot.unsupported_reason, "step":step, "delta":delta, "yaw_deg":camera.global_rotation_degrees.y, "pitch_deg":camera.global_rotation_degrees.x, "player_anchor":_projected(camera, motor.global_position), "subject_anchor":_projected(camera, subject.global_position), "player_visible":camera.is_position_in_frustum(motor.global_position), "subject_visible":camera.is_position_in_frustum(subject.global_position)})

func _emit_render(snapshot: Dictionary, delta: float) -> void:
	var camera := rig.camera
	_emit({"event":"render", "frame":render_frame, "timestamp_usec":Time.get_ticks_usec(), "frame_delta":delta, "fps":Engine.get_frames_per_second(), "physics_tick":replay_tick, "layout":LAYOUTS[layout], "camera":_vec(snapshot.position), "focus":_vec(snapshot.focus), "boom":snapshot.actual_boom, "hit":snapshot.first_hit_distance, "clearance":snapshot.clearance, "valid":snapshot.pose_valid, "yaw_deg":camera.global_rotation_degrees.y, "pitch_deg":camera.global_rotation_degrees.x, "player_anchor":_projected(camera, motor.global_position), "subject_anchor":_projected(camera, subject.global_position)})

func _viewport_size() -> String:
	var size := get_viewport().get_visible_rect().size
	return "%dx%d" % [int(size.x), int(size.y)]

func _projected(camera: Camera3D, world_position: Vector3) -> String:
	var viewport_size := get_viewport().get_visible_rect().size
	var point := camera.unproject_position(world_position)
	return "(%.5f, %.5f)" % [point.x / maxf(1.0, viewport_size.x), point.y / maxf(1.0, viewport_size.y)]

func _open_log(name: String) -> void:
	log_path = "user://p2_f03_camera_lab_%s.jsonl" % _safe_name(name)
	log_file = FileAccess.open(log_path, FileAccess.WRITE)
	log_lines = 0
	print("P2F03_CAMERA_LOG path=%s" % ProjectSettings.globalize_path(log_path))

func _close_log() -> void:
	if log_file != null:
		log_file.close()
		log_file = null

func _emit(value: Dictionary) -> void:
	if log_file == null or log_lines >= MAX_LOG_LINES: return
	log_file.store_line(JSON.stringify(value))
	log_lines += 1

func _safe_name(value: String) -> String:
	var cleaned := value.strip_edges().to_lower()
	cleaned = cleaned.replace("/", "_").replace("\\", "_").replace(" ", "_")
	return cleaned if not cleaned.is_empty() else "run"

func _vec(value: Vector3) -> String:
	return "(%.4f, %.4f, %.4f)" % [value.x, value.y, value.z]
