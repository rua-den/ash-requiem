extends "res://tests/scenarios/p2_f08_hit_lab.gd"

const F09_LOG_PREFIX := "P2F09_HITSTOP_LAB"
var feedback_off := false

@onready var reaction_marker: Node3D = $ReactionMarker
@onready var camera_rig: Node = $CombatCamera

func _parse_options() -> void:
	replay = "--p2-f09-replay" in _all_args() or "--p2-f06-replay" in _all_args()
	feedback_off = "--p2-f09-feedback-off" in _all_args()
	super._parse_options()
	if feedback_off and player.melee_hitbox != null:
		player.melee_hitbox.feedback_enabled = false

func _log_name() -> String:
	for argument in _all_args():
		var text := String(argument)
		if text.begins_with("--p2-f09-log-name=") or text.begins_with("--p2-f06-log-name="):
			var value: String = text.split("=", false, 1)[1]
			var safe := ""
			for character in value:
				if character in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_": safe += character
			return safe if not safe.is_empty() else "run"
	return "native" if not replay else "replay"

func _inject_tick_input(tick: int) -> void:
	var downs := {5: [KEY_W], 30: [KEY_J], 37: [KEY_J, KEY_D]}
	var ups := {20: [KEY_W], 31: [KEY_J], 38: [KEY_J], 42: [KEY_D]}
	for keycode in downs.get(tick, []): _parse_key(int(keycode), true)
	for keycode in ups.get(tick, []): _parse_key(int(keycode), false)

func _update_readout(state: Dictionary) -> void:
	var last_event: Dictionary = dummy_receiver.last_event if dummy_receiver != null else {}
	var camera_state: Dictionary = camera_rig.get_camera_snapshot() if camera_rig != null and camera_rig.has_method("get_camera_snapshot") else {}
	if reaction_marker != null and dummy_receiver != null: reaction_marker.rotation.y = float(dummy_receiver.reaction_tick % 60) * TAU / 60.0
	readout.text = "ASH REQUIEM — P2-F09 HITSTOP LAB\nWASD move   J attack   K heavy attack   R reset\nTICK %d / %d   POS %s\nACTION %s   PHASE %s   ELAPSED %.3f   INSTANCE %d\nDUMMY 101  HEALTH %.1f   HITS %d   REACTION %d\nATTACK HOLD %s (%d)   TARGET HOLD %s (%d)\nCAMERA %s   HUD %d" % [physics_tick, TOTAL_TICKS, _vec(player.motor.global_position), String(state.get("action_id", "")), String(state.get("phase", "neutral")), float(state.get("elapsed_seconds", 0.0)), int(state.get("instance_id", 0)), float(dummy_receiver.health), int(dummy_receiver.hit_count), dummy_receiver.reaction_tick, str(player.melee_hitbox.is_feedback_held()), player.melee_hitbox.feedback_remaining_ticks(), str(dummy_receiver.is_feedback_held()), dummy_receiver.feedback_remaining_ticks(), _vec(camera_state.get("position", Vector3.ZERO)), physics_tick]

func _emit(row: Dictionary) -> void:
	var enriched := row.duplicate(true)
	enriched["feature_id"] = "P2-F09"
	if row.get("event") in ["begin", "done"]: enriched["marker"] = F09_LOG_PREFIX
	if row.get("event") == "begin":
		enriched["feedback_enabled"] = not feedback_off
		enriched["fixture"] = "res://tests/fixtures/p2_f09/hitstop_opener.tres"
	if row.get("event") == "physics" and player.melee_hitbox != null and dummy_receiver != null:
		var camera_state: Dictionary = camera_rig.get_camera_snapshot() if camera_rig != null and camera_rig.has_method("get_camera_snapshot") else {}
		enriched["collector_tick"] = player.collector.collector_tick
		enriched["pending_edges"] = _event_rows(player.collector.peek_edges())
		enriched["target_reaction_tick"] = dummy_receiver.reaction_tick
		enriched["attacker_held"] = player.melee_hitbox.is_feedback_held()
		enriched["target_held"] = dummy_receiver.is_feedback_held()
		enriched["attacker_remaining_ticks"] = player.melee_hitbox.feedback_remaining_ticks()
		enriched["target_remaining_ticks"] = dummy_receiver.feedback_remaining_ticks()
		enriched["camera_position"] = _vec(camera_state.get("position", Vector3.ZERO))
		enriched["camera_focus"] = _vec(camera_state.get("focus", Vector3.ZERO))
		enriched["hud_tick"] = physics_tick
		enriched["time_scale"] = Engine.time_scale
		enriched["reaction_marker_rotation_y"] = reaction_marker.rotation.y if reaction_marker != null else 0.0
		enriched["swing_marker_rotation"] = _vec(player.get_node("Motor/SwingMarker").rotation)
	super._emit(enriched)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R: reset_f09_lab()

func reset_f09_lab() -> void:
	player.reset_player()
	dummy_receiver.reset_health()
	if reaction_marker != null: reaction_marker.rotation = Vector3.ZERO
