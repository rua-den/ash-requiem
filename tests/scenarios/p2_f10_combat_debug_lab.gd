extends "res://tests/scenarios/p2_f09_hitstop_lab.gd"

const F10_LOG_PREFIX := "P2F10_COMBAT_DEBUG_LAB"
const TEST_SEED := 20261202
const PRECISION_OPEN_START := 60
const PRECISION_OPEN_END := 64
const PRECISION_CLOSE_TICK := 65
const RELEASE_PROOF_TICKS := 120

@onready var selector: AshTargetSelector = $TargetSelector
@onready var candidate: AshTargetCandidate = $Dummy
@onready var overlay: CombatDebugOverlay = $CombatDebugOverlay
@onready var overlay_label: Label = $CombatDebugOverlay/Label

var overlay_visible := false
var overlay_visible_ticks := 0
var selector_snapshot: Dictionary = {}
var precision_source_available := false
var release_proof := false
var overlay_off := false
var f10_replay_requested := false
var release_attempts := {"f1": 0, "reset": 0}
var release_movement_seen := false
var release_proof_done := false
var release_proof_tag := ""
var release_start_position := Vector3.ZERO
var release_layer_ever := false
var release_marker_ever := false
var release_readout_ever := false
var release_writer_ever := false

func _parse_options() -> void:

	for argument in _all_args():
		var text := String(argument)
		if text == "--p2-f10-release-proof": release_proof = true
		if text == "--p2-f10-overlay-off": overlay_off = true
		if text.begins_with("--p2-f10-log-name="): release_proof_tag = _safe_tag(text.trim_prefix("--p2-f10-log-name="))
		if text == "--p2-f10-replay": f10_replay_requested = true
		if text == "--p2-f10-replay" or text == "--p2-f09-replay" or text == "--p2-f06-replay": replay = true
	if release_proof and OS.is_debug_build():
		release_proof = false
	if not OS.is_debug_build():
		replay = false
		overlay_visible = false
		return
	precision_source_available = true
	super._parse_options()
	if OS.is_debug_build() and f10_replay_requested: replay = true
	# F10 is opt-in and release identity, never command-line identity.
	if not OS.is_debug_build(): overlay_visible = false

func _ready() -> void:
	super._ready()
	if selector != null and candidate != null:
		selector.configure(player.motor, camera_rig, [candidate])
	release_start_position = player.motor.global_position
	if readout != null: readout.visible = false
	if overlay != null: overlay.set_overlay_visible(false)
	if overlay != null: overlay.set_process_input(false)
	if debug_sphere != null: debug_sphere.visible = false
	if reaction_marker != null: reaction_marker.visible = false

func _physics_process(delta: float) -> void:
	if release_proof:
		if physics_tick >= RELEASE_PROOF_TICKS:
			_finish_release_proof()
			return
		physics_tick += 1
		if physics_tick == 5: _parse_key(KEY_W, true)
		if physics_tick == 20: _parse_key(KEY_W, false)
		if physics_tick == 30: _parse_key(KEY_J, true)
		if physics_tick == 31: _parse_key(KEY_J, false)
		if physics_tick == 75: _parse_key(KEY_R, true)
		if physics_tick == 76: _parse_key(KEY_R, false)
		if physics_tick == 2: _parse_key(KEY_F1, true)
		if physics_tick == 3: _parse_key(KEY_F1, false)
		_update_f10_state()
		if Vector2(player.motor.global_position.x, player.motor.global_position.z).distance_to(Vector2(release_start_position.x, release_start_position.z)) > 0.01: release_movement_seen = true
		release_layer_ever = release_layer_ever or (overlay != null and overlay.visible)
		release_marker_ever = release_marker_ever or (reaction_marker != null and reaction_marker.visible) or (debug_sphere != null and debug_sphere.visible)
		release_readout_ever = release_readout_ever or (readout != null and readout.visible) or (overlay != null and overlay.visible and overlay_label != null and overlay_label.visible)
		release_writer_ever = release_writer_ever or log_file != null
		return
	super._physics_process(delta)

func _on_physics_frame() -> void:
	if release_proof: return
	super._on_physics_frame()

func _inject_tick_input(tick: int) -> void:
	if not overlay_off:
		if tick == 2: _parse_key(KEY_F1, true)
		if tick == 3: _parse_key(KEY_F1, false)
		if tick == 75: _parse_key(KEY_F1, true)
		if tick == 76: _parse_key(KEY_F1, false)
	super._inject_tick_input(tick)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		if event.physical_keycode == KEY_F1 and event.pressed:
			if release_proof:
				release_attempts["f1"] += 1
				if overlay != null: overlay._input(event)
			elif overlay != null:
				overlay._input(event)
		if event.physical_keycode == KEY_R and event.pressed and release_proof:
			release_attempts["reset"] += 1
		if not release_proof and OS.is_debug_build() and event.physical_keycode == KEY_R and event.pressed:
			super._input(event)

