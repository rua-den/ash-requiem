class_name PlaytestLogger
extends Node

# Writes one JSONL file per arena session to user://playtest_logs/.
# On Windows: %APPDATA%/Godot/app_userdata/ASH REQUIEM/playtest_logs/

const LOG_DIR := "user://playtest_logs"
## Private session files kept in the log folder, the new one included; older ones are deleted. The Git-visible
## copies under docs/playtests are never removed by the game.
const KEEP_LOGS := 50
const REPO_LOG_DIR := "docs/playtests"
## Rows are buffered and written in one batch this often (and at once for FLUSH_EVENTS), so an abrupt kill loses
## at most about this much. The repo file is reopened to verify growth only for VERIFY_EVENTS.
const FLUSH_INTERVAL_MS := 1000
## Campaign progression rows are rare and mark saved state, so they are written at once too.
const FLUSH_EVENTS := ["session_start", "session_end", "pause", "player_died", "run_end",
	"interact", "group_start", "group_clear", "group_retreat", "checkpoint"]
const VERIFY_EVENTS := ["session_start", "session_end", "pause", "run_end"]
## At most one `absorb_refused` row per reason in this many ticks; the rest are counted in `suppressed`.
const REFUSAL_REPEAT_TICKS := 60
## Ticks to wait for the settlement to report its rewards before `run_end` is written without them.
const RUN_END_WAIT_TICKS := 30
const PIPELINE_MONITORS := {"canvas": Performance.PIPELINE_COMPILATIONS_CANVAS, "mesh": Performance.PIPELINE_COMPILATIONS_MESH,
	"surface": Performance.PIPELINE_COMPILATIONS_SURFACE, "draw": Performance.PIPELINE_COMPILATIONS_DRAW,
	"specialization": Performance.PIPELINE_COMPILATIONS_SPECIALIZATION}
## Only authored gameplay telemetry is eligible for a Git-visible file.
const REPO_EVENTS := [
	"session_start", "session_end", "key", "aerial", "hitch", "pause", "resume", "wave_start",
	"player_state", "input_decision", "move_blocked", "grunt_spawn", "grunt_state", "hit_dealt",
	"grunt_killed", "grunt_self_burst", "sample", "player_damaged", "player_died", "player_fell", "enemy_fell",
	"dodge_denied", "issen_refused", "issen_chain", "issen", "target_lock", "loadout_set", "grapple", "counter",
	"weapon_switch", "weapon_charge_release", "skill", "skill_answer", "ultimate", "skill_denied", "ultimate_denied",
	"model_load", "interact", "group_start", "group_clear", "group_retreat",
	"checkpoint", "corruption", "absorb_start", "absorb_lost", "soul_absorbed", "style_rank", "wave_clear",
	"soul_dropped", "soul_expired", "absorb_refused", "run_end",
]
const PRIVATE_FIELDS := ["path", "log_path", "actual_log_path", "user_path", "home", "username", "user_name", "computer_name",
	"key", "physical_keycode", "keycode", "unicode", "device_name", "hardware_id"]
const AERIAL_EVENTS := [&"launcher", &"jump", &"follow_jump", &"slam_start", &"slam_land"]
## Source build only: exact Git HEAD checked once per game process, not a claim the working tree is clean.
static var _read_editor_revision := false
static var _editor_revision := ""
## Tests point this elsewhere so scripted sessions never fill the owner's real log folder.
static var log_dir := LOG_DIR
## Only explicit test fixtures may opt in while headless or running a script.
static var repo_checkout_fixture := ""
static var _serial := 0
## Model loads that finish before a logger exists (menu previews) wait here; the live logger writes them.
static var _pending_loads: Array[Dictionary] = []
static var _live: PlaytestLogger = null
const SAMPLE_INTERVAL := 1.0
const PERF_RENDERER_METHODS := ["forward_plus", "mobile", "gl_compatibility"]
const PERF_RENDERER_DRIVERS := ["vulkan", "d3d12", "metal", "opengl3", "opengl3_es", "opengl3_angle"]
const PERF_SCALING_MODES := {
	Viewport.SCALING_3D_MODE_BILINEAR: "bilinear", Viewport.SCALING_3D_MODE_FSR: "fsr1",
	Viewport.SCALING_3D_MODE_FSR2: "fsr2", Viewport.SCALING_3D_MODE_METALFX_SPATIAL: "metalfx_spatial",
	Viewport.SCALING_3D_MODE_METALFX_TEMPORAL: "metalfx_temporal", Viewport.SCALING_3D_MODE_NEAREST: "nearest",
}
## `move_blocked`: a move input held this many ticks while the motor covered less than MOVE_BLOCKED_MIN_M.
const MOVE_BLOCKED_TICKS := 60
const MOVE_BLOCKED_MIN_M := 0.15
const LOGGED_KEYS := {KEY_W: "W", KEY_A: "A", KEY_S: "S", KEY_D: "D", KEY_J: "J", KEY_K: "K", KEY_F: "F", KEY_L: "L", KEY_Q: "Q", KEY_TAB: "Tab", KEY_R: "R", KEY_ESCAPE: "Esc", KEY_F1: "F1", KEY_H: "H"}

