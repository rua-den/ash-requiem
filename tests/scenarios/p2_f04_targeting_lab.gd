extends Node3D

const DT := 1.0 / 60.0
const REPLAY_TICKS := 480
const MAX_LOG_LINES := 12000
const IDS := [101, 202, 303]
const CAMERA_RIGHT := Vector3(0.7071068, 0.0, -0.7071068)
const CAMERA_BACK := Vector3(0.7071068, 0.0, 0.7071068)

@onready var player: Node3D = $Player
@onready var collector: Node = $Player/PlayerInput
@onready var motor: AshPlayerMotor = $Player/Motor
@onready var rig: AshCombatCamera = $CombatCamera
@onready var selector: AshTargetSelector = $TargetSelector
@onready var candidates: Array[Node] = [$TargetA, $TargetB, $TargetC]
@onready var blocker: StaticBody3D = $OcclusionBlocker
@onready var status: Label = $CanvasLayer/Panel/Status

var replay := false
var diagnostics := false
var tick := 0
var frame := 0
var held: Dictionary = {}
var last_selection: Dictionary = {}
var log_file: FileAccess
var log_lines := 0
var log_path := ""
var log_name := "manual"

func _ready() -> void:
	process_physics_priority = 100
	trig_disable_rig_process()
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): args = OS.get_cmdline_args()
	replay = "--p2-f04-replay" in args
	diagnostics = "--p2-f04-diagnostics" in args
	for arg in args:
		var value := String(arg)
		if value.begins_with("--p2-f04-log-name="): log_name = value.trim_prefix("--p2-f04-log-name=")
	log_name = _safe_name(log_name)
	if replay or diagnostics: _open_log(log_name)
	collector.auto_advance = false
	player.set_physics_process(false)
	for candidate in candidates:
		candidate.set("alive", true)
		candidate.set("enabled", true)
	trig_disable_rig_process()
	trig_clear_subject()
	trig_bind_player_anchor()
	selector.configure(motor, rig, candidates)
	_emit({"event":"begin", "marker":"P2F04_TARGETING_LOG", "seed":20261206, "physics_hz":Engine.physics_ticks_per_second, "route":"collector->motor->camera->selector", "candidate_ids":IDS, "log_path":log_path})

func trig_disable_rig_process() -> void:
	trig_disable_node(rig)

func trig_disable_node(node: Node) -> void:
	node.set_physics_process(false)

func trig_bind_player_anchor() -> void:
	if is_instance_valid(rig): rig.bind_anchors(motor)

func trig_clear_subject() -> void:
	if is_instance_valid(rig): rig.clear_subject()

func _physics_process(delta: float) -> void:
	tick += 1
	if replay: _apply_replay_route()
	else:
		_handle_keys()
		collector.advance_collector_ticks()
		motor.step_motor(delta, tick, collector.get_direction(), CAMERA_RIGHT, CAMERA_BACK)
	var snapshot := rig.step_camera(delta)
	var commands := _consume_target_edges()
	var selection := selector.step_selection(tick, _raw_aim(), commands)
	last_selection = selection
	if replay or diagnostics:
		_emit({"event":"physics", "tick":tick, "timestamp_usec":Time.get_ticks_usec(), "selected_id":selection.get("selected_id", 0), "locked_id":selection.get("locked_id", 0), "mode":selection.get("mode", ""), "reason":selection.get("reason", ""), "raw_aim":_vec(selection.get("raw_aim", Vector3.FORWARD)), "resolved_aim":_vec(selection.get("resolved_aim", Vector3.FORWARD)), "candidates":selection.get("candidates", []), "player":_vec(motor.global_position), "ray_count":selection.get("ray_count", 0), "camera_boom":snapshot.get("actual_boom", 0.0), "commands":commands.map(func(value): return String(value))})
	if replay and tick >= REPLAY_TICKS:
		_emit({"event":"done", "physics_ticks":tick, "render_frames":frame})
		_close_log()
		get_tree().quit()

func _process(delta: float) -> void:
	frame += 1
	var selection := last_selection if not last_selection.is_empty() else selector.get_selection_snapshot()
	status.text = "ASH REQUIEM — P2-F04 TARGET SELECTOR LAB\nWASD move | Q lock/release | E cycle | R reset | F2 telemetry\nMode: %s   Selected: %s   Locked: %s\nReason: %s" % [selection.get("mode", "soft"), selection.get("selected_id", 0), selection.get("locked_id", 0), selection.get("reason", "reset")]
	if diagnostics or replay:
		var rows: Array[String] = []
		for item in selection.get("candidates", []): rows.append("%s: %.3f %s" % [item.get("id", 0), item.get("score", 0.0), item.get("global_reason", "")])
		status.text += "\n" + "\n".join(rows)
	if replay or diagnostics: _emit({"event":"render", "frame":frame, "timestamp_usec":Time.get_ticks_usec(), "frame_delta":delta, "physics_tick":tick, "selected_id":selection.get("selected_id", 0), "locked_id":selection.get("locked_id", 0), "reason":selection.get("reason", "")})

