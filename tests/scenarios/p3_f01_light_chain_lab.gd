extends "res://tests/scenarios/p2_f10_combat_debug_lab.gd"

const P3_LOG_PREFIX := "P3F01_LIGHT_CHAIN_LAB"
const P3_SEED := 20261207
const P3_TOTAL_TICKS := 480

var p3_replay_requested := false
var p3_log_tag := ""
var p3_input_schedule: Array[Dictionary] = []
var p3_last_selector: Dictionary = {}
var p3_last_reaction_tick := 0
var p3_last_pose := "neutral"
var p3_spawn_position := Vector3.ZERO
@onready var p3_dummy_mesh: MeshInstance3D = $Dummy/Mesh

func _parse_options() -> void:
	for argument in _all_args():
		var text := String(argument)
		if text == "--p3-f01-replay": p3_replay_requested = true
		if text.begins_with("--p3-f01-log-name="): p3_log_tag = _safe_tag(text.trim_prefix("--p3-f01-log-name="))
	super._parse_options()
	if p3_replay_requested and OS.is_debug_build(): replay = true
	if not OS.is_debug_build(): replay = false

func _log_name() -> String:
	if not p3_log_tag.is_empty(): return p3_log_tag
	for argument in _all_args():
		var text := String(argument)
		if text.begins_with("--p3-f01-log-name="):
			return _safe_tag(text.trim_prefix("--p3-f01-log-name="))
	return "native" if not replay else "replay"

func _ready() -> void:
	super._ready()
	p3_spawn_position = player.motor.global_position
	if readout != null:
		readout.visible = true
		readout.add_theme_font_size_override("font_size", 18)

func _physics_process(delta: float) -> void:
	if replay and physics_tick >= P3_TOTAL_TICKS:
		_finish()
		return
	super._physics_process(delta)

func _inject_tick_input(tick: int) -> void:
	# Exact native route: W 5..19 and one-tick J presses at 30, 49, 76.
	if tick == 5: _schedule_key(tick, KEY_W, true)
	if tick == 20: _schedule_key(tick, KEY_W, false)
	for attack_tick in [30, 49, 76]:
		if tick == attack_tick: _schedule_key(tick, KEY_J, true)
		if tick == attack_tick + 1: _schedule_key(tick, KEY_J, false)
	# F1 remains a user-controlled optional overlay; the P3 route itself has no
	# inherited F09/F10 D or duplicate J events.

func _schedule_key(tick: int, keycode: int, pressed: bool) -> void:
	p3_input_schedule.append({"tick": tick, "key": OS.get_keycode_string(keycode), "pressed": pressed})
	_parse_key(keycode, pressed)

func _update_f10_state() -> void:
	# F10 normally owns this call. Keep exactly one selector step per physics tick.
	var visible := overlay != null and overlay.visible and OS.is_debug_build()
	if debug_sphere != null: debug_sphere.visible = visible
	if reaction_marker != null:
		reaction_marker.visible = visible
		reaction_marker.rotation.y = float(dummy_receiver.reaction_tick % 60) * TAU / 60.0 if dummy_receiver != null else 0.0
	if selector != null and player != null:
		# Player._physics_process is the sole selector step owner.
		p3_last_selector = selector.get_selection_snapshot()
		selector_snapshot = p3_last_selector
	if overlay != null and (overlay.visible or replay):
		var action_state: Dictionary = player.action_runner.snapshot() if player.action_runner != null else {}
		var hit_state: Dictionary = player.melee_hitbox.snapshot() if player.melee_hitbox != null else {}
		var receiver_state: Dictionary = dummy_receiver.snapshot() if dummy_receiver != null else {}
		hit_state["receiver_health"] = receiver_state.get("health", null)
		hit_state["receiver_hits"] = receiver_state.get("hit_count", 0)
		hit_state["target_held"] = dummy_receiver.is_feedback_held() if dummy_receiver != null else false
		hit_state["target_remaining_ticks"] = dummy_receiver.feedback_remaining_ticks() if dummy_receiver != null else 0
		var owner_snapshot := {"action": action_state, "collector": {"collector_tick": player.collector.collector_tick, "pending_edges": player.collector.peek_edges()}, "hit": hit_state, "motor": {"position": player.motor.global_position, "velocity": player.motor.velocity, "facing": player.motor.facing, "grounded": player.motor.is_on_floor()}, "combat_action": player.action_runner.current_action if player.action_runner != null else null}
		var precision := {"source": "unavailable"}
		var counters := {"fps": Engine.get_frames_per_second(), "physics_queries": int(p3_last_selector.get("ray_count", 0))}
		overlay.capture(owner_snapshot, p3_last_selector, precision, physics_tick, P3_SEED, counters, replay)
		if overlay_label != null: overlay_label.text = overlay.last_label