var arena: Node
var log_path := ""
var repo_log_path := ""
var repo_log_error := ""
var _file: FileAccess
var _repo_file: FileAccess
var _repo_absolute := ""
var _repo_expected_bytes := 0
var _repo_pending := PackedByteArray()
var _flush_at_ms := 0
## Time this logger itself spent: the current frame window and the one before (Godot's delta lags one frame).
var _busy_depth := 0
var _busy_start := 0
var _busy_usec := 0
var _prev_busy_usec := 0
var _frame_ticks := 0
var _prev_frame_ticks := 0
var _pipelines: Dictionary = {}
var _refusals: Dictionary = {}
var _peak_points := 0.0
var _peak_rank_index := 0
var _peak_rank := "D"
var _finished_tick := -1
var _run_ended := false
var _t0_usec := 0
var _tick := 0
var _sample_timer := 0.0
var _last_perf_config: Dictionary = {}
var _last_player_state := ""
var _last_decision_key := ""
var _last_wave := 0
var _last_paused := false
var _grunt_states: Dictionary = {}
var _blocked_ticks := 0
var _blocked_start := Vector3.ZERO
var _blocked_logged := false
var _grunt_hp: Dictionary = {}
var _last_rank_index := 0
var _last_rank := "D"
var _wave_open := false
var _wave_started_s := 0.0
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
	_rotate(log_path.get_file())
	_t0_usec = Time.get_ticks_usec()
	if wants_repo_log():
		_begin_repo_log(stamp)
	print("PLAYTEST_LOG %s" % log_path) # user:// only: an absolute path can name the account
	var mode := "training" if arena != null and arena.get("training") else "play"
	if PlaytestSession.is_campaign():
		mode = "campaign"
	var header := {"event": "session_start", "mode": mode, "session_kind": _session_kind(),
		"godot": Engine.get_version_info().get("string", ""), "os": OS.get_name(), "max_fps": Engine.max_fps,
		"physics_ticks": Engine.physics_ticks_per_second, "game_version": ProjectSettings.get_setting("application/config/version", ""),
		"difficulty": String(AshDifficulty.current().id)}
	# Campaign maps: 1-2 are Veyr's, 3-4 the Garden's.
	if PlaytestSession.is_campaign() and arena != null:
		header["chapter"] = String(CampaignBook.chapter)
		header["map"] = int(arena.get("campaign_stage"))
	var fighter := CharacterRegistry.resolve_id(CharacterRegistry.selected())
	var def := CharacterRegistry.get_def(fighter)
	if def != null:
		header["character"] = String(def.id)
		var skin := VeyrChapter.skin() if PlaytestSession.is_campaign() and fighter == VeyrChapter.FIGHTER_ID else SkinRegistry.resolve(def)
		if skin != null:
			header["skin"] = String(skin.id)
	var revision := _source_revision()
	if not revision.is_empty():
		header["source_head"] = revision
	_pipelines = _pipeline_counts()
	_write(header)
	_live = self
	for pending in _pending_loads:
		_write(pending)
	_pending_loads.clear()
	flush_now()
	if _repo_file != null:
		print("PLAYTEST_REPO_LOG %s" % repo_log_path)

## The names start with the date and time, so name order is age order.
static func _rotate(current: String) -> void:
	var sessions: Array[String] = []
	for file_name: String in DirAccess.get_files_at(log_dir):
		if file_name != current and file_name.begins_with("session_") and file_name.ends_with(".jsonl"):
			sessions.append(file_name)
	sessions.sort()
	for index: int in maxi(0, sessions.size() - (KEEP_LOGS - 1)):
		DirAccess.remove_absolute(log_dir.path_join(sessions[index]))

## Mode alone cannot tell The Lab from Endless (both log mode "play"), nor Tutorial from Training.
static func _session_kind() -> String:
	if PlaytestSession.is_campaign():
		return "campaign"
	if PlaytestSession.tutorial:
		return "tutorial"
	if PlaytestSession.is_lab():
		return "combat_lab"
	if PlaytestSession.is_training():
		return "training"
	return "endless" if PlaytestSession.endless else "lab"

