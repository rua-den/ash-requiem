extends SceneTree
## Source-only manual QA: run Godot 4.7.2 with --path <checkout> --script <this file>.
## Before launching set APPDATA + LOCALAPPDATA (Windows) or XDG_DATA_HOME (Linux)
## under a fresh ASH_P3_PROFILE_ROOT directory named ash-p3-qa-*. F6 starts.
## Manual mode requires the documented native launcher (no fixed FPS/movie).
## Godot consumes some engine flags before GDScript can see them.
## Optional harness smoke: --headless --fixed-fps 60 and user arg -- --qa-smoke.
## Never adds itself to production menu, export, or combat resources.

const BASE_SHA := "88d20e76dc1295eab22fb8f69208b0256ec3e229"
const PROFILE_ENV := "ASH_P3_PROFILE_ROOT"
const TARGET_SECONDS := 300.0
const TARGET_COUNT := 3
const REFILL_DELAY_S := 0.35
const SEED := 5083
const SPAWN_POINTS: Array[Vector3] = [
	Vector3(0.0, 0.10, -6.5), Vector3(5.63, 0.10, 3.25), Vector3(-5.63, 0.10, 3.25),
	Vector3(0.0, 0.10, 6.5), Vector3(-5.63, 0.10, -3.25), Vector3(5.63, 0.10, -3.25),
]

class OperatorInput extends Node:
	var dispatch: Callable

	func _input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and not event.echo and dispatch.call(event.keycode):
			get_viewport().set_input_as_handled()

var _label: Label
var _arena: Node
var _running := false
var _loading := false
var _smoke := false
var _attempt := 0
var _run_root := ""
var _attempt_dir := ""
var _log: FileAccess
var _arena_s := 0.0
var _active_wall_s := 0.0
var _real_start_usec := 0
var _previous_usec := 0
var _previous_elapsed := 0.0
var _three_s := 0.0
var _three_wall_s := 0.0
var _contiguous_s := 0.0
var _max_contiguous_s := 0.0
var _excluded_s := 0.0
var _gaps := 0
var _gap_start_s := -1.0
var _worst_gap_s := 0.0
var _next_refill_s := 0.0
var _next_sample_s := 1.0
var _spawn_cursor := 0
var _kills := 0
var _hp := 0.0
var _previous_ids: Array[int] = []
var _was_paused := false
var _was_focused := true

func _initialize() -> void:
	call_deferred("_setup")

func _setup() -> void:
	_smoke = OS.get_cmdline_user_args().has("--qa-smoke")
	if _smoke != (DisplayServer.get_name() == "headless"):
		push_error("Use a rendered window for manual QA; use --headless plus -- --qa-smoke only for the harness smoke.")
		quit(2)
		return
	if not _smoke and (not is_equal_approx(Engine.time_scale, 1.0) or not _manual_command_allowed()):
		push_error("Manual P3 QA detected non-native timing. Use the documented launcher without fixed FPS, time scaling or movie writer.")
		quit(2)
		return
	if not _verified_profile() or SkillTreeFlags.enabled:
		push_error("P3 QA requires isolated user data under ASH_P3_PROFILE_ROOT (ash-p3-qa-*) and no skill override. See protocol.")
		quit(2)
		return
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	_run_root = "user://p3_f08_3v1/%s-p%d" % [stamp, OS.get_process_id()]
	physics_frame.connect(_sample_physics)
	scene_changed.connect(_on_scene_changed)
	auto_accept_quit = false
	root.close_requested.connect(_stop_and_quit)
	root.title = "ASH REQUIEM | P3-F08 manual 3v1 QA"
	_build_overlay()
	_label.text = "P3-F08 QA | Ser Ashcroft + Katana\nF6 start  ·  F10 exit\nSource-only; does not qualify a packaged build."
	if _smoke:
		call_deferred("_run_harness_smoke")

func _manual_command_allowed() -> bool:
	for arg in OS.get_cmdline_args():
		if arg.get_slice("=", 0) in ["--fixed-fps", "--time-scale", "--write-movie"]:
			return false
	return true

