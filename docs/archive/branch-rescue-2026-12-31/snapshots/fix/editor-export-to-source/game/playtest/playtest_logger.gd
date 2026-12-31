class_name PlaytestLogger
extends Node

# Writes one JSONL file per arena session to user://playtest_logs/.
# On Windows: %APPDATA%/Godot/app_userdata/ASH REQUIEM/playtest_logs/

const LOG_DIR := "user://playtest_logs"
const EXPORT_DIR := "docs/playtests"
const PRIVATE_FIELDS := ["path", "log_path", "actual_log_path", "user_path", "home", "username", "user_name", "computer_name"]
const AERIAL_EVENTS := [&"launcher", &"jump", &"follow_jump", &"slam_start", &"slam_land"]
## Source build only: exact Git HEAD checked once per game process, not a claim the working tree is clean.
static var _read_editor_revision := false
static var _editor_revision := ""
## Tests point this elsewhere so scripted sessions never fill the owner's real log folder.
static var log_dir := LOG_DIR
## Tests use a disposable checkout instead of writing to the real project.
static var export_checkout_override := ""
static var _serial := 0
const SAMPLE_INTERVAL := 1.0
## `move_blocked`: a move input held this many ticks while the motor covered less than MOVE_BLOCKED_MIN_M.
const MOVE_BLOCKED_TICKS := 60
const MOVE_BLOCKED_MIN_M := 0.15
const LOGGED_KEYS := {KEY_W: "W", KEY_A: "A", KEY_S: "S", KEY_D: "D", KEY_J: "J", KEY_K: "K", KEY_F: "F", KEY_L: "L", KEY_Q: "Q", KEY_TAB: "Tab", KEY_R: "R", KEY_ESCAPE: "Esc", KEY_F1: "F1", KEY_H: "H"}

var arena: Node
var log_path := ""
var export_error := ""
var _file: FileAccess
var _t0_usec := 0
var _tick := 0
var _sample_timer := 0.0
var _last_player_state := ""
var _last_decision_key := ""
var _last_wave := 0
var _last_paused := false
var _grunt_states: Dictionary = {}
var _blocked_ticks := 0
var _blocked_start := Vector3.ZERO
var _blocked_logged := false
var _grunt_hp: Dictionary = {}
var _stats := {
	"outcomes": {"hit": 0, "guard": 0, "perfect_guard": 0, "dodge": 0, "invulnerable": 0},
	"damage_taken": 0.0, "damage_dealt": 0.0, "hits_landed": 0,
	"player_deaths": 0, "player_falls": 0, "enemy_falls": 0, "max_issen_chain": 0, "kills": 0, "max_wave": 0,
	"actions_started": {}, "inputs_rejected": {}, "keys": 0, "actions_pressed": {},
	"hitches": 0, "worst_frame_ms": 0.0, "fps_min": 1000.0, "fps_sum": 0.0, "fps_samples": 0,
}

func _init(p_arena: Node = null) -> void:
	arena = p_arena
	name = "PlaytestLogger"
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	if get_viewport() != null:
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	DirAccess.make_dir_recursive_absolute(log_dir)
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	_serial += 1
	log_path = "%s/session_%s%s.jsonl" % [log_dir, stamp, "" if _serial == 1 else "_%d" % _serial]
	while FileAccess.file_exists(log_path):
		_serial += 1
		log_path = "%s/session_%s_%d.jsonl" % [log_dir, stamp, _serial]
	_file = FileAccess.open(log_path, FileAccess.WRITE)
	_t0_usec = Time.get_ticks_usec()
	var abs_path := ProjectSettings.globalize_path(log_path)
	print("PLAYTEST_LOG %s" % abs_path)
	var header := {"event": "session_start", "mode": "training" if arena != null and arena.get("training") else "play",
		"godot": Engine.get_version_info().get("string", ""), "os": OS.get_name(), "max_fps": Engine.max_fps,
		"physics_ticks": Engine.physics_ticks_per_second, "game_version": ProjectSettings.get_setting("application/config/version", "")}
	var revision := _source_revision()
	if not revision.is_empty():
		header["source_head"] = revision
	_write(header)
	if _file != null:
		_file.flush()