## Presentation code reports a synchronous asset load so hitches can be matched to it. `ms` is wall time of the load.
static func note_model_load(model_id: String, ms: float) -> void:
	var row := {"event": "model_load", "model": model_id, "load_ms": snappedf(ms, 0.1)}
	if _live != null and is_instance_valid(_live):
		_live._write(row)
	elif _pending_loads.size() < 16:
		_pending_loads.append(row)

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

## F5/F6 run the project on the editor binary; exported games and ordinary scripted/headless tests do not write the repo.
static func wants_repo_log() -> bool:
	return OS.has_feature("editor_runtime") and (not UserConfig.in_test_mode() or not repo_checkout_fixture.is_empty())

func _begin_repo_log(stamp: String) -> void:
	var checkout := repo_checkout_fixture if UserConfig.in_test_mode() else ProjectSettings.globalize_path("res://")
	if _git_metadata_dir(checkout).is_empty():
		_stop_repo_log("Open the project from a Git checkout for automatic logs.")
		return
	var folder := _make_repo_log_dir(checkout)
	var directory := DirAccess.open(folder) if not folder.is_empty() else null
	if directory == null:
		_stop_repo_log("Cannot write docs/playtests in this checkout.")
		return
	# Random suffix avoids collisions across restarted or concurrent Editor processes without touching combat RNG.
	var nonce_source := Crypto.new()
	for _attempt in 4:
		var nonce := nonce_source.generate_random_bytes(8).hex_encode()
		if nonce.is_empty():
			break
		var filename := "session_%s_%s.jsonl" % [stamp, nonce]
		var path := folder.path_join(filename)
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path) or directory.is_link(filename):
			continue
		_repo_file = FileAccess.open(path, FileAccess.WRITE)
		if _repo_file != null:
			_repo_absolute = path
			repo_log_path = REPO_LOG_DIR.path_join(filename)
			return
		break
	_stop_repo_log("Cannot create a new file in docs/playtests.")

func _stop_repo_log(message: String) -> void:
	if _repo_file != null:
		_repo_file.close()
		_repo_file = null
	if repo_log_error.is_empty():
		repo_log_error = message
		push_warning("Playtest repository log: " + message + " Private AppData logging is separate.")

## Godot's flush() has no success result. Check bytes visible to an independent reader,
## not the writer's buffered position. Do this periodically, not with a second open per event.
func _verify_repo_growth() -> void:
	var reader := FileAccess.open(_repo_absolute, FileAccess.READ)
	var visible_bytes := reader.get_length() if reader != null else -1
	if reader != null:
		reader.close()
	if visible_bytes != _repo_expected_bytes:
		_stop_repo_log("Recording could not be verified in docs/playtests; check the private raw log.")

## Writes the buffered rows of both sinks to disk. `verify` also re-reads the repo file's size.
func flush_now(verify: bool = true) -> void:
	_busy_begin()
	_flush_at_ms = Time.get_ticks_msec() + FLUSH_INTERVAL_MS
	if _file != null:
		_file.flush()
	if _repo_file != null and not _repo_pending.is_empty():
		var stored := _repo_file.store_buffer(_repo_pending)
		_repo_expected_bytes += _repo_pending.size()
		_repo_pending.clear()
		_repo_file.flush()
		if not stored or _repo_file.get_error() != OK:
			_stop_repo_log("Writing stopped in docs/playtests; check the private raw log.")
	if verify and _repo_file != null:
		_verify_repo_growth()
	_busy_end()

func _busy_begin() -> void:
	if _busy_depth == 0:
		_busy_start = Time.get_ticks_usec()
	_busy_depth += 1

func _busy_end() -> void:
	_busy_depth -= 1
	if _busy_depth == 0:
		_busy_usec += Time.get_ticks_usec() - _busy_start

static func _make_repo_log_dir(checkout: String) -> String:
	var repo := DirAccess.open(checkout)
	if repo == null or repo.is_link("docs"):
		return ""
	var docs_path := checkout.path_join("docs")
	if DirAccess.make_dir_recursive_absolute(docs_path) != OK:
		return ""
	var docs := DirAccess.open(docs_path)
	if docs == null or docs.is_link("playtests"):
		return ""
	var folder := checkout.path_join(REPO_LOG_DIR)
	return folder if DirAccess.make_dir_recursive_absolute(folder) == OK else ""