func _verified_profile() -> bool:
	var expected := OS.get_environment(PROFILE_ENV).strip_edges().replace("\\", "/").simplify_path().trim_suffix("/")
	var actual := ProjectSettings.globalize_path("user://").replace("\\", "/").simplify_path().trim_suffix("/")
	if OS.get_name() == "Windows":
		expected = expected.to_lower()
		actual = actual.to_lower()
	if not expected.is_absolute_path() or not expected.get_file().begins_with("ash-p3-qa-"):
		return false
	if not actual.begins_with(expected + "/"):
		print("P3_QA_PROFILE_REFUSED actual_user_dir=%s" % actual)
		return false
	print("P3_QA_PROFILE_OK actual_user_dir=%s" % actual)
	return true

func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 55
	root.add_child(layer)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.026, 0.028, 0.04, 0.88)
	style.set_content_margin_all(8.0)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
	panel.offset_left = -400
	panel.offset_right = -20
	panel.offset_top = 54
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 14)
	panel.add_child(_label)
	var input := OperatorInput.new()
	input.process_mode = Node.PROCESS_MODE_ALWAYS
	input.dispatch = _on_operator_key
	root.add_child(input)

func _on_operator_key(key: Key) -> bool:
	match key:
		KEY_F6:
			if not _running and not _loading:
				call_deferred("_start_attempt")
		KEY_F7:
			if _running:
				_finish("ended_early")
		KEY_F8:
			if _running:
				_finish("operator_reported_stuck")
		KEY_F10:
			_stop_and_quit()
		_:
			return false
	return true

func _start_attempt() -> void:
	if _running or _loading:
		return
	_loading = true
	_attempt += 1
	_attempt_dir = "%s/attempt-%02d" % [_run_root, _attempt]
	var abs_dir := ProjectSettings.globalize_path(_attempt_dir)
	if DirAccess.make_dir_recursive_absolute(abs_dir) != OK:
		_setup_failed("cannot create isolated attempt directory")
		return
	_log = FileAccess.open(_attempt_dir.path_join("qa.jsonl"), FileAccess.WRITE)
	if _log == null:
		_setup_failed("cannot open the QA log")
		return
	_reset_measurements()
	_write({"event": "attempt_begin", "base_sha": BASE_SHA,
		"harness_sha256": FileAccess.get_sha256(get_script().resource_path),
		"godot": Engine.get_version_info().get("string", ""), "os": OS.get_name(),
		"display": DisplayServer.get_name(), "physics_hz": Engine.physics_ticks_per_second,
		"launch_time_scale": Engine.time_scale,
		"rendering_method": RenderingServer.get_current_rendering_method(), "seed": SEED,
		"planned_live_count": TARGET_COUNT, "quota_s": TARGET_SECONDS, "refill_delay_s": REFILL_DELAY_S})
	print("P3_QA_ATTEMPT %s" % abs_dir)
	InputSettings.config_path = _attempt_dir.path_join("settings.cfg")
	GameSettings.reload()
	CharacterRegistry.config_path = _attempt_dir.path_join("character.cfg")
	WeaponRegistry.config_path = _attempt_dir.path_join("loadout.cfg")
	PlaytestLogger.log_dir = _attempt_dir.path_join("arena")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = true
	PlaytestSession.tutorial = false
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = SEED
	VowRun.set_picked([])
	if not CharacterRegistry.select(&"ronin") or not WeaponRegistry.save_loadout(["katana"]):
		_setup_failed("cannot set the isolated Ser Ashcroft/Katana profile")
		return
	paused = true
	if change_scene_to_file(PlaytestSession.ARENA_SCENE) != OK:
		_setup_failed("cannot open the production arena")
		return
	await scene_changed
	_arena = current_scene
	if not bool(_arena.get("ready_ok")) or _arena.get("runner") != null:
		_setup_failed("arena or manual wave lane failed to initialise")
		return
	var player: Node = _arena.get("player")
	var loadout := player.get("weapon_loadout") as WeaponLoadout
	if player.get_meta("character_id", &"") != &"ronin" or loadout == null or loadout.ids() != [&"katana"] \
			or not is_equal_approx(float(player.get("max_health")), 120.0):
		_setup_failed("unexpected fighter, equipment or default HP")
		return
	_arena.set("_wave_timer", 9999.0)
	_hp = float(player.get("health"))
	for i in TARGET_COUNT:
		if not _spawn_grunt("initial"):
			_setup_failed("could not field three prewarmed normal grunts")
			return
	_previous_ids = _live_ids()
	if _previous_ids.size() != TARGET_COUNT:
		_setup_failed("initial roster is not three live grunts")
		return
	_previous_elapsed = float(_arena.get("elapsed"))
	_real_start_usec = Time.get_ticks_usec()
	_previous_usec = _real_start_usec
	_running = true
	_loading = false
	_was_focused = _smoke or root.has_focus()
	paused = false
	_write({"event": "measurement_start", "live_ids": _previous_ids, "initial_hp": _hp,
		"character": "ronin", "weapons": loadout.ids(), "focus": _was_focused,
		"no_synthetic_combat_inputs": true, "default_combat_tuning": true,
		"arena_log": _arena.get("logger").log_path})
	_show_progress()