## Read HEAD locally when the editor runs from a Git checkout. No shell, credentials, or network.
static func _source_revision() -> String:
	if not OS.has_feature("editor_runtime"):
		return ""
	if not _read_editor_revision:
		_read_editor_revision = true
		_editor_revision = _git_head(ProjectSettings.globalize_path("res://"))
	return _editor_revision

static func _git_metadata_dir(project_dir: String) -> String:
	var git_dir := project_dir.path_join(".git")
	if FileAccess.file_exists(git_dir):
		var link := FileAccess.get_file_as_string(git_dir).strip_edges()
		if not link.begins_with("gitdir: "):
			return ""
		var destination := link.trim_prefix("gitdir: ")
		git_dir = destination if destination.is_absolute_path() else project_dir.path_join(destination)
	return git_dir if FileAccess.file_exists(git_dir.path_join("HEAD")) else ""

static func _git_head(project_dir: String) -> String:
	var git_dir := _git_metadata_dir(project_dir)
	if git_dir.is_empty():
		return ""
	var revision := FileAccess.get_file_as_string(git_dir.path_join("HEAD")).strip_edges()
	if not revision.begins_with("ref: "):
		return revision if _is_sha(revision) else ""
	var ref := revision.trim_prefix("ref: ")
	if not ref.begins_with("refs/") or ".." in ref or "\\" in ref:
		return ""
	var common_dir := git_dir
	if FileAccess.file_exists(git_dir.path_join("commondir")):
		var common := FileAccess.get_file_as_string(git_dir.path_join("commondir")).strip_edges()
		common_dir = common if common.is_absolute_path() else git_dir.path_join(common)
	var loose_ref := common_dir.path_join(ref)
	if FileAccess.file_exists(loose_ref):
		revision = FileAccess.get_file_as_string(loose_ref).strip_edges()
		return revision if _is_sha(revision) else ""
	var packed_refs := common_dir.path_join("packed-refs")
	if FileAccess.file_exists(packed_refs):
		for line in FileAccess.get_file_as_string(packed_refs).split("\n", false):
			var entry := line.strip_edges().split(" ", false, 1)
			if entry.size() == 2 and entry[1] == ref and _is_sha(entry[0]):
				return entry[0]
	return ""

static func _is_sha(value: String) -> bool:
	return value.length() in [40, 64] and value.is_valid_hex_number(false) and not value.begins_with("-") and not value.begins_with("+")

## Explicit Editor action: save a sanitized snapshot of just this session to the Git checkout.
## Passive logging stays in user:// and this does not stage, commit, push, or run a Git command.
func export_snapshot() -> String:
	export_error = ""
	if not OS.has_feature("editor_runtime"):
		return _export_failed("Export is only available when running from Godot Editor.")
	if _file == null or log_path.is_empty():
		return _export_failed("No current playtest log to export.")
	var checkout := ProjectSettings.globalize_path("res://") if export_checkout_override.is_empty() else export_checkout_override
	if _git_metadata_dir(checkout).is_empty():
		return _export_failed("Open the project from a Git checkout to export.")
	var export_dir := _make_repo_export_dir(checkout)
	if export_dir.is_empty():
		return _export_failed("Cannot write docs/playtests in this checkout.")
	_file.flush()
	var source := FileAccess.open(log_path, FileAccess.READ)
	if source == null:
		return _export_failed("Cannot read this session's raw log.")
	# The ignored temporary file keeps partial or malformed content out of Git Changes.
	var temp_path := export_dir.path_join(".session_%d_%d.tmp" % [OS.get_process_id(), Time.get_ticks_usec()])
	var target := FileAccess.open(temp_path, FileAccess.WRITE)
	if target == null:
		return _export_failed("Cannot write docs/playtests in this checkout.")
	var written := _write_sanitized_snapshot(source, target)
	target.flush()
	written = written and target.get_error() == OK
	target.close()
	if not written:
		DirAccess.remove_absolute(temp_path)
		return _export_failed("Log export failed; no snapshot was saved.")
	var export_path := _next_export_path(export_dir)
	if DirAccess.rename_absolute(temp_path, export_path) != OK:
		DirAccess.remove_absolute(temp_path)
		return _export_failed("Cannot save the snapshot in docs/playtests.")
	return export_path

func _export_failed(message: String) -> String:
	export_error = message
	return ""