## Keep only telemetry values; never leak a local/UNC path if a later diagnostic adds one.
static func _safe_export_value(value: Variant, depth: int = 0) -> Variant:
	if depth >= 12:
		return null
	if value is Dictionary:
		var row: Dictionary = {}
		for field: Variant in value:
			if not (field is String or field is StringName):
				continue
			var key := str(field)
			if _safe_export_string(key) and key.to_lower() not in PRIVATE_FIELDS:
				row[key] = _safe_export_value(value[field], depth + 1)
		return row
	if value is Array or value is PackedStringArray:
		var items: Array = []
		for item: Variant in value:
			items.append(_safe_export_value(item, depth + 1))
		return items
	if value is String or value is StringName or value is NodePath:
		var text := str(value)
		return text if _safe_export_string(text) else "[local path omitted]"
	# Unlike a snapshot re-parsed from JSON, live rows can contain arbitrary Variant objects.
	# Only the simple public telemetry primitives above may enter this sink.
	return value if value is bool or value is int or value is float else null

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
	if player.has_signal("skill_denied"):
		player.connect("skill_denied", _on_skill_denied.bind(player))
	if player.has_signal("ultimate_denied"):
		player.connect("ultimate_denied", _on_ultimate_denied)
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
	if reason == "issen_rhythm":
		# The dodge still happens: only the True Issen was refused (at most one cue per 90 ticks).
		_write({"event": "issen_refused", "reason": reason})
		return
	var r := "dodge_" + reason
	_stats.inputs_rejected[r] = int(_stats.inputs_rejected.get(r, 0)) + 1
	_write({"event": "dodge_denied", "reason": reason})

## The existing press path emits only locked/cooldown edges; do not infer denials from a held or discarded input.
func _on_skill_denied(index: int, reason: String, player: Node) -> void:
	if index not in [0, 1] or reason not in ["locked", "cooldown"]:
		return
	var key := "skill_" + reason
	_stats.inputs_rejected[key] = int(_stats.inputs_rejected.get(key, 0)) + 1
	_write({"event": "skill_denied", "weapon": _weapon_id(player), "slot": index, "reason": reason})

## This signal is only emitted when an Ultimate press reaches a meter that is not full.
func _on_ultimate_denied() -> void:
	var key := "ultimate_not_full"
	_stats.inputs_rejected[key] = int(_stats.inputs_rejected.get(key, 0)) + 1
	_write({"event": "ultimate_denied", "reason": "not_full"})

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

## The arena removes defeated enemies from the live roster before the next HP poll.
func log_enemy_killed(stable_id: int) -> void:
	_stats.kills += 1
	_write({"event": "grunt_killed", "id": stable_id})

## Campaign progression. Only the campaign route calls these, so Lab logs never carry them.
## `outcome` is "ok", "refused" or "save_failed".
func log_interaction(id: String, outcome: String, pos: Vector3) -> void:
	_write({"event": "interact", "id": id, "outcome": outcome, "pos": _v(pos)})

## `event` is "group_start", "group_clear" or "group_retreat".
func log_group(event: String, group: String, reverse: bool) -> void:
	_write({"event": event, "group": group, "reverse": reverse})

func log_checkpoint(id: String) -> void:
	_write({"event": "checkpoint", "id": id})

## A real campaign arena reports its applied level; do not read the save (a new run may have reset it).
func log_corruption(level: int, reason: String) -> void:
	if reason in ["arena_start", "death", "chapter_win"]:
		_write({"event": "corruption", "level": level, "reason": reason})

## Out-of-bounds recovery: who ("player"/"enemy"), where it fell, where the player was put back.
func log_fall(who: String, from: Vector3, to: Vector3) -> void:
	_stats["%s_falls" % who] = int(_stats.get("%s_falls" % who, 0)) + 1
	_write({"event": "player_fell" if who == "player" else "enemy_fell",
		"from": [snappedf(from.x, 0.01), snappedf(from.y, 0.01), snappedf(from.z, 0.01)],
		"to": [snappedf(to.x, 0.01), snappedf(to.y, 0.01), snappedf(to.z, 0.01)]})

func _t() -> float:
	return float(Time.get_ticks_usec() - _t0_usec) / 1000000.0

func _write(row: Dictionary) -> void:
	if _file == null and _repo_file == null:
		return
	_busy_begin()
	_append_row(row)
	var event := String(row.get("event", ""))
	if event in FLUSH_EVENTS or Time.get_ticks_msec() >= _flush_at_ms:
		flush_now(event in VERIFY_EVENTS)
	_busy_end()