func _reset_measurements() -> void:
	_arena_s = 0.0
	_active_wall_s = 0.0
	_real_start_usec = 0
	_previous_usec = 0
	_previous_elapsed = 0.0
	_three_s = 0.0
	_three_wall_s = 0.0
	_contiguous_s = 0.0
	_max_contiguous_s = 0.0
	_excluded_s = 0.0
	_gaps = 0
	_gap_start_s = -1.0
	_worst_gap_s = 0.0
	_next_refill_s = 0.0
	_next_sample_s = 1.0
	_spawn_cursor = 0
	_kills = 0
	_hp = 0.0
	_previous_ids = []
	_was_paused = false

func _spawn_grunt(reason: String) -> bool:
	var pool := _arena.get("_pool") as AshEnemyPool
	var scene := _arena.get("_grunt_scene") as PackedScene
	var free_before := pool.free_count(scene)
	if free_before <= 0:
		return false # Wait for the production death/dissolve return, never allocate a new grunt.
	var player: Node = _arena.get("player")
	var motor := player.get_node("Motor") as Node3D
	var roster: Array = _arena.get("grunts")
	if roster.size() >= TARGET_COUNT:
		return false
	for i in SPAWN_POINTS.size():
		var slot := (_spawn_cursor + i) % SPAWN_POINTS.size()
		var at := SPAWN_POINTS[slot]
		if at.distance_squared_to(motor.global_position) < 9.0:
			continue
		var clear := true
		for actor: Node3D in roster:
			if is_instance_valid(actor) and at.distance_squared_to(actor.global_position) < 2.25:
				clear = false
				break
		if not clear:
			continue
		var grunt := _arena.spawn_enemy(&"grunt", at) as AshGrunt
		if grunt == null:
			return false
		_spawn_cursor = (slot + 1) % SPAWN_POINTS.size()
		if not grunt.died.is_connected(_on_grunt_death):
			grunt.died.connect(_on_grunt_death)
		_write({"event": "spawn", "id": grunt.stable_id, "position": [at.x, at.y, at.z], "reason": reason,
			"prewarmed_free_before": free_before, "prewarmed_free_after": pool.free_count(scene)})
		return true
	return false

func _on_grunt_death(enemy: Node) -> void:
	# Stable id is assigned anew by the pool on every spawn.
	if _running:
		_kills = int(_arena.get("kills"))
		_write({"event": "grunt_died", "id": int(enemy.get("stable_id")), "arena_kills": _kills,
			"arena_clock_s": float(_arena.get("elapsed"))})

func _live_ids() -> Array[int]:
	var ids: Array[int] = []
	for actor: Node in _arena.get("grunts"):
		if is_instance_valid(actor) and actor is AshGrunt and actor.get("alive") and actor.get("enabled"):
			var grunt := actor as AshGrunt
			if grunt.receiver != null and grunt.receiver.is_alive():
				ids.append(grunt.stable_id)
	ids.sort()
	return ids