static func _make_repo_export_dir(checkout: String) -> String:
	var repo := DirAccess.open(checkout)
	if repo == null or repo.is_link("docs"):
		return ""
	var docs_path := checkout.path_join("docs")
	if DirAccess.make_dir_recursive_absolute(docs_path) != OK:
		return ""
	var docs := DirAccess.open(docs_path)
	if docs == null or docs.is_link("playtests"):
		return ""
	var export_dir := checkout.path_join(EXPORT_DIR)
	return export_dir if DirAccess.make_dir_recursive_absolute(export_dir) == OK else ""

func _next_export_path(export_dir: String) -> String:
	var name := log_path.get_file()
	var directory := DirAccess.open(export_dir)
	var export_path := export_dir.path_join(name)
	var already_exported := 0
	while FileAccess.file_exists(export_path) or DirAccess.dir_exists_absolute(export_path) or (directory != null and directory.is_link(name)):
		already_exported += 1
		name = "%s_snapshot_%d.jsonl" % [log_path.get_file().get_basename(), already_exported]
		export_path = export_dir.path_join(name)
	return export_path

func _write_sanitized_snapshot(source: FileAccess, target: FileAccess) -> bool:
	var parser := JSON.new()
	while source.get_position() < source.get_length():
		if parser.parse(source.get_line()) != OK or not (parser.data is Dictionary):
			return false
		var event := parser.data as Dictionary
		# Share gameplay actions only, never physical key names or unbound key presses.
		if event.get("event", "") == "key":
			if String(event.get("action", "")).is_empty():
				continue
			event.erase("key")
		if not target.store_line(JSON.stringify(_safe_export_value(event))):
			return false
	var row := {"event": "session_snapshot", "tick": _tick, "t": snappedf(_t(), 0.001), "summary": _summary()}
	return target.store_line(JSON.stringify(_safe_export_value(row)))

## Keep only telemetry values; never leak a local/UNC path if a later diagnostic adds one.
static func _safe_export_value(value: Variant) -> Variant:
	if value is Dictionary:
		var row: Dictionary = {}
		for field: Variant in value:
			var key := str(field)
			if _safe_export_string(key) and key.to_lower() not in PRIVATE_FIELDS:
				row[key] = _safe_export_value(value[field])
		return row
	if value is Array:
		var items: Array = []
		for item: Variant in value:
			items.append(_safe_export_value(item))
		return items
	if value is String and not _safe_export_string(value):
		return "[local path omitted]"
	return value

static func _safe_export_string(value: String) -> bool:
	# Authored telemetry labels never need path separators.
	# Percentages and simple dotted ids are left intact; this also filters embedded drive/UNC paths.
	return "/" not in value and "\\" not in value

func bind_player(player: Node) -> void:
	if player.has_signal("aerial_event"):
		player.connect("aerial_event", _on_aerial_event.bind(player))
	if player.has_signal("landed"):
		player.connect("landed", _on_landed.bind(player))
	if player.has_signal("damaged"):
		player.connect("damaged", _on_player_damaged)
	if player.has_signal("died"):
		player.connect("died", _on_player_died)
	if player.has_signal("dodge_denied"):
		player.connect("dodge_denied", _on_dodge_denied)
	if player.has_signal("issen_performed"):
		player.connect("issen_performed", _on_issen)
	if player.has_signal("issen_chain"):
		player.connect("issen_chain", _on_issen_chain)
	if player.has_signal("weapon_log"):
		player.connect("weapon_log", _on_weapon_log)

func _on_aerial_event(kind: StringName, data: Dictionary, player: Node) -> void:
	if kind not in AERIAL_EVENTS:
		return
	var row := {"event": "aerial", "kind": String(kind), "weapon": _weapon_id(player)}
	match kind:
		&"jump": row["coyote"] = bool(data.get("coyote", false))
		&"slam_start": row["height_m"] = snappedf(float(data.get("height", 0.0)), 0.01)
		&"slam_land": row["hits"] = int(data.get("hits", 0))
		&"launcher": row["instance"] = int(data.get("instance", -1))
	_write(row)

func _on_landed(fall_speed: float, player: Node) -> void:
	_write({"event": "aerial", "kind": "landed", "weapon": _weapon_id(player), "fall_speed_mps": snappedf(fall_speed, 0.01)})

func _weapon_id(player: Node) -> String:
	return String(player.get_feedback_state().get("weapon_id", "")) if player.has_method("get_feedback_state") else ""