func _append_row(row: Dictionary) -> void:
	row["t"] = snappedf(_t(), 0.001)
	row["tick"] = _tick
	if _file != null:
		_file.store_line(JSON.stringify(row))
	if _repo_file == null:
		return
	var event := String(row.get("event", ""))
	if event not in REPO_EVENTS or (event == "key" and String(row.get("action", "")).is_empty()):
		return
	_repo_pending.append_array((JSON.stringify(_safe_export_value(row)) + "\n").to_utf8_buffer())

## Editor Stop takes focus from the game first and then kills it, so write what is buffered right away.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		flush_now(false)

func _input(event: InputEvent) -> void:
	_busy_begin()
	_log_key(event)
	_busy_end()

func _log_key(event: InputEvent) -> void:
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
	_busy_begin()
	if delta > 0.05 and _t() > 1.0:
		_log_hitch(delta)
	var paused := get_tree().paused
	if paused != _last_paused:
		_last_paused = paused
		_write({"event": "pause" if paused else "resume"})
	if Time.get_ticks_msec() >= _flush_at_ms:
		flush_now(false)
	_busy_end()
	_prev_busy_usec = _busy_usec
	_busy_usec = 0
	_prev_frame_ticks = _frame_ticks
	_frame_ticks = 0

func _log_hitch(delta: float) -> void:
	_stats.hitches += 1
	_stats.worst_frame_ms = maxf(_stats.worst_frame_ms, delta * 1000.0)
	var row := {"event": "hitch", "frame_ms": snappedf(delta * 1000.0, 0.1), "player_state": _player_state(),
		"live_grunts": (arena.get("grunts") as Array).size() if arena != null else 0, "kills": int(arena.get("kills")) if arena != null else 0,
		"spark_pool_misses": AshHitSpark.pool_misses,
		"physics_ticks": _frame_ticks, "prev_physics_ticks": _prev_frame_ticks,
		"logger_ms": snappedf(float(_prev_busy_usec + _busy_usec + Time.get_ticks_usec() - _busy_start) / 1000.0, 0.01),
		"proc_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
		"phys_ms": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.01),
		"draws": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))}
	_add_pipelines(row)
	_write(row)

static func _pipeline_counts() -> Dictionary:
	var counts: Dictionary = {}
	for key: String in PIPELINE_MONITORS:
		counts[key] = int(Performance.get_monitor(PIPELINE_MONITORS[key]))
	return counts

## `pipelines_new`: shader pipelines compiled since the previous sample or hitch row (at most about 1 s).
func _add_pipelines(row: Dictionary) -> void:
	var counts := _pipeline_counts()
	var fresh: Dictionary = {}
	for key: String in counts:
		fresh[key] = counts[key] - int(_pipelines.get(key, 0))
	_pipelines = counts
	row["pipelines_new"] = fresh

func _physics_process(delta: float) -> void:
	_busy_begin()
	_tick += 1
	_frame_ticks += 1
	if arena != null:
		_poll_arena(delta)
	_busy_end()

func _poll_arena(delta: float) -> void:
	var player: Node = arena.get("player")
	var wave := int(arena.get("wave"))
	if wave != _last_wave:
		_last_wave = wave
		_stats.max_wave = maxi(_stats.max_wave, wave)
		_write({"event": "wave_start", "wave": wave})
		_wave_open = true
		_wave_started_s = _sim_seconds()
	_watch_run(player)
	if player != null and is_instance_valid(player):
		_poll_player(player)
		_watch_move_blocked(player)
	_poll_grunts()
	_watch_run_end()
	_sample_timer += delta
	if _sample_timer >= SAMPLE_INTERVAL:
		_sample_timer = 0.0
		_sample(player)

## `run_end` waits a few ticks after the run finishes so the settlement's rewards are in the summary.
func _watch_run_end() -> void:
	var meter: Variant = arena.get("style_meter")
	if meter != null:
		_peak_points = maxf(_peak_points, meter.points)
		if meter.rank_index > _peak_rank_index:
			_peak_rank_index = meter.rank_index
			_peak_rank = meter.rank_name()
	if _run_ended or arena.get("finished") != true:
		return
	if _finished_tick < 0:
		_finished_tick = _tick
	var summary: Variant = arena.get("_last_summary")
	var settled: bool = summary is Dictionary and (summary.has("economy") or summary.has("progression_save_failed"))
	if settled or _tick - _finished_tick >= RUN_END_WAIT_TICKS:
		_log_run_end()

