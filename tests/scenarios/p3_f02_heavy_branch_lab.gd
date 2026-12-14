extends "res://tests/scenarios/p3_f01_light_chain_lab.gd"

const P3_F02_LOG_PREFIX := "P3F02_HEAVY_BRANCH_LAB"
var p3_f02_replay_requested := false
var p3_f02_light_replay := false
var p3_f02_human_capture := false
var p3_f02_log_tag := ""

func _enter_tree() -> void:
	var player := get_node_or_null("Player")
	if player == null: return
	var follow: CombatAction = load("res://game/combat/light_chain/light_follow.tres").duplicate(true)
	follow.cancels = [{"destination_id": &"heavy_finish", "window": Vector2(0.25, 0.35)}]
	var heavy: CombatAction = load("res://game/combat/light_chain/heavy_finish.tres")
	var finish: CombatAction = load("res://game/combat/light_chain/light_finish.tres")
	var opener: CombatAction = load("res://game/combat/light_chain/light_opener.tres")
	var library: AnimationLibrary = load("res://game/combat/light_chain/light_chain_animations.tres").duplicate(true)
	library.add_animation(&"heavy_finish_anim", load("res://game/combat/light_chain/heavy_finish_animation.tres"))
	var actions: Array[CombatAction] = [opener, follow, finish, heavy]
	player.set("action_set", actions)
	player.set("action_animation_library", library)
	player.set("action_opener_id", &"light_opener")
	var animation_player := player.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if animation_player != null: animation_player.libraries = {&"": library}

func _ready() -> void:
	super._ready()
	candidate.tree_exiting.connect(_drop_dummy)
	candidate.tree_entered.connect(_restore_dummy.bind(candidate))
	if readout != null:
		readout.visible = overlay != null and overlay.visible
	if p3_f02_human_capture:
		log_path = "user://p3_f02_human_%s.jsonl" % _log_name()
		log_file = FileAccess.open(log_path, FileAccess.WRITE)
		if log_file == null: push_error("P3-F02 unable to open human capture: %s" % log_path)
		else: _emit({"event": "begin", "feature_id": "P3-F02", "capture": "human", "log_path": log_path, "actual_log_path": ProjectSettings.globalize_path(log_path), "overlay_initially_hidden": overlay.visible if overlay != null else false, "readout_initially_visible": readout.visible if readout != null else false})

func _drop_dummy() -> void:
	# Remove the node from the selector's roster before the next player step.
	selector.configure(player.motor, camera_rig, [])
	candidate = null
	dummy_receiver = null
	p3_dummy_mesh = null
	p3_last_reaction_tick = 0

func _restore_dummy(dummy: AshTargetCandidate) -> void:
	if dummy.get_parent() != self:
		return
	candidate = dummy
	dummy_receiver = dummy.get_node("HitReceiver")
	p3_dummy_mesh = dummy.get_node("Mesh")
	selector.configure(player.motor, camera_rig, [dummy])

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and log_file != null:
		log_file.flush(); log_file.close(); log_file = null

func _parse_options() -> void:
	for argument in _all_args():
		var text := String(argument)
		if text == "--p3-f02-replay": p3_f02_replay_requested = true
		if text == "--p3-f02-light-replay": p3_f02_light_replay = true
		if text == "--p3-f02-human-capture": p3_f02_human_capture = true
		if text.begins_with("--p3-f02-log-name="): p3_f02_log_tag = _safe_tag(text.trim_prefix("--p3-f02-log-name="))
	super._parse_options()
	if p3_f02_replay_requested and OS.is_debug_build(): replay = true
	if p3_f02_light_replay and OS.is_debug_build(): replay = true
	if p3_f02_human_capture: replay = false
	if not OS.is_debug_build(): replay = false

func _log_name() -> String:
	if not p3_f02_log_tag.is_empty(): return p3_f02_log_tag
	if p3_f02_human_capture: return "p3-f02-human"
	if p3_f02_light_replay: return "p3-f02-light-replay"
	return "p3-f02-native" if not replay else "p3-f02-replay"