func _sample_physics() -> void:
	if not _running or not is_instance_valid(_arena):
		return
	var elapsed := float(_arena.get("elapsed"))
	var now := Time.get_ticks_usec()
	var dt := maxf(0.0, elapsed - _previous_elapsed)
	var wall_dt := float(now - _previous_usec) / 1000000.0
	_previous_elapsed = elapsed
	_previous_usec = now
	_kills = int(_arena.get("kills"))
	_hp = float(_arena.get("player").get("health"))
	var ids := _live_ids()
	var focused := _smoke or root.has_focus()
	var focus_credited := focused and _was_focused
	if focused != _was_focused:
		_was_focused = focused
		_contiguous_s = 0.0
		_write({"event": "focus_gained" if focused else "focus_lost", "live_ids": ids})
	if bool(_arena.get("dead")):
		_arena_s += dt
		_excluded_s += dt
		_finish("defeat")
		return
	if paused != _was_paused:
		_was_paused = paused
		_contiguous_s = 0.0
		_write({"event": "pause" if paused else "resume", "live_ids": ids})
	if paused:
		return
	# This test replaces the endless wave trigger, not the Grunt AI or combat rules.
	_arena.set("_wave_timer", 9999.0)
	_arena_s += dt
	_active_wall_s += wall_dt if dt > 0.0 and focus_credited else 0.0
	if ids.size() > TARGET_COUNT or (_arena.get("grunts") as Array).size() > TARGET_COUNT:
		_finish("unexpected_roster_overfill")
		return
	if focus_credited and ids.size() == TARGET_COUNT and ids == _previous_ids:
		_three_s += dt
		_three_wall_s += wall_dt if dt > 0.0 else 0.0
		_contiguous_s += dt
		_max_contiguous_s = maxf(_max_contiguous_s, _contiguous_s)
	else:
		_excluded_s += dt
		_contiguous_s = 0.0
	if ids != _previous_ids:
		_write({"event": "occupancy_changed", "live_ids": ids, "previous_live_ids": _previous_ids,
			"enemy_falls": int(_arena.get("enemy_falls"))})
	if ids.size() < TARGET_COUNT:
		if _gap_start_s < 0.0:
			_gap_start_s = _arena_s
			_next_refill_s = _arena_s + REFILL_DELAY_S
			_gaps += 1
		if _arena_s >= _next_refill_s and _spawn_grunt("replenish"):
			_next_refill_s = _arena_s + REFILL_DELAY_S
			ids = _live_ids()
			_write({"event": "occupancy_after_refill", "live_ids": ids})
	if ids.size() == TARGET_COUNT and _gap_start_s >= 0.0:
		var gap := _arena_s - _gap_start_s
		_worst_gap_s = maxf(_worst_gap_s, gap)
		_gap_start_s = -1.0
		_write({"event": "vacancy_closed", "vacancy_s": gap})
	_previous_ids = ids
	if _arena_s >= _next_sample_s:
		_write({"event": "sample", "live_ids": ids, "player_state": _arena.get("player").get_state_label(),
			"player_falls": int(_arena.get("player_falls")), "enemy_falls": int(_arena.get("enemy_falls"))})
		_next_sample_s += 1.0
		_show_progress()
	if not _smoke and minf(_three_s, _three_wall_s) >= TARGET_SECONDS:
		_finish("quota_recorded_needs_human_review")

func _show_progress() -> void:
	_label.text = "P3-F08 QA | Attempt %02d | Grunts %d/3\n3-live %.1f / %.0f s  ·  Arena %.1f s  ·  Kills %d\nEsc pause  ·  F7 stop  ·  F8 stuck  ·  F10 exit" % [
		_attempt, _previous_ids.size(), minf(_three_s, _three_wall_s), TARGET_SECONDS, _arena_s, _kills]

func _on_scene_changed() -> void:
	if _running and current_scene != _arena:
		_finish("left_arena")