## Once per session. A run left before it finished has result "unfinished", except a chapter's first map left
## through its exit (Veyr's map 1, the Garden's map 3):
## that scene change builds no summary, so the route's crossing flag tells it apart from a quit: "map_cleared".
func _log_run_end() -> void:
	var meter: Variant = arena.get("style_meter") if arena != null else null
	if _run_ended or meter == null:
		return
	_run_ended = true
	var stats: Variant = arena.get("stats")
	var summary: Variant = arena.get("_last_summary")
	var result: Dictionary = summary if summary is Dictionary else {}
	# The run stats see every style event; the per-tick poll can miss a rank that a hit took away the same tick.
	if stats != null and stats.best_rank_index > _peak_rank_index:
		_peak_rank_index = stats.best_rank_index
		_peak_rank = stats.best_rank
	var route: Variant = arena.get("_campaign_route")
	var crossed: bool = route != null and arena.get("campaign_stage") in [1, 3] and route.crossing()
	var row := {"event": "run_end", "result": result.get("outcome", "map_cleared" if crossed else "unfinished"), "rank": meter.rank_name(),
		"points": snappedf(meter.points, 0.1), "peak_rank": _peak_rank, "peak_points": snappedf(_peak_points, 0.1),
		"best_combo": meter.best_combo, "kills": int(arena.get("kills")), "seconds": snappedf(_sim_seconds(), 0.01)}
	if result.has("economy"):
		row["rewards"] = result["economy"]
	_write(row)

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

## Connects the run's own signals (the souls and the encounter are built after the logger) and reports the
## values that have no signal: style rank changes and, without an encounter runner, an emptied wave.
func _watch_run(player: Node) -> void:
	var souls: Variant = arena.get("souls")
	if souls != null and not souls.absorbed.is_connected(_on_souls_absorbed):
		souls.absorb_started.connect(_on_absorb_started)
		souls.absorbed.connect(_on_souls_absorbed)
		souls.absorb_lost.connect(_on_absorb_lost)
		souls.soul_dropped.connect(_on_soul_dropped)
		souls.soul_expired.connect(_on_soul_expired)
		souls.absorb_refused.connect(_on_absorb_refused)
	var runner: Variant = arena.get("runner")
	if runner != null and not runner.wave_cleared.is_connected(_on_wave_cleared):
		runner.wave_cleared.connect(_on_wave_cleared)
	var meter: Variant = arena.get("style_meter")
	if meter != null and meter.rank_index != _last_rank_index:
		_write({"event": "style_rank", "from": _last_rank, "to": meter.rank_name(), "points": snappedf(meter.points, 0.1),
			"player_state": _player_state() if player != null else ""})
		_last_rank_index = meter.rank_index
		_last_rank = meter.rank_name()
	# Training refills forever and Campaign logs its own group clears.
	if runner == null and _wave_open and (arena.get("grunts") as Array).is_empty() and arena.get("training") != true \
			and not PlaytestSession.is_campaign():
		_log_wave_clear(_last_wave)

## Simulation seconds of the run (paused time excluded).
func _sim_seconds() -> float:
	var elapsed: Variant = arena.get("elapsed")
	return float(elapsed) if elapsed != null else float(_tick) / float(Engine.physics_ticks_per_second)

func _on_wave_cleared(index: int) -> void:
	_log_wave_clear(index + 1)

func _log_wave_clear(wave: int) -> void:
	_wave_open = false
	_write({"event": "wave_clear", "wave": wave, "seconds": snappedf(_sim_seconds() - _wave_started_s, 0.01),
		"kills": int(arena.get("kills"))})

func _on_absorb_started() -> void:
	_write({"event": "absorb_start", "player_state": _player_state()})

func _on_souls_absorbed(souls: int, heal: float) -> void:
	var row := {"event": "soul_absorbed", "souls": souls, "heal": snappedf(heal, 0.01)}
	var player: Variant = arena.get("player")
	if player != null and is_instance_valid(player):
		row["hp_after"] = player.get("health")
	_write(row)

func _on_absorb_lost(reason: String) -> void:
	_write({"event": "absorb_lost", "reason": reason})

func _on_soul_dropped(soul_id: int, value: int, enemy_id: int, live: int) -> void:
	_write({"event": "soul_dropped", "soul": soul_id, "value": value, "enemy": enemy_id, "live": live})

func _on_soul_expired(soul_id: int, cause: String, live: int) -> void:
	_write({"event": "soul_expired", "soul": soul_id, "cause": cause, "live": live})

