extends Node3D

const DT := 1.0 / 60.0
const TOTAL_TICKS := 480

@onready var player: Node = $Player
@onready var dummy_receiver: HitReceiver = $Dummy/HitReceiver
@onready var readout: Label = $CanvasLayer/Readout

var replay := false
var physics_tick := 0
var log_file: FileAccess
var log_path := ""
var _previous_accumulated_input := true

func _ready() -> void:
	process_physics_priority = 20
	for argument in OS.get_cmdline_args():
		if argument == "--p2-f06-replay": replay = true
	_previous_accumulated_input = Input.use_accumulated_input
	if replay:
		Input.use_accumulated_input = false
		log_path = "user://p2_f08_hit_lab_%s.jsonl" % _log_name()
		log_file = FileAccess.open(log_path, FileAccess.WRITE)
		_emit({"event": "begin", "marker": "P2F08_HIT_LAB", "replay": true, "ticks": TOTAL_TICKS, "actual_log_path": ProjectSettings.globalize_path(log_path)})
		get_tree().physics_frame.connect(_on_physics_frame)

func _physics_process(_delta: float) -> void:
	if physics_tick >= TOTAL_TICKS:
		if replay: _finish()
		return
	physics_tick += 1
	var state: Dictionary = player.action_runner.snapshot()
	var hitbox_state: Dictionary = player.melee_hitbox.snapshot()
	readout.text = "ASH REQUIEM — P2-F08 HIT LAB\nTICK %d / %d\nACTION %s  PHASE %s  INSTANCE %d\nDUMMY HEALTH %.1f  HITS %d\nQUERY %s SAMPLES %d" % [physics_tick, TOTAL_TICKS, String(state.action_id), String(state.phase), int(state.instance_id), dummy_receiver.health, dummy_receiver.accepted_events.size(), String(hitbox_state.last_reason), int(hitbox_state.last_sample_count)]
	_emit({"event": "physics", "tick": physics_tick, "motor_position": _vec(player.motor.global_position), "action_id": String(state.action_id), "phase": String(state.phase), "instance_id": int(state.instance_id), "receiver_id": int(dummy_receiver.accepted_events[-1].get("receiver_id", 0)) if not dummy_receiver.accepted_events.is_empty() else 0, "damage": float(dummy_receiver.accepted_events[-1].get("damage", 0.0)) if not dummy_receiver.accepted_events.is_empty() else 0.0, "health": dummy_receiver.health, "hit_count": dummy_receiver.accepted_events.size(), "query_reason": String(hitbox_state.last_reason), "sample_count": int(hitbox_state.last_sample_count)})
	if replay and physics_tick >= TOTAL_TICKS: _finish()

func _on_physics_frame() -> void:
	if replay and physics_tick < TOTAL_TICKS:
		_inject_tick_input(physics_tick + 1)

func _inject_tick_input(tick: int) -> void:
	var downs := {5: [KEY_W], 30: [KEY_J]}
	var ups := {20: [KEY_W], 31: [KEY_J]}
	for keycode in downs.get(tick, []): _parse_key(int(keycode), true)
	for keycode in ups.get(tick, []): _parse_key(int(keycode), false)

func _parse_key(keycode: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)

func _log_name() -> String:
	for argument in OS.get_cmdline_args():
		if String(argument).begins_with("--p2-f06-log-name="):
			return String(argument).trim_prefix("--p2-f06-log-name=")
	return "replay"

func _finish() -> void:
	if log_file == null: return
	_emit({"event": "done", "marker": "P2F08_HIT_LAB", "tick": TOTAL_TICKS, "status": "PASS", "actual_log_path": ProjectSettings.globalize_path(log_path)})
	log_file.flush()
	log_file.close()
	log_file = null
	Input.use_accumulated_input = _previous_accumulated_input
	get_tree().quit(0)

func _emit(row: Dictionary) -> void:
	if log_file != null: log_file.store_line(JSON.stringify(row))

func _vec(value: Vector3) -> Dictionary:
	return {"x": value.x, "y": value.y, "z": value.z}