func _apply_replay_route() -> void:
	if tick == 100: _inject_key(KEY_D, true)
	if tick == 105: _inject_key(KEY_W, true)
	if tick == 106: _inject_key(KEY_W, false)
	if tick == 112: _inject_key(KEY_D, false)
	if tick == 130: _inject_key(KEY_W, true)
	if tick == 150: _inject_key(KEY_W, false)
	if tick == 100: _emit({"event":"marker", "marker":"expected_challenger_hold_start", "tick":tick, "incumbent_id":101, "challenger_id":202})
	if tick == 105: _emit({"event":"marker", "marker":"expected_lead_interrupted", "tick":tick, "challenger_id":202})
	if tick == 111: _emit({"event":"marker", "marker":"expected_challenger_switch", "tick":tick, "selected_id":202, "lead_ticks":6})
	if tick == 180: _inject_key(KEY_Q, true)
	if tick == 181: _inject_key(KEY_Q, false)
	if tick == 220: _inject_key(KEY_E, true)
	if tick == 221: _inject_key(KEY_E, false)
	collector.advance_collector_ticks()
	var movement: Vector2 = collector.get_direction() if tick >= 130 else Vector2.ZERO
	motor.step_motor(DT, tick, movement, CAMERA_RIGHT, CAMERA_BACK)
	candidates[0].position = Vector3(0.65, 0.9, -4.0)
	candidates[1].position = Vector3(1.69, 0.9, -3.63)
	candidates[2].position = Vector3(-1.69, 0.9, -3.63)
	if tick >= 360:
		candidates[0].position.x += sin(float(tick) * 0.04) * 0.45
		candidates[1].position.z += cos(float(tick) * 0.035) * 0.35
		candidates[2].position.x += sin(float(tick) * 0.03) * 0.4
	if tick == 240:
		var locked_id := int(last_selection.get("locked_id", 0))
		var locked_actor: Node3D = $TargetA
		for candidate in candidates:
			if int(candidate.get("stable_id")) == locked_id: locked_actor = candidate
		blocker.global_position = motor.global_position.lerp(locked_actor.global_position, 0.5)
		blocker.collision_layer = 1
		blocker.visible = true
		_emit({"event":"marker", "marker":"expected_lock_los_block", "tick":tick, "locked_id":locked_id})
	if tick == 280:
		blocker.collision_layer = 0
		blocker.visible = false
		_emit({"event":"marker", "marker":"expected_lock_los_clear", "tick":tick})
	if tick == 300: _inject_key(KEY_Q, true)
	if tick == 301: _inject_key(KEY_Q, false)
	if tick == 330: _inject_key(KEY_Q, true)
	if tick == 331: _inject_key(KEY_Q, false)
	if tick == 360: selector.set_manual_mode(true)

func _consume_target_edges() -> Array[StringName]:
	var commands: Array[StringName] = []
	for pending in collector.peek_edges():
		if pending.get("edge", "") != "pressed": continue
		var action := StringName(pending.get("action", ""))
		if action in [&"target_lock", &"target_switch"]:
			var edge: Dictionary = collector.consume_edge(action, "pressed", 0, collector.collector_tick)
			if not edge.is_empty(): commands.append(action)
	return commands

func _raw_aim() -> Vector3:
	var direction: Vector2 = collector.get_direction()
	if direction.length_squared() > 0.000001:
		return (CAMERA_RIGHT * direction.x + CAMERA_BACK * direction.y).normalized()
	return Vector3.ZERO

func _handle_keys() -> void:
	if Input.is_key_pressed(KEY_R) and not held.get(KEY_R, false):
		held[KEY_R] = true
		selector.reset_selection(); collector.reset_input(); player.reset_player()
	if not Input.is_key_pressed(KEY_R): held[KEY_R] = false
	if Input.is_key_pressed(KEY_F2) and not held.get(KEY_F2, false):
		held[KEY_F2] = true
		diagnostics = not diagnostics
		if diagnostics and log_file == null: _open_log(log_name)
	if not Input.is_key_pressed(KEY_F2): held[KEY_F2] = false
	if Input.is_key_pressed(KEY_ESCAPE): _close_log(); get_tree().quit()

func _inject_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	collector.accept_input_event(event)

func _notification(what: int) -> void:
	if replay: return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		selector.reset_selection()
		collector.handle_focus_lost()

func _open_log(name: String) -> void:
	log_path = "user://p2_f04_targeting_lab_%s.jsonl" % name
	log_file = FileAccess.open(log_path, FileAccess.WRITE)
	print("P2F04_TARGETING_LOG path=%s" % ProjectSettings.globalize_path(log_path))

func _close_log() -> void:
	if log_file != null: log_file.close(); log_file = null

func _emit(value: Dictionary) -> void:
	if log_file == null or log_lines >= MAX_LOG_LINES: return
	log_file.store_line(JSON.stringify(value)); log_lines += 1
	if log_lines % 60 == 0: log_file.flush()

func _safe_name(value: String) -> String:
	var cleaned := value.strip_edges().to_lower().replace("/", "_").replace("\\", "_").replace(" ", "_")
	return cleaned if not cleaned.is_empty() else "run"

func _vec(value: Variant) -> String:
	return "(%.4f, %.4f, %.4f)" % [value.x, value.y, value.z] if value is Vector3 else "(0.0000, 0.0000, 0.0000)"