## Mashing the absorb key must not flood the log; the summary keeps the full count per reason.
func _on_absorb_refused(reason: String) -> void:
	var totals: Dictionary = _stats.get("absorb_refused", {})
	totals[reason] = int(totals.get(reason, 0)) + 1
	_stats["absorb_refused"] = totals
	var last: Dictionary = _refusals.get(reason, {"tick": -REFUSAL_REPEAT_TICKS, "suppressed": 0})
	if _tick - int(last["tick"]) < REFUSAL_REPEAT_TICKS:
		last["suppressed"] = int(last["suppressed"]) + 1
		_refusals[reason] = last
		return
	_refusals[reason] = {"tick": _tick, "suppressed": 0}
	_write({"event": "absorb_refused", "reason": reason, "player_state": _player_state(), "suppressed": last["suppressed"]})

## Enemy type from its script's file name: grunt, caster, elite, assassin, or a campaign variant.
static func _enemy_kind(enemy: Node) -> String:
	var script := enemy.get_script() as Script
	var kind := script.resource_path.get_file().get_basename() if script != null else ""
	return kind if not kind.is_empty() and "::" not in script.resource_path else "unknown"

## Call when an enemy enters play, before it can be hit: its hits and killing blow are then logged as they happen.
func bind_enemy(enemy: Node) -> void:
	bind_hit_source(enemy)
	if enemy.has_signal("died") and not enemy.is_connected("died", _on_enemy_died):
		enemy.connect("died", _on_enemy_died)
	var id := int(enemy.get("stable_id"))
	if _grunt_states.has(id):
		return
	_write({"event": "grunt_spawn", "id": id, "kind": _enemy_kind(enemy), "pos": _v(enemy.global_position)})
	_grunt_states[id] = ""
	var receiver: Node = enemy.get_node_or_null("HitReceiver")
	if receiver != null:
		_grunt_hp[id] = float(receiver.health)

func bind_hit_source(source: Node) -> void:
	if source.has_signal("hit_taken") and not source.is_connected("hit_taken", _on_enemy_hit):
		source.connect("hit_taken", _on_enemy_hit)

func _on_enemy_hit(enemy: Node, event: Dictionary) -> void:
	if not event.has("health_before") or not event.has("health_after"):
		return
	var id := int(enemy.get("stable_id"))
	var before := float(event["health_before"])
	if not _grunt_hp.has(id):
		_grunt_hp[id] = before
	_account_hp(id, before, "status", 0) # status ticks since the last row report no signal
	# The reaction corrects health for the weapon matchup (and a posture break) after the event was written.
	# With later hits still queued, live health already includes them: keep this event's own figure then.
	var receiver := enemy.get_node_or_null("HitReceiver") as HitReceiver
	var after := float(event["health_after"])
	if receiver != null and not receiver.has_pending_reactions():
		after = receiver.health
	_account_hp(id, after, String(event.get("style_event", "")), int(event.get("attack_instance", 0)))

## Health the companion took (design lock R04): logged as hers, never counted as the player's damage or hit.
func note_ally_hit(id: int, before: float, after: float) -> void:
	_account_hp(id, before, "status", 0)
	_grunt_hp[id] = after
	_write({"event": "ally_hit", "grunt": id, "damage": snappedf(before - after, 0.01), "hp_after": snappedf(after, 0.01)})

## A status tick can kill without `hit_taken`.
func _on_enemy_died(enemy: Node) -> void:
	var receiver: Node = enemy.get_node_or_null("HitReceiver")
	if receiver != null:
		_account_hp(int(enemy.get("stable_id")), float(receiver.health), String(receiver.last_event.get("style_event", "")), 0)
	# The arena writes `grunt_killed` only for the player's kills; a burster's own burst gets its own row.
	if enemy.has_meta(AshBurster.SELF_BURST):
		_write({"event": "grunt_self_burst", "id": int(enemy.get("stable_id")), "kind": _enemy_kind(enemy)})

## Writes one `hit_dealt` for the health lost since the last accounted value, then remembers `hp`.
func _account_hp(id: int, hp: float, move: String, instance: int) -> void:
	var prev := float(_grunt_hp.get(id, hp))
	_grunt_hp[id] = hp
	if hp >= prev - 0.0001:
		return
	_stats.damage_dealt += prev - hp
	_stats.hits_landed += 1
	var row := {"event": "hit_dealt", "grunt": id, "damage": snappedf(prev - hp, 0.01), "hp_after": snappedf(hp, 0.01),
		"move": move, "player_action": _player_state()}
	if instance > 0:
		row["instance"] = instance
	if hp <= 0.0:
		row["lethal"] = true
	_write(row)