func _update_readout(state: Dictionary) -> void:
	_update_f10_state()
	var event: Dictionary = dummy_receiver.last_event if dummy_receiver != null else {}
	var hit_state: Dictionary = player.melee_hitbox.snapshot() if player.melee_hitbox != null else {}
	var action_id := String(state.get("action_id", "NEUTRAL"))
	var pose := action_id if action_id != "" else "neutral"
	var queue_hint := ""
	var current_action: CombatAction = player.action_runner.current_action if player.action_runner != null else null
	var elapsed := float(state.get("elapsed_seconds", 0.0))
	if current_action != null and String(state.get("queued_destination", "")).is_empty() and _queue_window_open(current_action, elapsed):
		queue_hint = "J NOW"
	elif not String(state.get("queued_destination", "")).is_empty():
		queue_hint = "QUEUED"
	if pose != "neutral": p3_last_pose = pose
	if dummy_receiver != null: p3_last_reaction_tick = dummy_receiver.reaction_tick
	var reaction_held := dummy_receiver != null and dummy_receiver.is_feedback_held()
	if p3_dummy_mesh != null:
		var reaction_scale := 1.12 if reaction_held else 1.0
		p3_dummy_mesh.scale = Vector3.ONE * reaction_scale
		p3_dummy_mesh.rotation.y = float(p3_last_reaction_tick % 8) * 0.035 if reaction_held else 0.0
	readout.text = "ASH REQUIEM — P3-F01 LIGHT CHAIN LAB\nWASD move   J light chain   R reset   F1 optional overlay\nTICK %d / %d   STEP %s   PHASE %s   ELAPSED %.3f   INSTANCE %d\nQUEUE %s %s   DECISION %s\nDUMMY 101   HEALTH %.1f   HITS %d   LAST DAMAGE %.1f\nSTYLE %s   TARGET HELD %s   REACTION %d   POSE %s" % [physics_tick, P3_TOTAL_TICKS, action_id, String(state.get("phase", "neutral")), elapsed, int(state.get("instance_id", 0)), String(state.get("queued_destination", "")), queue_hint, str(state.get("last_decision", {})), float(dummy_receiver.health), int(dummy_receiver.hit_count), float(event.get("damage", 0.0)), String(event.get("style_event", "")), str(hit_state.get("target_held", false)), p3_last_reaction_tick, p3_last_pose]

func _queue_window_open(action: CombatAction, elapsed: float) -> bool:
	for window in action.queue_windows:
		if elapsed >= float(window.x) and elapsed < float(window.y): return true
	return false

func _emit(row: Dictionary) -> void:
	var enriched := row.duplicate(true)
	enriched["feature_id"] = "P3-F01"
	enriched["p3_feature_id"] = "P3-F01"
	enriched["p3_marker"] = P3_LOG_PREFIX
	if row.get("event") == "begin":
		enriched["marker"] = P3_LOG_PREFIX
		enriched["route"] = "native W/J -> collector -> player -> action_runner -> melee_hitbox -> receiver"
		enriched["input_schedule"] = p3_input_schedule.duplicate(true)
	if row.get("event") == "physics":
		var action_state: Dictionary = player.action_runner.snapshot() if player.action_runner != null else {}
		var hit_state: Dictionary = player.melee_hitbox.snapshot() if player.melee_hitbox != null else {}
		var event: Dictionary = dummy_receiver.last_event if dummy_receiver != null else {}
		enriched["action"] = _json_safe(action_state)
		enriched["elapsed"] = float(action_state.get("elapsed_seconds", 0.0))
		enriched["queued_destination"] = String(action_state.get("queued_destination", ""))
		enriched["decision"] = _json_safe(action_state.get("last_decision", {}))
		enriched["target_held"] = dummy_receiver.is_feedback_held() if dummy_receiver != null else false
		enriched["reaction"] = {"tick": p3_last_reaction_tick, "ready": not bool(enriched["target_held"])}
		enriched["target_reaction_pose"] = {"held": bool(enriched["target_held"]), "scale": _vec(p3_dummy_mesh.scale) if p3_dummy_mesh != null else Vector3.ONE, "rotation_y": p3_dummy_mesh.rotation.y if p3_dummy_mesh != null else 0.0}
		enriched["swing_pose"] = {"action": p3_last_pose, "rotation": _vec(player.get_node("Motor/SwingMarker").rotation) if player.has_node("Motor/SwingMarker") else Vector3.ZERO}
		enriched["accepted_events"] = _json_safe(hit_state.get("last_events", []))
		enriched["health"] = float(dummy_receiver.health) if dummy_receiver != null else 0.0
		enriched["last_damage"] = float(event.get("damage", 0.0))
		enriched["style_event"] = String(event.get("style_event", ""))
		enriched["input_event_schedule"] = p3_input_schedule.duplicate(true)
		enriched["selector"] = _json_safe(p3_last_selector)
	super._emit(enriched)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		reset_p3_lab()
		return
	super._input(event)

func reset_p3_lab() -> void:
	player.reset_player()
	dummy_receiver.reset_health()
	player.motor.global_position = p3_spawn_position
	p3_input_schedule.clear()
	p3_last_pose = "neutral"
	p3_last_reaction_tick = 0
	if selector != null: selector.reset_selection()
	if reaction_marker != null: reaction_marker.rotation = Vector3.ZERO

func _safe_tag(value: String) -> String:
	var safe := ""
	for character in value:
		if character in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_": safe += character
	return safe if not safe.is_empty() else "run"
