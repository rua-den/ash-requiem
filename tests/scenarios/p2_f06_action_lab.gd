extends Node3D

const DT := 1.0 / 60.0
const TOTAL_TICKS := 480
const LOG_PREFIX := "P2F06_ACTION_LAB"

@onready var player: Node = $Player
@onready var rig: Node = $CombatCamera
@onready var readout: Label = $CanvasLayer/Readout

var replay := false
var physics_tick := 0
var render_frame := 0
var log_path := ""
var log_file: FileAccess
var _previous_accumulated_input := true

func _ready() -> void:
	process_physics_priority = 20
	_parse_options()
	_previous_accumulated_input = Input.use_accumulated_input
	if replay:
		log_path = "user://p2_f06_action_lab_%s.jsonl" % _log_name()
		log_file = FileAccess.open(log_path, FileAccess.WRITE)
		if log_file == null:
			push_error("P2-F06 unable to open log: %s" % log_path)
			get_tree().quit(2)
			return
		Input.use_accumulated_input = false
	if rig != null and rig.has_method("bind_anchors"):
		rig.bind_anchors(player.motor)
	if replay:
		get_tree().physics_frame.connect(_on_physics_frame)
		_emit({"event": "begin", "marker": LOG_PREFIX, "replay": true, "physics_hz": Engine.physics_ticks_per_second, "ticks": TOTAL_TICKS, "log_path": log_path, "actual_log_path": ProjectSettings.globalize_path(log_path), "route": "SceneTree.physics_frame->Input.parse_input_event->player callback->trace"})

func _physics_process(_delta: float) -> void:
	if replay and physics_tick >= TOTAL_TICKS:
		_finish()
		return
	physics_tick += 1
	var state: Dictionary = player.action_runner.snapshot() if player.get("action_runner") != null else {"action_id": "", "phase": "neutral", "elapsed_seconds": 0.0, "instance_id": 0, "queued_destination": "", "last_decision": {}}
	_update_readout(state)
	_emit({"event": "physics", "tick": physics_tick, "timestamp_usec": Time.get_ticks_usec(), "player": _vec(player.global_position), "motor_position": _vec(player.motor.global_position), "action_id": String(state.get("action_id", "")), "phase": String(state.get("phase", "neutral")), "elapsed_seconds": state.get("elapsed_seconds", 0.0), "instance_id": int(state.get("instance_id", 0)), "queued_destination": String(state.get("queued_destination", "")), "decision": _json_safe(state.get("last_decision", {})), "input_edges": player.collector.peek_edges().size()})
	if replay and physics_tick >= TOTAL_TICKS:
		_finish()

func _process(delta: float) -> void:
	render_frame += 1
	if replay:
		_emit({"event": "render", "frame": render_frame, "timestamp_usec": Time.get_ticks_usec(), "frame_delta": delta, "physics_tick": physics_tick, "player": _vec(player.global_position)})

func _on_physics_frame() -> void:
	if replay and physics_tick < TOTAL_TICKS:
		_inject_tick_input(physics_tick + 1)

func _finish() -> void:
	if log_file == null:
		return
	_emit({"event": "done", "marker": LOG_PREFIX, "tick": TOTAL_TICKS, "status": "PASS", "log_path": log_path, "actual_log_path": ProjectSettings.globalize_path(log_path)})
	log_file.flush()
	log_file.close()
	log_file = null
	if replay:
		Input.use_accumulated_input = _previous_accumulated_input
	get_tree().quit(0)

func _parse_options() -> void:
	for argument in _all_args():
		if argument == "--p2-f06-replay":
			replay = true

func _all_args() -> PackedStringArray:
	var result := OS.get_cmdline_args()
	for argument in OS.get_cmdline_user_args():
		if not result.has(argument):
			result.append(argument)
	return result

func _log_name() -> String:
	for argument in _all_args():
		if argument.begins_with("--p2-f06-log-name="):
			var value := argument.trim_prefix("--p2-f06-log-name=")
			var safe := ""
			for character in value:
				if character in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_":
					safe += character
			return safe if not safe.is_empty() else "run"
	return "native" if not replay else "replay"

func _inject_tick_input(tick: int) -> void:
	var downs := {5: [KEY_W], 30: [KEY_J], 35: [KEY_J], 45: [KEY_J], 65: [KEY_D], 90: [KEY_J], 100: [KEY_K], 105: [KEY_J], 106: [KEY_K], 140: [KEY_J], 162: [KEY_K]}
	var ups := {20: [KEY_W], 31: [KEY_J], 36: [KEY_J], 46: [KEY_J], 82: [KEY_D], 91: [KEY_J], 101: [KEY_K], 106: [KEY_J], 107: [KEY_K], 141: [KEY_J], 163: [KEY_K]}
	for keycode in downs.get(tick, []):
		_parse_key(int(keycode), true)
	for keycode in ups.get(tick, []):
		_parse_key(int(keycode), false)

func _parse_key(keycode: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)

func _update_readout(state: Dictionary) -> void:
	readout.text = "ASH REQUIEM — P2-F06 ACTION LAB\nWASD move   J attack   K heavy attack\nTICK %d%s   POS %s\nACTION %s   PHASE %s   ELAPSED %.3f   INSTANCE %d\nQUEUE %s\nLAST %s" % [physics_tick, " / %d" % TOTAL_TICKS if replay else "", _vec(player.motor.global_position), String(state.get("action_id", "NEUTRAL")), String(state.get("phase", "neutral")), float(state.get("elapsed_seconds", 0.0)), int(state.get("instance_id", 0)), String(state.get("queued_destination", "")), str(state.get("last_decision", {}))]

func _emit(row: Dictionary) -> void:
	if log_file != null:
		log_file.store_line(JSON.stringify(row))

func _json_safe(value: Variant) -> Variant:
	if value is Dictionary:
		var result := {}
		for key in value:
			result[String(key)] = _json_safe(value[key])
		return result
	if value is StringName:
		return String(value)
	if value is Vector2:
		return {"x": value.x, "y": value.y}
	if value is Vector3:
		return _vec(value)
	return value

func _vec(value: Vector3) -> Dictionary:
	return {"x": value.x, "y": value.y, "z": value.z}