func _poll_grunts() -> void:
	var live: Dictionary = {}
	for g in arena.get("grunts"):
		if not is_instance_valid(g):
			continue
		var id := int(g.get("stable_id"))
		live[id] = true
		if not _grunt_states.has(id):
			bind_enemy(g)
		var state: String = String(g.get_state_label()) if g.has_method("get_state_label") else ""
		if _grunt_states.get(id, "") != state:
			var row := {"event": "grunt_state", "id": id, "from": _grunt_states.get(id, ""), "to": state}
			if state in ["recovery", "stagger"]:
				var attack_result: Variant = g.get("last_attack_result")
				if attack_result != null: # Kagari keeps none
					row["attack_result"] = String(attack_result)
			_write(row)
			_grunt_states[id] = state
		# Damage that reports no signal (status ticks). A queued hit is left for its own `hit_taken`.
		var receiver: Node = g.get_node_or_null("HitReceiver")
		if receiver != null and not (receiver.has_method("has_pending_reactions") and receiver.has_pending_reactions()):
			_account_hp(id, float(receiver.health), String(receiver.last_event.get("style_event", "")), 0)
	for table: Dictionary in [_grunt_states, _grunt_hp]:
		for id: int in table.keys():
			if not live.has(id):
				table.erase(id)

## An allowlisted runtime snapshot, not a dump of project settings, hardware or command-line flags.
func _perf_config(viewport: Viewport) -> Dictionary:
	var config := {"max_fps": Engine.max_fps, "effects_level": GameSettings.effects_level(),
		"scale_auto": GameSettings.live_render_scale() == GameSettings.SCALE_AUTO}
	if viewport != null:
		config["viewport_scale_3d"] = snappedf(viewport.scaling_3d_scale, 0.001)
		if PERF_SCALING_MODES.has(viewport.scaling_3d_mode):
			config["viewport_scaling_3d_mode_requested"] = PERF_SCALING_MODES[viewport.scaling_3d_mode]
	if DisplayServer.get_name() == "headless":
		return config

	var method := RenderingServer.get_current_rendering_method()
	var driver := RenderingServer.get_current_rendering_driver_name()
	if method in PERF_RENDERER_METHODS:
		config["renderer_method"] = method
	if driver in PERF_RENDERER_DRIVERS:
		config["renderer_driver"] = driver
	if viewport != null:
		var texture := viewport.get_texture()
		if texture != null:
			# Kept for old readers, but not a pixel count: under canvas_items stretch get_size() reports
			# window x window/1280x720 while the image is window-sized. The pixels drawn are render_px.
			var output := Vector2i(texture.get_size())
			if output.x > 0 and output.y > 0:
				config["viewport_texture_px"] = [output.x, output.y]
	var window := get_window()
	if window != null:
		var window_id := window.get_window_id()
		if window_id != DisplayServer.INVALID_WINDOW_ID:
			var client := DisplayServer.window_get_size(window_id)
			if client.x > 0 and client.y > 0:
				config["window_client_px"] = [client.x, client.y]
				if viewport != null:
					var buffer := GameSettings.render_size(client, viewport.scaling_3d_scale)
					config["render_px"] = [buffer.x, buffer.y]
				var vsync := DisplayServer.window_get_vsync_mode(window_id)
				if vsync >= DisplayServer.VSYNC_DISABLED and vsync <= DisplayServer.VSYNC_MAILBOX:
					config["vsync_mode"] = int(vsync)
	return config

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
	var config := _perf_config(get_viewport())
	if config != _last_perf_config:
		row["perf_config"] = config
		_last_perf_config = config
	_add_pipelines(row)
	if player != null and is_instance_valid(player):
		row["hp"] = player.get("health")
		row["state"] = _player_state()
		var motor := player.get_node_or_null("Motor") as Node3D
		if motor != null:
			row["pos"] = _v(motor.global_position)
	_write(row)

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
	if _live == self:
		_live = null
	if _file == null and _repo_file == null:
		return
	_log_run_end()
	_write({"event": "session_end", "summary": _summary()}) # flushes and verifies
	if _file != null:
		_file.close()
		_file = null
	if _repo_file != null:
		_repo_file.close()
		_repo_file = null

func _summary() -> Dictionary:
	var summary := _stats.duplicate(true)
	summary["fps_avg"] = snappedf(_stats.fps_sum / maxf(_stats.fps_samples, 1), 0.1)
	summary.erase("fps_sum")
	summary["duration_s"] = snappedf(_t(), 0.1)
	return summary

static func _v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
