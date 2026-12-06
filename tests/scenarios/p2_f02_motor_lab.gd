extends Node3D

const SEED_VALUE := 20261202
const WARMUP_TICKS := 300
const REPLAY_TICKS := 1800
const MAX_TRACE_LINES := 5500
const RIGHT := Vector3(0.7071068, 0.0, -0.7071068)
const BACK := Vector3(0.7071068, 0.0, 0.7071068)

@onready var player: Node3D = $Player
@onready var status_label: Label = $CanvasLayer/Panel/Status
@onready var motor: CharacterBody3D = $Player/Motor
var replay := false
var diagnostics := false
var cap := 60
var replay_tick := 0
var physics_samples := 0
var process_samples := 0
var trace: Array[String] = []
var log_file: FileAccess
var finished := false
var held_keys: Dictionary = {}

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): args = OS.get_cmdline_args()
	replay = "--p2-f02-replay" in args
	diagnostics = "--p2-f02-diagnostics" in args
	for arg in args:
		if String(arg).begins_with("--p2-f02-cap="): cap = maxi(1, int(String(arg).trim_prefix("--p2-f02-cap=")))
	if replay:
		player.set_physics_process(false)
		log_file = FileAccess.open("user://p2_f02_motor_lab_%d.jsonl" % cap, FileAccess.WRITE)
		_emit({"event":"begin", "seed":SEED_VALUE, "physics_hz":60, "cap":cap})
		print("P2F02_REPLAY_BEGIN seed=%d cap=%d physics_hz=60 warmup=%d replay_ticks=%d" % [SEED_VALUE, cap, WARMUP_TICKS, REPLAY_TICKS])
	elif diagnostics:
		_open_manual_log()

func _physics_process(delta: float) -> void:
	physics_samples += 1
	if replay and physics_samples <= WARMUP_TICKS:
		_motor_warmup(delta, physics_samples)
	if replay and physics_samples == WARMUP_TICKS:
		_emit({"event":"warmup_end", "tick":physics_samples, "position":_vec(motor.global_position), "velocity":_vec(motor.velocity), "grounded":motor.is_on_floor()})
	if replay and physics_samples > WARMUP_TICKS and replay_tick < REPLAY_TICKS:
		replay_tick += 1
		var snapshot: Dictionary = _step_replay(delta, physics_samples, _authored_intent(replay_tick), _authored_request(replay_tick))
		if replay_tick > REPLAY_TICKS - 600:
			_emit({"event":"physics", "tick":physics_samples, "replay_tick":replay_tick, "time_usec":Time.get_ticks_usec(), "position":_vec(snapshot.get("position", motor.global_position)), "velocity":_vec(snapshot.get("velocity", motor.velocity)), "facing":_vec(snapshot.get("facing", motor.facing)), "grounded":bool(snapshot.get("grounded", motor.is_on_floor())), "reason":String(snapshot.get("reason", "")), "request_accepted":bool(snapshot.get("motion_request_accepted", false))})
		if replay_tick == REPLAY_TICKS:
			print("P2F02_REPLAY_PHYSICS_DONE samples=%d final_tick=%d" % [REPLAY_TICKS, physics_samples])
			_finish_replay()
func _motor_warmup(delta: float, tick: int) -> void:
	motor.step_motor(delta, tick, Vector2.ZERO, RIGHT, BACK)
func _step_replay(delta: float, tick: int, intent: Vector2, request: Dictionary) -> Dictionary:
	if player.has_method("step_motor_for_fixture"): return player.step_motor_for_fixture(delta, tick, intent, RIGHT, BACK, request)
	return motor.step_motor(delta, tick, intent, RIGHT, BACK, request)

func _authored_intent(tick: int) -> Vector2:
	var phase := (tick + SEED_VALUE % 97) % 480
	if phase < 90: return Vector2(1, 0)
	if phase < 180: return Vector2(0, 1)
	if phase < 270: return Vector2(-0.7, -0.35)
	if phase < 360: return Vector2.ZERO
	return Vector2(-1, 0)

func _authored_request(tick: int) -> Dictionary:
	if tick % 120 >= 12 and tick % 120 < 30: return {"velocity":Vector3(2.5, 0.0, -1.5), "facing":Vector3(1, 0, -1)}
	return {}

func _handle_manual_keys() -> void:
	if Input.is_key_pressed(KEY_R) and not held_keys.get("reset", false):
		held_keys["reset"] = true
		player.reset_player()
	if not Input.is_key_pressed(KEY_R): held_keys["reset"] = false
	if Input.is_key_pressed(KEY_F2) and not held_keys.get("diag", false):
		held_keys["diag"] = true
		diagnostics = not diagnostics
		if diagnostics and log_file == null: _open_manual_log()
	if not Input.is_key_pressed(KEY_F2): held_keys["diag"] = false
	if Input.is_key_pressed(KEY_ESCAPE): get_tree().quit()

func _open_manual_log() -> void:
	log_file = FileAccess.open("user://p2_f02_manual_%d.jsonl" % Time.get_unix_time_from_system(), FileAccess.WRITE)
	print("P2F02_MANUAL_LOG path=%s" % ProjectSettings.globalize_path(log_file.get_path()))

func _finish_replay() -> void:
	if finished: return
	finished = true
	_emit({"event":"done", "physics_ticks":physics_samples, "replay_ticks":replay_tick})
	if log_file != null: log_file.close()
	print("P2F02_REPLAY_LOG path=%s" % ProjectSettings.globalize_path("user://p2_f02_motor_lab_%d.jsonl" % cap))
	get_tree().quit()

func _emit(value: Dictionary) -> void:
	if trace.size() >= MAX_TRACE_LINES: return
	var line := JSON.stringify(value)
	trace.append(line)
	if log_file != null: log_file.store_line(line)

func _vec(value: Vector3) -> String: return "(%.4f, %.4f, %.4f)" % [value.x, value.y, value.z]
func _vec2(value: Vector2) -> String: return "(%.3f, %.3f)" % [value.x, value.y]











func _process(_delta: float) -> void:
	process_samples += 1
	if replay and physics_samples > WARMUP_TICKS and replay_tick < REPLAY_TICKS:
		_emit({"event":"process", "sample":process_samples, "time_usec":Time.get_ticks_usec(), "physics_tick":physics_samples})
	if replay: return
	_handle_manual_keys()
	var input: Node = player.get_node("PlayerInput")
	var device: Dictionary = input.get_selected_device()
	status_label.text = "ASH REQUIEM — P2-F02 MOTOR LAB\nWASD / arrows: camera-relative movement    R: reset    Esc: quit\nF2: toggle bounded telemetry\n\nPosition: %s\nVelocity: %s\nFacing: %s\nGrounded: %s   Floor: %.1f°\nInput: %s   Device: %s\n%s" % [_vec(motor.global_position), _vec(motor.velocity), _vec(motor.facing), motor.is_on_floor(), rad_to_deg(motor.get_floor_angle()), _vec2(input.get_direction()), device.get("kind", "none"), "Diagnostics: ON" if diagnostics else "Diagnostics: OFF"]
	if diagnostics and process_samples % 30 == 0:
		_emit({"event":"manual", "sample":process_samples, "time_usec":Time.get_ticks_usec(), "physics_tick":player.physics_tick, "collector_tick":input.collector_tick, "position":_vec(motor.global_position), "velocity":_vec(motor.velocity), "facing":_vec(motor.facing), "grounded":motor.is_on_floor(), "input":_vec2(input.get_direction()), "device":device.get("kind", "none"), "edges":input.peek_edges().size()})
