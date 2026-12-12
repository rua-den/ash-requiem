class_name PlaytestLogger
extends Node

# Writes one JSONL file per arena session to user://playtest_logs/.
# On Windows: %APPDATA%/Godot/app_userdata/ASH REQUIEM/playtest_logs/

const LOG_DIR := "user://playtest_logs"
## Tests point this elsewhere so scripted sessions never fill the owner's real log folder.
static var log_dir := LOG_DIR
static var _serial := 0
const SAMPLE_INTERVAL := 1.0
## `move_blocked`: a move input held this many ticks while the motor covered less than MOVE_BLOCKED_MIN_M.
const MOVE_BLOCKED_TICKS := 60
const MOVE_BLOCKED_MIN_M := 0.15
const LOGGED_KEYS := {KEY_W: "W", KEY_A: "A", KEY_S: "S", KEY_D: "D", KEY_J: "J", KEY_K: "K", KEY_F: "F", KEY_L: "L", KEY_Q: "Q", KEY_TAB: "Tab", KEY_R: "R", KEY_ESCAPE: "Esc", KEY_F1: "F1", KEY_H: "H"}

var arena: Node
var log_path := ""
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
	_file = FileAccess.open(log_path, FileAccess.WRITE)
	_t0_usec = Time.get_ticks_usec()
	var abs_path := ProjectSettings.globalize_path(log_path)
	print("PLAYTEST_LOG %s" % abs_path)
	_write({"event": "session_start", "mode": "training" if arena != null and arena.get("training") else "play",
		"log_path": abs_path, "godot": Engine.get_version_info().get("string", ""),
		"os": OS.get_name(), "max_fps": Engine.max_fps, "physics_ticks": Engine.physics_ticks_per_second})

func bind_player(player: Node) -> void:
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
	var summary := _stats.duplicate(true)
	summary["fps_avg"] = snappedf(_stats.fps_sum / maxf(_stats.fps_samples, 1), 0.1)
	summary.erase("fps_sum")
	summary["duration_s"] = snappedf(_t(), 0.1)
	_write({"event": "session_end", "summary": summary})
	_file.flush()
	_file.close()
	_file = null

static func _v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