## weapon_switch{from,to,cancel,carry_step,player_state}, weapon_charge_release{weapon,level}, grapple{response,target}, loadout_set{slots}.
func _on_weapon_log(event: String, data: Dictionary) -> void:
	_stats.actions_started[event] = int(_stats.actions_started.get(event, 0)) + 1
	var row := data.duplicate()
	row["event"] = event
	_write(row)

func _on_dodge_denied(reason: String) -> void:
	var r := "dodge_" + reason
	_stats.inputs_rejected[r] = int(_stats.inputs_rejected.get(r, 0)) + 1
	_write({"event": "dodge_denied", "reason": reason})

func _on_issen_chain(count: int, kind: String, _target: Node) -> void:
	_stats.max_issen_chain = maxi(int(_stats.get("max_issen_chain", 0)), count)
	_write({"event": "issen_chain", "count": count, "kind": kind})

func _on_issen(kind: String, target: Node) -> void:
	var tid := -1
	var thp := -1.0
	if target != null and is_instance_valid(target):
		tid = int(target.get("stable_id")) if target.get("stable_id") != null else target.get_instance_id()
		var hr: Variant = target.get("hit_receiver")
		thp = float(target.get("health")) if target.get("health") != null else (float(hr.get("health")) if hr != null and hr.get("health") != null else -1.0)
	var k := "issen_" + kind
	_stats.actions_started[k] = int(_stats.actions_started.get(k, 0)) + 1
	var tkind := "none"
	if target != null and is_instance_valid(target):
		var scr: Script = target.get_script()
		tkind = String(scr.get_global_name()) if scr != null else target.get_class()
	_write({"event": "issen", "kind": kind, "target": tid, "target_hp": thp, "target_kind": tkind})

## Out-of-bounds recovery: who ("player"/"enemy"), where it fell, where the player was put back.
func log_fall(who: String, from: Vector3, to: Vector3) -> void:
	_stats["%s_falls" % who] = int(_stats.get("%s_falls" % who, 0)) + 1
	_write({"event": "player_fell" if who == "player" else "enemy_fell",
		"from": [snappedf(from.x, 0.01), snappedf(from.y, 0.01), snappedf(from.z, 0.01)],
		"to": [snappedf(to.x, 0.01), snappedf(to.y, 0.01), snappedf(to.z, 0.01)]})

func _t() -> float:
	return float(Time.get_ticks_usec() - _t0_usec) / 1000000.0

func _write(row: Dictionary) -> void:
	if _file == null:
		return
	row["t"] = snappedf(_t(), 0.001)
	row["tick"] = _tick
	_file.store_line(JSON.stringify(row))

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or event.echo:
		return
	var action := ""
	# Prefer the actions the game actually uses (InputSettings list) over legacy ones sharing a key.
	for a in InputSettings.ACTIONS:
		if InputMap.has_action(a[0]) and InputMap.event_is_action(event, a[0], false):
			action = String(a[0])
			break
	if action == "":
		for item in InputMap.get_actions():
			if not String(item).begins_with("ui_") and InputMap.event_is_action(event, item, false):
				action = String(item)
				break
	if action == "" and not LOGGED_KEYS.has(event.physical_keycode):
		return
	_write({"event": "key", "key": OS.get_keycode_string(event.physical_keycode), "action": action,
		"down": event.pressed, "player_state": _player_state()})
	if event.pressed:
		_stats.keys += 1
		if action != "":
			_stats.actions_pressed[action] = int(_stats.actions_pressed.get(action, 0)) + 1

func _process(delta: float) -> void:
	if delta > 0.05 and _t() > 1.0:
		_stats.hitches += 1
		_stats.worst_frame_ms = maxf(_stats.worst_frame_ms, delta * 1000.0)
		_write({"event": "hitch", "frame_ms": snappedf(delta * 1000.0, 0.1), "player_state": _player_state(),
			"live_grunts": (arena.get("grunts") as Array).size() if arena != null else 0, "kills": int(arena.get("kills")) if arena != null else 0})
	var paused := get_tree().paused
	if paused != _last_paused:
		_last_paused = paused
		_write({"event": "pause" if paused else "resume"})