func _setup_failed(reason: String) -> void:
	push_error("P3_QA: " + reason)
	_loading = false
	_write({"event": "setup_failed", "reason": reason})
	_finish("setup_failed")
	if _smoke:
		quit(1)

func _finish(outcome: String) -> void:
	_running = false
	paused = true
	if _log != null:
		var unfinished_gap := _arena_s - _gap_start_s if _gap_start_s >= 0.0 else 0.0
		_write({"event": "attempt_end", "outcome": outcome, "gap_count": _gaps,
			"max_gap_s": maxf(_worst_gap_s, unfinished_gap), "max_contiguous_3_live_s": _max_contiguous_s,
			"excluded_arena_s": _excluded_s, "human_verdict": "NOT_ASSESSED"})
		_log.close()
		_log = null
	if is_instance_valid(_arena) and is_instance_valid(_arena.get("results")):
		(_arena.get("results") as CanvasLayer).visible = false
	print("P3_QA_END attempt=%d result=%s arena=%.3f three_live=%.3f kills=%d" % [_attempt, outcome, _arena_s, _three_s, _kills])
	if is_instance_valid(_label):
		var message := outcome.replace("_", " ")
		if outcome == "quota_recorded_needs_human_review":
			message = "Quota recorded; human review still required"
		_label.text = "P3-F08 QA | Attempt %02d closed\n%s\n3-live %.1f s  ·  Arena %.1f s  ·  Kills %d\nF6 new attempt  ·  F10 exit  ·  Logs saved" % [
			_attempt, message, _three_s, _arena_s, _kills]

func _stop_and_quit() -> void:
	if _running or _loading:
		_finish("quit_early")
	quit()

func _finalize() -> void:
	if _log != null:
		_write({"event": "attempt_end", "outcome": "shutdown_incomplete", "human_verdict": "NOT_ASSESSED",
			"gap_count": _gaps, "max_contiguous_3_live_s": _max_contiguous_s, "excluded_arena_s": _excluded_s})
		_log.close()
		_log = null

func _write(row: Dictionary) -> void:
	if _log == null:
		return
	row["mode"] = "SMOKE_NOT_HUMAN_QA" if _smoke else "MANUAL_QA"
	row["attempt"] = _attempt
	row["arena_s"] = _arena_s
	row["three_live_exposure_s"] = _three_s
	row["three_live_focused_wall_s"] = _three_wall_s
	row["active_wall_s"] = _active_wall_s
	row["wall_s"] = float(Time.get_ticks_usec() - _real_start_usec) / 1000000.0 if _real_start_usec > 0 else 0.0
	row["kills"] = _kills
	row["hp"] = _hp
	_log.store_line(JSON.stringify(row))
	_log.flush()

func _run_harness_smoke() -> void:
	await _start_attempt()
	if not _running:
		quit(1)
		return
	var victim := (_arena.get("grunts") as Array)[0] as AshGrunt
	var retired_id := victim.stable_id
	victim.receiver.apply_damage({"damage": victim.receiver.health, "style_event": "heavy"})
	for i in 65:
		await physics_frame
	var ids := _live_ids()
	var ok := _running and _kills == 1 and ids.size() == TARGET_COUNT and not ids.has(retired_id) \
		and _gaps == 1 and _worst_gap_s >= REFILL_DELAY_S and _excluded_s > 0.0 and _three_s > 0.0
	_finish("smoke_refill_recorded" if ok else "smoke_failed")
	if not ok:
		quit(1)
		return
	await _start_attempt()
	if not _running:
		quit(1)
		return
	var player: Node = _arena.get("player")
	_write({"event": "smoke_injected_defeat"})
	player.receive_enemy_attack({"damage": float(player.get("health")), "attack": "qa_smoke"})
	for i in 4:
		await physics_frame
	var stopped := not _running and _log == null and paused and _attempt == 2 		and bool(_arena.get("dead")) and _kills == 0
	print("P3_QA_SMOKE startup_refill_retry=true defeat_closed=%s ; NOT HUMAN OR WINDOWS ACCEPTANCE" % stopped)
	quit(0 if stopped else 1)