func _inject_tick_input(tick: int) -> void:
	# Canonical F02 routes: light is W5..19/J30/49/76; heavy is W5..19/J30/49/K76.
	if tick == 5: _schedule_key(tick, KEY_W, true)
	if tick == 20: _schedule_key(tick, KEY_W, false)
	for attack_tick in [30, 49]:
		if tick == attack_tick: _schedule_key(tick, KEY_J, true)
		if tick == attack_tick + 1: _schedule_key(tick, KEY_J, false)
	if tick == 76:
		_schedule_key(tick, KEY_J if p3_f02_light_replay else KEY_K, true)
	if tick == 77:
		_schedule_key(tick, KEY_J if p3_f02_light_replay else KEY_K, false)

func _update_readout(state: Dictionary) -> void:
	if dummy_receiver == null:
		_update_f10_state()
		readout.visible = overlay != null and overlay.visible
		readout.text = "ASH REQUIEM — P3-F02 HEAVY BRANCH LAB\nDUMMY 101 UNAVAILABLE\nSTEP %s   PHASE %s" % [
			String(state.get("action_id", "")), String(state.get("phase", "neutral"))]
		return
	super._update_readout(state)
	if readout != null:
		readout.visible = overlay != null and overlay.visible
		readout.text = readout.text.replace("P3-F01 LIGHT CHAIN LAB", "P3-F02 HEAVY BRANCH LAB")
		readout.text = readout.text.replace("J light chain", "J light chain   K heavy branch")
		var action_id := String(state.get("action_id", ""))
		var elapsed := float(state.get("elapsed_seconds", 0.0))
		if action_id == "light_follow" and elapsed >= 0.25 and elapsed < 0.35:
			readout.text += "\nK HEAVY WINDOW OPEN"
		if p3_dummy_mesh != null and dummy_receiver != null and dummy_receiver.is_feedback_held() and String(dummy_receiver.last_event.get("style_event", "")) == "heavy_finish_hit":
			p3_dummy_mesh.scale = Vector3.ONE * 1.25

func reset_p3_lab() -> void:
	if dummy_receiver != null:
		super.reset_p3_lab()
		return
	player.reset_player()
	player.motor.global_position = p3_spawn_position
	p3_input_schedule.clear()
	p3_last_pose = "neutral"
	p3_last_reaction_tick = 0
	if reaction_marker != null:
		reaction_marker.rotation = Vector3.ZERO

func _emit(row: Dictionary) -> void:
	# Preserve inherited P3-F01/P2 authority fields; add only F02-owned identity.
	var enriched := row.duplicate(true)
	var route := "human" if p3_f02_human_capture else ("light" if p3_f02_light_replay else ("heavy" if p3_f02_replay_requested else "native"))
	enriched["p3_f02_feature_id"] = "P3-F02"
	enriched["p3_f02_marker"] = P3_F02_LOG_PREFIX
	enriched["p3_f02_route"] = route
	if row.get("event") == "physics":
		enriched["p3_f02_overlay_visible"] = overlay != null and overlay.visible
		enriched["p3_f02_readout_visible"] = readout != null and readout.visible
	super._emit(enriched)

func _input(event: InputEvent) -> void:
	if p3_f02_human_capture and log_file != null and event is InputEventKey and not event.echo and event.physical_keycode in [KEY_J, KEY_K, KEY_W, KEY_R, KEY_F1]:
		_emit({"event": "input", "timestamp_usec": Time.get_ticks_usec(), "physics_tick": physics_tick, "collector_tick": player.collector.collector_tick if player != null and player.collector != null else -1, "elapsed": player.action_runner.snapshot().get("elapsed_seconds", 0.0) if player != null and player.action_runner != null else 0.0, "key": OS.get_keycode_string(event.physical_keycode), "pressed": event.pressed, "echo": event.echo, "overlay_visible": overlay != null and overlay.visible, "readout_visible": readout != null and readout.visible})
	super._input(event)