func _physics_process(delta: float) -> void:
	_tick += 1
	if arena == null:
		return
	var player: Node = arena.get("player")
	var wave := int(arena.get("wave"))
	if wave != _last_wave:
		_last_wave = wave
		_stats.max_wave = maxi(_stats.max_wave, wave)
		_write({"event": "wave_start", "wave": wave})
	if player != null and is_instance_valid(player):
		_poll_player(player)
		_watch_move_blocked(player)
	_poll_grunts()
	_sample_timer += delta
	if _sample_timer >= SAMPLE_INTERVAL:
		_sample_timer = 0.0
		_sample(player)

func _player_state() -> String:
	var player: Node = arena.get("player") if arena != null else null
	if player != null and is_instance_valid(player) and player.has_method("get_state_label"):
		return player.get_state_label()
	return ""

func _poll_player(player: Node) -> void:
	var state := _player_state()
	if state != _last_player_state:
		_write({"event": "player_state", "from": _last_player_state, "to": state})
		if state.begins_with("attack:"):
			var id := state.trim_prefix("attack:")
			_stats.actions_started[id] = int(_stats.actions_started.get(id, 0)) + 1
		_last_player_state = state
	var runner: Variant = player.get("action_runner")
	if runner != null:
		var d: Dictionary = runner.last_decision
		var key := "%s|%s|%s|%s" % [d.get("action", ""), d.get("decision", ""), d.get("reason", ""), d.get("sequence", -1)]
		if key != _last_decision_key:
			_last_decision_key = key
			var decision := String(d.get("decision", ""))
			if decision in ["start", "queue", "cancel", "reject", "drop"]:
				_write({"event": "input_decision", "input": String(d.get("action", "")), "decision": decision,
					"reason": String(d.get("reason", "")), "current_action": String(runner.current_action_id),
					"elapsed": snappedf(float(runner.elapsed_ticks) / 60.0, 0.001)})
				if decision in ["reject", "drop"]:
					var r := String(d.get("reason", ""))
					_stats.inputs_rejected[r] = int(_stats.inputs_rejected.get(r, 0)) + 1

## Logs `move_blocked` once per episode: move input held >= 1 s but the motor barely moved. Carries what is needed to
## tell an input problem (held actions, direction) from a gameplay state (state, lock) from a collision (collider).
func _watch_move_blocked(player: Node) -> void:
	var collector: Node = player.get("collector")
	var motor := player.get_node_or_null("Motor") as CharacterBody3D
	if collector == null or motor == null or get_tree().paused or bool(collector.get("input_gated")) or collector.get_direction().length() < 0.5:
		_blocked_ticks = 0
		_blocked_logged = false
		return
	var here := motor.global_position
	if _blocked_ticks == 0 or Vector2(here.x - _blocked_start.x, here.z - _blocked_start.z).length() >= MOVE_BLOCKED_MIN_M:
		_blocked_ticks = 1
		_blocked_start = here
		_blocked_logged = false
		return
	_blocked_ticks += 1
	if _blocked_ticks < MOVE_BLOCKED_TICKS or _blocked_logged:
		return
	_blocked_logged = true
	_stats["move_blocked"] = int(_stats.get("move_blocked", 0)) + 1
	var collider := {}
	if motor.get_slide_collision_count() > 0:
		var hit := motor.get_slide_collision(0)
		var body := hit.get_collider() as Object
		if body != null:
			collider = {"name": String((body as Node).name) if body is Node else str(body), "class": body.get_class(), "layer": int(body.get("collision_layer")) if body.get("collision_layer") != null else -1, "normal": _v(hit.get_normal())}
	var selector: Variant = arena.get("selector")
	var feedback: Dictionary = player.get_feedback_state() if player.has_method("get_feedback_state") else {}
	var nearest := -1.0
	for g in arena.get("grunts"):
		if is_instance_valid(g) and g is Node3D:
			var d := (g as Node3D).global_position.distance_to(here)
			nearest = d if nearest < 0.0 else minf(nearest, d)
	_write({"event": "move_blocked", "ticks": _blocked_ticks, "player_state": _player_state(),
		"locked_id": int(selector.get_locked_id()) if selector != null and selector.has_method("get_locked_id") else 0,
		"held": collector.get_held_actions() if collector.has_method("get_held_actions") else [],
		"direction": [snappedf(collector.get_direction().x, 0.01), snappedf(collector.get_direction().y, 0.01)],
		"velocity": _v(motor.velocity), "pos": _v(here), "on_floor": motor.is_on_floor(), "collider": collider,
		"motor_reason": String(motor.get("last_step_reason")), "committed": bool(feedback.get("committed", false)),
		"airborne": bool(feedback.get("airborne", false)), "nearest_enemy_m": snappedf(nearest, 0.01),
		"hp": player.get("health")})