func _update_f10_state() -> void:
	var visible := overlay != null and overlay.visible and OS.is_debug_build()
	if debug_sphere != null: debug_sphere.visible = visible
	if reaction_marker != null:
		reaction_marker.visible = visible
		reaction_marker.rotation.y = float(dummy_receiver.reaction_tick % 60) * TAU / 60.0 if dummy_receiver != null else 0.0
	if release_proof: return
	if overlay != null and not overlay.visible and not replay: return
	if selector != null and player != null:
		selector_snapshot = selector.step_selection(physics_tick, _raw_aim())
	if overlay != null:
		overlay_visible = overlay.visible
		if debug_sphere != null: debug_sphere.visible = overlay_visible and OS.is_debug_build()
		if reaction_marker != null: reaction_marker.visible = overlay_visible and OS.is_debug_build()
		if overlay_visible and OS.is_debug_build(): overlay_visible_ticks += 1
		var action_state: Dictionary = player.action_runner.snapshot() if player.action_runner != null else {}
		var hit_state: Dictionary = player.melee_hitbox.snapshot() if player.melee_hitbox != null else {}
		var receiver_state: Dictionary = dummy_receiver.snapshot() if dummy_receiver != null else {}
		hit_state["receiver_health"] = receiver_state.get("health", null)
		hit_state["receiver_hits"] = receiver_state.get("hit_count", 0)
		hit_state["target_held"] = dummy_receiver.is_feedback_held() if dummy_receiver != null else false
		hit_state["target_remaining_ticks"] = dummy_receiver.feedback_remaining_ticks() if dummy_receiver != null else 0
		hit_state["last_query_result_count"] = player.melee_hitbox.last_query_result_count if player.melee_hitbox != null else 0
		var owner_snapshot := {"action": action_state, "collector": {"collector_tick": player.collector.collector_tick, "pending_edges": player.collector.peek_edges()}, "hit": hit_state, "motor": {"position": player.motor.global_position, "velocity": player.motor.velocity, "facing": player.motor.facing, "grounded": player.motor.is_on_floor()}, "combat_action": player.action_runner.current_action if player.action_runner != null else null}
		var precision := {"source": "synthetic_fixture", "start_tick": PRECISION_OPEN_START, "end_tick": PRECISION_CLOSE_TICK} if precision_source_available else {}
		var counters := {"fps": Engine.get_frames_per_second(), "physics_queries": int(selector_snapshot.get("ray_count", 0))}
		overlay.capture(owner_snapshot, selector_snapshot, precision, physics_tick, TEST_SEED, counters, replay)
		if overlay_label != null: overlay_label.text = overlay.last_label

func _update_readout(state: Dictionary) -> void:
	_update_f10_state()
	if readout != null: readout.visible = false

func _emit(row: Dictionary) -> void:
	var enriched := row.duplicate(true)
	enriched["feature_id"] = "P2-F10"
	enriched["overlay_feature_id"] = "P2-F10"
	if row.get("event") == "begin":
		enriched["seed"] = TEST_SEED
		enriched["overlay_initially_hidden"] = true
		enriched["runtime_debug_build"] = OS.is_debug_build()
		enriched["precision_source"] = "synthetic_fixture" if precision_source_available else "unavailable"
	if row.get("event") == "physics":
		enriched["overlay_visible"] = overlay.visible if overlay != null else false
		enriched["overlay_visible_ticks"] = overlay_visible_ticks
		enriched["overlay_label"] = overlay_label.text if overlay_label != null else ""
		enriched["overlay_snapshot"] = _json_safe(overlay.last_sample) if overlay != null else {}
		enriched["overlay_sample_count"] = overlay.sample_count if overlay != null else 0
		enriched["selector"] = _json_safe(selector_snapshot)
		enriched["reaction_marker_rotation_y"] = reaction_marker.rotation.y if reaction_marker != null else 0.0
		enriched["precision_fixture"] = {"open_start": PRECISION_OPEN_START, "open_end_inclusive": PRECISION_OPEN_END, "close_tick": PRECISION_CLOSE_TICK, "source": "synthetic_fixture" if precision_source_available else "unavailable"}
		enriched["precision_state"] = "open" if physics_tick >= PRECISION_OPEN_START and physics_tick <= PRECISION_OPEN_END else "closed"
	if not release_proof: super._emit(enriched)

func _raw_aim() -> Vector3:
	return player.motor.facing

func _parse_key(keycode: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)

func _safe_tag(value: String) -> String:
	var safe := ""
	for character in value:
		if character in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_": safe += character
	return safe if not safe.is_empty() else "run"

func _log_name() -> String:
	return release_proof_tag if not release_proof_tag.is_empty() else super._log_name()

func _finish_release_proof() -> void:
	if release_proof_done: return
	release_proof_done = true
	var tag := release_proof_tag if not release_proof_tag.is_empty() else "run"
	var path := "user://p2_f10_release_proof_%s.json" % tag
	var proof := {"tag": tag, "feature_id": "P2-F10", "build_identity": "release" if not OS.is_debug_build() else "debug", "runtime_debug_build": OS.is_debug_build(), "attempts": release_attempts, "overlay_visible_ticks": overlay_visible_ticks, "overlay_visible": overlay.visible if overlay != null else false, "overlay_sample_count": overlay.sample_count if overlay != null else -1, "readout_visible": readout.visible if readout != null else false, "debug_sphere_visible": debug_sphere.visible if debug_sphere != null else false, "reaction_marker_visible": reaction_marker.visible if reaction_marker != null else false, "layer_ever_visible": release_layer_ever, "markers_ever_visible": release_marker_ever, "readout_ever_visible": release_readout_ever, "writer_ever_opened": release_writer_ever, "telemetry_emitted": log_file != null, "health": dummy_receiver.health, "hit_count": dummy_receiver.hit_count, "movement_seen": release_movement_seen, "bounded_tick": physics_tick, "status": "PASS" if not OS.is_debug_build() and int(release_attempts.get("f1", 0)) >= 1 and int(release_attempts.get("reset", 0)) >= 1 and overlay_visible_ticks == 0 and (overlay.sample_count if overlay != null else 0) == 0 and not release_layer_ever and not release_marker_ever and not release_readout_ever and not release_writer_ever and release_movement_seen and dummy_receiver.health == 90.0 and dummy_receiver.hit_count == 1 else "FAIL"}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(proof))
		file.close()
	print("P2-F10 RELEASE PROOF ", JSON.stringify(proof))
	get_tree().quit(0 if proof["status"] == "PASS" else 3)