func _poll_grunts() -> void:
	for g in arena.get("grunts"):
		if not is_instance_valid(g):
			continue
		var id := int(g.get("stable_id"))
		if not _grunt_states.has(id):
			_write({"event": "grunt_spawn", "id": id, "pos": _v(g.global_position)})
		var state: String = String(g.get_state_label()) if g.has_method("get_state_label") else ""
		if _grunt_states.get(id, "") != state:
			var row := {"event": "grunt_state", "id": id, "from": _grunt_states.get(id, ""), "to": state}
			if state in ["recovery", "stagger"]:
				row["attack_result"] = String(g.get("last_attack_result"))
			_write(row)
			_grunt_states[id] = state
		var receiver: Node = g.get_node_or_null("HitReceiver")
		if receiver != null:
			var hp := float(receiver.health)
			var prev := float(_grunt_hp.get(id, hp))
			if hp < prev:
				var ev: Dictionary = receiver.last_event
				_stats.damage_dealt += prev - hp
				_stats.hits_landed += 1
				_write({"event": "hit_dealt", "grunt": id, "damage": snappedf(prev - hp, 0.01), "hp_after": snappedf(hp, 0.01),
					"move": String(ev.get("style_event", "")), "player_action": _player_state()})
				if hp <= 0.0:
					_stats.kills += 1
					_write({"event": "grunt_killed", "id": id})
			_grunt_hp[id] = hp

func _sample(player: Node) -> void:
	var fps := Engine.get_frames_per_second()
	_stats.fps_min = minf(_stats.fps_min, fps)
	_stats.fps_sum += fps
	_stats.fps_samples += 1
	var row := {"event": "sample", "fps": fps, "wave": int(arena.get("wave")), "live_grunts": (arena.get("grunts") as Array).size(),
		"kills": int(arena.get("kills")),
		# Perf telemetry: script vs physics vs GPU time tells game cost from machine throttling.
		"proc_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
		"phys_ms": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.01),
		"gpu_ms": snappedf(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), 0.01) if get_viewport() != null else 0.0,
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"draws": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"time_scale": Engine.time_scale}
	if player != null and is_instance_valid(player):
		row["hp"] = player.get("health")
		row["state"] = _player_state()
		var motor := player.get_node_or_null("Motor") as Node3D
		if motor != null:
			row["pos"] = _v(motor.global_position)
	_write(row)
	if _file != null:
		_file.flush()

func _on_player_damaged(result: Dictionary) -> void:
	var outcome := String(result.get("outcome", ""))
	if _stats.outcomes.has(outcome):
		_stats.outcomes[outcome] += 1
	_stats.damage_taken += float(result.get("damage", 0.0))
	_write({"event": "player_damaged", "outcome": outcome, "damage": result.get("damage", 0.0),
		"hp_after": result.get("health", 0.0), "attacker": result.get("attacker_id", 0), "attack": result.get("attack", ""),
		"unblockable": result.get("unblockable", false), "state_before": _last_player_state})
	if String(result.get("outcome", "")) == "hit":
		var by: Dictionary = _stats.get("damage_by_attack", {})
		var k := String(result.get("attack", "?"))
		by[k] = float(by.get(k, 0.0)) + float(result.get("damage", 0.0))
		_stats["damage_by_attack"] = by

func _on_player_died() -> void:
	_stats.player_deaths += 1
	_write({"event": "player_died", "wave": int(arena.get("wave")), "kills": int(arena.get("kills"))})

func _exit_tree() -> void:
	if _file == null:
		return
	_write({"event": "session_end", "summary": _summary()})
	_file.flush()
	_file.close()
	_file = null

func _summary() -> Dictionary:
	var summary := _stats.duplicate(true)
	summary["fps_avg"] = snappedf(_stats.fps_sum / maxf(_stats.fps_samples, 1), 0.1)
	summary.erase("fps_sum")
	summary["duration_s"] = snappedf(_t(), 0.1)
	return summary

static func _v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
