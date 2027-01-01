class_name FlowSweepCore
extends RefCounted
## Drives the REAL game flow with input events and a scripted bot:
## main menu -> Training/Play -> character select (keyboard) -> arena -> play -> pause/loadout/restart/death -> menu.
## Any engine error (push_error, SCRIPT ERROR, ERROR:) printed during the run is a failure.
## Used by tests/playtest/flow_sweep_smoke.gd (headless) and tests/tools/diagnostics/flow_sweep_windowed.gd.

const MENU_SCENE := "res://game/ui/main_menu.tscn"
const PAIRS: Array = [
	["katana", "gauntlets"], ["katana", "twin_blades"], ["katana", "chain_whip"],
	["gauntlets", "twin_blades"], ["gauntlets", "chain_whip"], ["twin_blades", "chain_whip"],
	["katana", "bow"], ["gauntlets", "bow"], ["twin_blades", "bow"], ["chain_whip", "bow"],
]
const IGNORE_TEXT: Array[String] = ["leaked at exit", "resources still in use", "PagedAllocator", "never freed", "Leaked instance dependency"]

class ErrorCatcher extends Logger:
	var lines: Array[String] = []
	var _mutex := Mutex.new()
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == Logger.ERROR_TYPE_WARNING and not (code + rationale).contains("couldn't resolve track"):
			return
		var text := "%s:%d %s (%s) %s" % [file, line, function, code, rationale]
		_mutex.lock()
		lines.append(text)
		_mutex.unlock()
	func _log_message(message: String, error: bool) -> void:
		if error and (message.contains("ERROR:") or message.contains("SCRIPT ERROR")):
			_mutex.lock()
			lines.append(message.strip_edges())
			_mutex.unlock()

var tree: SceneTree
var failures: Array[String] = []
var checks := 0
var options: Dictionary = {}
var _catcher := ErrorCatcher.new()
var _held: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _stats: Dictionary = {}
var _session_label := ""
var _logger_installed := false

func _init(p_tree: SceneTree, p_options: Dictionary = {}) -> void:
	tree = p_tree
	options = p_options

# ------------------------------------------------------------------ plumbing

func _note(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		var text := "[%s] %s" % [_session_label, label]
		failures.append(text)
		print("FAIL " + text)

func _drain_errors() -> void:
	if _catcher.lines.is_empty():
		return
	for line in _catcher.lines:
		var ignored := false
		for token in IGNORE_TEXT:
			if line.contains(token):
				ignored = true
		if not ignored:
			var text := "[%s] ENGINE ERROR: %s" % [_session_label, line]
			failures.append(text)
			print("FAIL " + text)
	_catcher.lines.clear()

func _tick(count: int = 1) -> void:
	for i in count:
		await tree.physics_frame
	_drain_errors()

func _frames(count: int) -> void:
	for i in count:
		await tree.process_frame
	_drain_errors()

func _event(action: String, pressed: bool) -> InputEventKey:
	var ev := InputEventKey.new()
	var code := 0
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			code = (e as InputEventKey).physical_keycode if (e as InputEventKey).physical_keycode != 0 else (e as InputEventKey).keycode
			break
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = pressed
	return ev

func _raw_key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)

func _down(action: String) -> void:
	if _held.get(action, false):
		return
	_held[action] = true
	Input.parse_input_event(_event(action, true))

func _up(action: String) -> void:
	if not _held.get(action, false):
		return
	_held.erase(action)
	Input.parse_input_event(_event(action, false))

func _release_all() -> void:
	for action in _held.keys():
		Input.parse_input_event(_event(String(action), false))
	_held.clear()

## Press + release across two frames (UI and gameplay both see a clean edge).
func _tap(action: String, ui := false) -> void:
	Input.parse_input_event(_event(action, true))
	if ui:
		await _frames(1)
	else:
		await _tick(1)
	Input.parse_input_event(_event(action, false))
	if ui:
		await _frames(1)

func _tap_esc() -> void:
	_raw_key(KEY_ESCAPE, true)
	await _frames(1)
	_raw_key(KEY_ESCAPE, false)
	await _frames(1)

## R used to restart; it is no longer bound to anything.
func _tap_r() -> void:
	_raw_key(KEY_R, true)
	await _frames(1)
	_raw_key(KEY_R, false)
	await _frames(1)

func _stat(key: String, amount := 1) -> void:
	_stats[key] = int(_stats.get(key, 0)) + amount

# ------------------------------------------------------------------ scene helpers

func _arena() -> Node:
	var scene := tree.current_scene
	if scene != null and scene.get("ready_ok") == true and scene.get("player") != null and is_instance_valid(scene.get("player")):
		return scene
	return null

func _wait_for_arena(max_frames := 240) -> Node:
	for i in max_frames:
		await _frames(1)
		var arena := _arena()
		if arena != null:
			await _tick(5)
			_bind_arena(arena)
			return arena
	_note("arena did not become ready", false)
	return null

func _wait_for_menu(max_frames := 240) -> Node:
	for i in max_frames:
		await _frames(1)
		var scene := tree.current_scene
		if scene != null and scene.get("character_select") != null and scene.get("play_button") != null:
			await _frames(6)
			return scene
	_note("main menu did not become ready", false)
	return null

func _bind_arena(arena: Node) -> void:
	var player: Node = arena.get("player")
	player.connect("weapon_log", func(event: String, data: Dictionary) -> void:
		_stat("log_" + event)
		if event == "weapon_switch" and bool(data.get("cancel", false)):
			_stat("switch_cancel"))
	player.connect("issen_performed", func(kind: String, _t: Node) -> void: _stat("issen_" + kind))
	player.connect("dodge_denied", func(reason: String) -> void:
		if reason == "no_charge":
			_stat("dodge_denied"))
	player.connect("died", func() -> void: _stat("died"))
	player.connect("damaged", func(result: Dictionary) -> void: _stat("hit_" + String(result.get("outcome", "?"))))
	player.connect("charge_changed", func(level: int, _r: float) -> void: _stat("charge_lv%d" % level))
	var kit: Node = arena.get("character_kit")
	if kit != null:
		kit.connect("ability_used", func(_id: StringName) -> void: _stat("ability_used"))
		kit.connect("ability_refused", func(reason: String) -> void: _stat("ability_refused_" + reason))

func _check_clean_state(where: String, in_arena := false) -> void:
	_note("%s: Engine.time_scale == 1 (was %s)" % [where, str(Engine.time_scale)], is_equal_approx(Engine.time_scale, 1.0) or (in_arena and is_equal_approx(Engine.time_scale, 0.25)))
	_note("%s: tree not paused" % where, not tree.paused)

# ------------------------------------------------------------------ menu flow

func _focus_index(sel: Node) -> int:
	var cards: Array = sel.get("cards")
	return cards.find(tree.root.gui_get_focus_owner())

## Explicit legacy Training/authored Play fixtures -> select `id` with the keyboard -> confirm.
func _enter_arena(menu: Node, id: StringName, training: bool, double_confirm := false) -> Node:
	if training:
		PlaytestSession.endless = false
		menu.open_character_select(PlaytestSession.Mode.TRAINING)
	else:
		menu._on_play()
	await _frames(4)
	var sel: Node = menu.get("character_select")
	_note("select screen visible", sel.visible)
	var cards: Array = sel.get("cards")
	_note("select has two roster cards", cards.size() == 2 and cards.size() == CharacterRegistry.ids().size())
	await _frames(4)
	var target := CharacterRegistry.ids().find(id)
	var guard := 0
	while _focus_index(sel) != target and guard < 8:
		await _tap("move_right", true)
		guard += 1
	_note("select: card for %s focused" % id, _focus_index(sel) == target)
	if not training and not CharacterRegistry.is_unlocked(id):
		await _tap("attack", true)
		_note("locked fighter refuses to start", tree.current_scene == menu and (sel.get("status") as Label).text.contains("locked"))
		return null
	await _tap("attack", true)
	await _frames(2)
	if sel.get("continue_button") != null:
		(sel.get("continue_button") as Button).pressed.emit()
		await _frames(2)
		var picker: Node = menu.get("loadout_picker")
		if picker != null and picker.visible:
			var enter_battle: Button = picker.get("_confirm") as Button
			if enter_battle != null:
				enter_battle.pressed.emit() # direct ENTER BATTLE
			await _frames(2)
	if double_confirm:
		await _tap("attack", true)  # impatient second press while the scene is changing
		await _tap("attack", true)
	return await _wait_for_arena()

# ------------------------------------------------------------------ bot

func _grunts(arena: Node) -> Array:
	var out: Array = []
	for g in arena.get("grunts"):
		if is_instance_valid(g) and bool(g.get("alive")):
			out.append(g)
	return out

func _motor_pos(arena: Node) -> Vector3:
	return ((arena.get("player") as Node).get("motor") as Node3D).global_position

func _nearest(arena: Node) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	var mp := _motor_pos(arena)
	for g in _grunts(arena):
		var d := (g as Node3D).global_position.distance_to(mp)
		if d < best_d:
			best_d = d
			best = g
	return best

func _distance(arena: Node) -> float:
	var g := _nearest(arena)
	return INF if g == null else g.global_position.distance_to(_motor_pos(arena))

func _steer(arena: Node, stop_dist: float, away := false) -> void:
	var g := _nearest(arena)
	if g == null:
		for a in ["move_left", "move_right", "move_up", "move_down"]:
			_up(a)
		return
	var player: Node = arena.get("player")
	var dir := g.global_position - _motor_pos(arena)
	dir.y = 0.0
	var d := dir.length()
	if (d <= stop_dist and not away) or d < 0.001:
		for a in ["move_left", "move_right", "move_up", "move_down"]:
			_up(a)
		return
	dir /= d
	if away:
		dir = -dir
	var ix := dir.dot(player.get("camera_right") as Vector3)
	var iy := dir.dot(player.get("camera_back") as Vector3)
	_set_hold("move_right", ix > 0.35)
	_set_hold("move_left", ix < -0.35)
	_set_hold("move_down", iy > 0.35)
	_set_hold("move_up", iy < -0.35)

func _set_hold(action: String, on: bool) -> void:
	if on:
		_down(action)
	else:
		_up(action)

func _threat_ready(arena: Node, max_seconds: float) -> bool:
	for g in _grunts(arena):
		if g.has_method("get_threat"):
			var t: Dictionary = g.call("get_threat")
			if bool(t.get("threatening", false)) and float(t.get("seconds_to_strike", 9.0)) <= max_seconds:
				return true
	return false

func _threat_in_cue(arena: Node) -> bool:
	for g in _grunts(arena):
		if g.has_method("get_threat") and bool((g.call("get_threat") as Dictionary).get("in_cue", false)):
			return true
	return false

func _alive_player(arena: Node) -> bool:
	return is_instance_valid(arena) and arena.get("player") != null and not bool((arena.get("player") as Node).call("is_dead"))

## Runs `ticks` physics frames; `body` is called every tick with the tick index.
func _run_ticks(arena: Node, ticks: int, body: Callable) -> void:
	for i in ticks:
		if not is_instance_valid(arena) or tree.current_scene != arena:
			return
		if _alive_player(arena):
			body.call(i)
		else:
			_release_all()
		await _tick(1)

func _phase_spawn_and_refusal(arena: Node) -> void:
	# Ability with no enemy in the arena yet (refusal path) and a few idle ticks.
	await _tap("character_ability")
	await _tick(8)
	await _tap("weapon_switch")
	await _tick(20)
	await _tap("weapon_switch")
	await _tick(10)

func _phase_fight(arena: Node, ticks: int) -> void:
	await _run_ticks(arena, ticks, func(i: int) -> void:
		_steer(arena, 1.4)
		if i % 14 == 3:
			Input.parse_input_event(_event("attack", true))
		elif i % 14 == 4:
			Input.parse_input_event(_event("attack", false))
		if i % 70 == 40:
			Input.parse_input_event(_event("heavy_attack", true))
		elif i % 70 == 42:
			Input.parse_input_event(_event("heavy_attack", false)))

func _phase_charge(arena: Node) -> void:
	for hold in [70, 20, 140, 45]:
		var left: Array = [hold]
		_steer(arena, 1.8)
		_down("heavy_attack")
		await _run_ticks(arena, hold, func(_i: int) -> void:
			_steer(arena, 1.8))
		_up("heavy_attack")
		await _run_ticks(arena, 30, func(_i: int) -> void: _steer(arena, 1.4))
	# charge, then switch while charging, then dodge while charging
	_down("heavy_attack")
	await _tick(50)
	await _tap("weapon_switch")
	await _tick(10)
	_up("heavy_attack")
	await _tick(20)
	_down("heavy_attack")
	await _tick(40)
	await _tap("dodge")
	await _tick(10)
	_up("heavy_attack")
	await _tick(20)

func _phase_dodge(arena: Node, ticks: int) -> void:
	await _run_ticks(arena, ticks, func(i: int) -> void:
		_steer(arena, 1.0, i % 40 > 20)
		if i % 4 == 0:
			Input.parse_input_event(_event("dodge", true))
		elif i % 4 == 1:
			Input.parse_input_event(_event("dodge", false))
		if i % 17 == 9:
			Input.parse_input_event(_event("attack", true))
		elif i % 17 == 10:
			Input.parse_input_event(_event("attack", false)))

func _phase_guard(arena: Node, ticks: int) -> void:
	var guard_hold := [0]
	await _run_ticks(arena, ticks, func(i: int) -> void:
		_steer(arena, 1.6)
		if i == 6 or i == 30 or i == 31:
			_direct_attack(arena)
		if i < 40:
			_down("guard")
		elif _threat_ready(arena, 0.2) and guard_hold[0] == 0:
			guard_hold[0] = 14
			_down("guard")
		elif guard_hold[0] > 0:
			guard_hold[0] -= 1
			if guard_hold[0] == 0:
				_up("guard")
		elif i >= 40:
			_up("guard")
		# after a perfect guard the deflect window wants an attack press
		if i % 9 == 5 and i >= 40:
			Input.parse_input_event(_event("attack", true))
		elif i % 9 == 6:
			Input.parse_input_event(_event("attack", false)))
	_up("guard")

## Frontal enemy attack straight into the player (guard / perfect guard / deflect paths).
func _direct_attack(arena: Node) -> void:
	var g := _nearest(arena)
	if g == null:
		return
	var player: Node = arena.get("player")
	player.call("receive_enemy_attack", {"damage": 4.0, "attacker_position": g.global_position, "attacker_id": int(g.get("stable_id")), "attacker": g, "attack": "sweep"})

func _phase_issen(arena: Node, ticks: int) -> void:
	await _run_ticks(arena, ticks, func(i: int) -> void:
		_steer(arena, 1.3)
		if _threat_in_cue(arena) and i % 3 == 0:
			Input.parse_input_event(_event("dodge", true))
		elif i % 3 == 1:
			Input.parse_input_event(_event("dodge", false))
		if i % 11 == 7:
			Input.parse_input_event(_event("attack", true))
		elif i % 11 == 8:
			Input.parse_input_event(_event("attack", false)))

func _phase_switch(arena: Node) -> void:
	for round in 6:
		if not _alive_player(arena):
			return
		_steer(arena, 1.3)
		await _tap("attack")
		await _tick(6 + round)
		await _tap("weapon_switch")
		await _tick(2)
		await _tap("attack")
		await _tick(8)
		await _tap("heavy_attack")
		await _tick(4)
		await _tap("weapon_switch")
		await _tick(3)
		await _tap("dodge")
		await _tick(2)
		await _tap("weapon_switch")
		await _tick(12)
	# switch spam
	for i in 8:
		await _tap("weapon_switch")
		await _tick(1)
	await _tick(30)

func _phase_ability(arena: Node, ticks: int) -> void:
	await _run_ticks(arena, ticks, func(i: int) -> void:
		_steer(arena, 1.5)
		if i % 22 == 5:
			Input.parse_input_event(_event("character_ability", true))
		elif i % 22 == 6:
			Input.parse_input_event(_event("character_ability", false))
		if i % 9 == 2:
			Input.parse_input_event(_event("attack", true))
		elif i % 9 == 3:
			Input.parse_input_event(_event("attack", false)))

func _phase_random(arena: Node, ticks: int) -> void:
	var hold: Dictionary = {}
	var actions := ["attack", "heavy_attack", "dodge", "guard", "weapon_switch", "character_ability"]
	await _run_ticks(arena, ticks, func(i: int) -> void:
		if i % 20 == 0:
			_steer(arena, _rng.randf_range(0.8, 2.5), _rng.randf() < 0.15)
		for action in actions:
			if hold.has(action):
				hold[action] -= 1
				if hold[action] <= 0:
					hold.erase(action)
					_up(action)
			elif _rng.randf() < 0.045:
				hold[action] = _rng.randi_range(1, 4) if action != "heavy_attack" and action != "guard" else _rng.randi_range(2, 60)
				_down(action))
	for action in actions:
		_up(action)

## Pause with ESC, optionally pass through the loadout picker, resume with ESC.
func _phase_pause(arena: Node, via_loadout: bool, session_pair: Array) -> void:
	var pause: Node = arena.get("pause_menu")
	_release_all()
	await _tick(2)
	if via_loadout:
		# loadout swap while the second weapon is out and a heavy is being charged
		await _tap("weapon_switch")
		await _tick(8)
		_down("heavy_attack")
		await _tick(30)
	await _tap_esc()
	_up("heavy_attack")
	_note("pause opens on ESC", pause.is_open() and tree.paused)
	await _frames(6)
	if via_loadout:
		var loadout_button: Button = pause.get("_loadout_button") as Button
		loadout_button.grab_focus()
		_note("pause: Loadout button focused", tree.root.gui_get_focus_owner() == loadout_button)
		await _tap("attack", true)
		var picker: Control = pause.get("loadout_picker")
		_note("loadout picker visible", picker.visible)
		var before: Array = []
		for def in WeaponRegistry.load_loadout().slots:
			before.append(String(def.id))
		# Back out once without saving, reopen, choose a real owned weapon, then review and enter.
		await _tap_esc()
		_note("picker ESC closes only the picker", not picker.visible and pause.is_open())
		loadout_button.grab_focus()
		await _tap("attack", true)
		var available: Array[StringName] = WeaponRegistry.available_ids()
		for weapon_id in available:
			if weapon_id != StringName(before[0]) and (before.size() < 2 or weapon_id != StringName(before[1])):
				picker.call("choose", 0, weapon_id)
				break
		var review: Button = picker.get("_confirm") as Button
		review.pressed.emit()
		await _frames(1)
		review.pressed.emit()
		_note("picker applied a valid loadout", not picker.visible)
		var after: Array = []
		for def in WeaponRegistry.load_loadout().slots:
			after.append(String(def.id))
		_note("saved loadout is two distinct weapons", after.size() == 2 and after[0] != after[1])
		_note("picker apply changed the saved loadout", after != before)
		await _frames(4)
	elif not PlaytestSession.is_training():
		_note("PLAY pause has no loadout action", pause.get("_loadout_button") == null and pause.get("loadout_picker") == null)
	await _frames(10)
	await _tap_esc()
	_note("pause closes on ESC", not pause.is_open() and not tree.paused)
	await _tick(4)
	if via_loadout:
		var player: Node = arena.get("player")
		var have: Array = []
		for def in (player.get("weapon_loadout") as WeaponLoadout).slots:
			have.append(String(def.id))
		var saved: Array = []
		for def in WeaponRegistry.load_loadout().slots:
			saved.append(String(def.id))
		_note("player loadout matches the saved one after resume (%s vs %s)" % [str(have), str(saved)], have == saved)

## Keys held when the game pauses and released while paused must not stay "held" for the player after resume.
func _phase_pause_held_keys(arena: Node) -> void:
	var player: Node = arena.get("player")
	var pause: Node = arena.get("pause_menu")
	_release_all()
	await _tick(2)
	_down("move_up")
	_down("guard")
	_down("heavy_attack")
	await _tick(12)
	await _tap_esc()
	await _frames(3)
	_up("move_up")
	_up("guard")
	_up("heavy_attack")
	await _frames(3)
	await _tap_esc()
	_note("pause (held keys) closed", not pause.is_open())
	await _tick(4)
	var collector: Node = player.get("collector")
	_note("guard not stuck held after pause/resume", not bool(collector.call("get_held", &"guard")))
	_note("heavy not stuck held after pause/resume", not bool(collector.call("get_held", &"heavy_attack")))
	_note("movement not stuck after pause/resume", (collector.call("get_direction") as Vector2) == Vector2.ZERO)
	# and a key that stays physically held across the pause keeps working
	_down("move_down")
	await _tick(6)
	await _tap_esc()
	await _frames(3)
	await _tap_esc()
	await _tick(4)
	# The held key is re-read on a following tick under load, so allow a short grace before judging.
	var regrace := 0
	while (collector.call("get_direction") as Vector2).y <= 0.5 and regrace < 20:
		await _tick(1)
		regrace += 1
	_note("movement key still held across a pause stays held", (collector.call("get_direction") as Vector2).y > 0.5)
	_up("move_down")
	await _tick(4)
	_note("movement released after resume-held key is let go", (collector.call("get_direction") as Vector2) == Vector2.ZERO)

func _kill_player(arena: Node) -> void:
	var player: Node = arena.get("player")
	_release_all()
	player.set("health", minf(float(player.get("health")), 1.0))
	for i in 90:
		if bool(player.call("is_dead")):
			break
		player.call("receive_enemy_attack", {"damage": 9999.0, "attacker_position": _motor_pos(arena) + Vector3(1, 0, 0), "attacker_id": 0, "unblockable": true})
		await _tick(2)
	_note("player died", bool(player.call("is_dead")))
	await _tick(20)

func _press_restart(arena: Node) -> Node:
	if not PlaytestSession.is_training():
		await _tap_r()
		await _frames(4)
		_note("PLAY R does not reload live arena", tree.current_scene == arena)
		await _kill_player(arena)
		var results: Node = arena.get("results")
		var grace_deadline := Time.get_ticks_msec() + 2000
		while results != null and results.has_method("accepting_input") and not bool(results.call("accepting_input")) and Time.get_ticks_msec() < grace_deadline:
			await _frames(1)
		_note("defeat results input grace elapsed", results != null and (not results.has_method("accepting_input") or bool(results.call("accepting_input"))))
		if results == null or not results.has_method("accepting_input") or not bool(results.call("accepting_input")):
			_note("defeat results controls became available", false)
			return null
		var retry: Button = results.get("menu_button") as Button
		if retry == null:
			_note("defeat Retry button exists", false)
			return null
		retry.grab_focus()
		retry.pressed.emit()
		for i in 60:
			await _frames(1)
			if tree.current_scene != arena:
				break
		var fresh_after_retry := await _wait_for_arena()
		_note("defeat Retry starts a fresh arena", fresh_after_retry != null and fresh_after_retry != arena)
		_check_clean_state("after defeat retry")
		return fresh_after_retry
	await _tap_r()
	await _frames(3)
	_note("R does not reload a practice arena", tree.current_scene == arena)
	await _tap_esc()
	await _frames(4)
	var caption: String = load("res://game/ui/playtest_hud.gd").call("restart_button_text").to_upper()
	var again: Button = null
	for button: Button in (arena.get("pause_menu") as Node).get("_buttons"):
		if button.text == caption:
			again = button
	_note("pause menu offers %s" % caption, again != null)
	if again == null:
		return null
	again.grab_focus()
	await _tap("attack", true)
	await _frames(3)
	var fresh := await _wait_for_arena()
	_note("restart gave a new arena", fresh != null and fresh != arena)
	_check_clean_state("after restart")
	return fresh

func _pause_to_menu(arena: Node) -> Node:
	var pause: Node = arena.get("pause_menu")
	_release_all()
	await _tap_esc()
	await _frames(4)
	var buttons: Array = pause.get("_buttons")
	var menu_button: Button = null
	for button in buttons:
		if (button as Button).text == "MAIN MENU":
			menu_button = button as Button
			break
	if menu_button != null:
		menu_button.grab_focus()
		await _tap("attack", true)
	var menu := await _wait_for_menu()
	_check_clean_state("main menu")
	return menu

func _idle_check(arena: Node, label: String) -> void:
	_release_all()
	var player: Node = arena.get("player")
	if bool(player.call("is_dead")):
		return
	var clean := false
	for i in 240:
		await _tick(1)
		if not is_instance_valid(arena) or tree.current_scene != arena:
			return
		if bool(player.call("is_dead")):
			return
		var stuck: Array[String] = []
		for key in ["_charge_frozen", "_guarding"]:
			if bool(player.get(key)):
				stuck.append(key)
		for key in ["_dodge_left", "_issen_left", "_zip_left", "_hitstun_left"]:
			if int(player.get(key)) != 0:
				stuck.append(key)
		if stuck.is_empty() and (player.get("action_runner") == null or (player.get("action_runner") as ActionRunner).current_action == null):
			clean = true
			break
	_note("%s: player returns to a neutral state after input stops (charge/dodge/guard/issen/zip not stuck)" % label, clean)
	_note("%s: charge level cleared" % label, int(player.call("get_feedback_state").get("charge_level", 0)) == 0)

# ------------------------------------------------------------------ session

func run_session(char_id: StringName, pair: Array, flavour: int, training := true) -> void:
	_session_label = "%s %s+%s%s" % [char_id, pair[0], pair[1], "" if training else " play"]
	_stats.clear()
	_rng.seed = hash(_session_label)
	WeaponRegistry.save_loadout(pair)
	tree.change_scene_to_file(MENU_SCENE)
	var menu := await _wait_for_menu()
	if menu == null:
		return
	_check_clean_state("menu start")
	var arena := await _enter_arena(menu, char_id, training, flavour % 4 == 3)
	if arena == null:
		return
	if not training and flavour % 4 == 1:
		arena.set("wave", 2)  # first wave of this session is wave 3: elite + escort
	var player: Node = arena.get("player")
	var ids: Array = []
	for def in (player.get("weapon_loadout") as WeaponLoadout).slots:
		ids.append(String(def.id))
	_note("arena loadout is the saved pair %s (got %s)" % [str(pair), str(ids)], ids == pair)
	_note("arena applied character %s" % char_id, player.get_meta("character_id", &"") == char_id)
	if not training:
		# A finished run refuses Pause, and spawns are random: the script must outlive them. _kill_player still kills.
		player.set("max_health", 100000.0)
		player.set("health", 100000.0)
	var started := Time.get_ticks_msec()
	await _phase_spawn_and_refusal(arena)
	await _phase_fight(arena, 220)
	await _phase_charge(arena)
	await _phase_dodge(arena, 90)
	await _phase_guard(arena, 150)
	await _phase_issen(arena, 130)
	await _phase_switch(arena)
	await _phase_ability(arena, 120)
	await _phase_pause(arena, training and flavour % 3 == 0, pair)
	await _phase_pause_held_keys(arena)
	await _phase_random(arena, 420)
	if is_instance_valid(arena) and tree.current_scene == arena:
		await _idle_check(arena, "end of script")
	_check_clean_state("end of play", true)
	match flavour % 3:
		0:
			# restart mid-fight, then die and restart again
			arena = await _press_restart(arena)
			if arena != null:
				await _phase_fight(arena, 120)
				await _kill_player(arena)
				arena = await _press_restart(arena)
		1:
			# die first, check the dead player ignores input, then restart
			await _kill_player(arena)
			_release_all()
			for action in ["attack", "heavy_attack", "dodge", "weapon_switch", "character_ability", "guard"]:
				await _tap(action)
			_check_clean_state("while dead", true)
			arena = await _press_restart(arena)
		2:
			# pause while an ability/charge is running then restart from the pause menu
			_down("heavy_attack")
			await _tick(40)
			await _tap_esc()
			_up("heavy_attack")
			await _frames(4)
			if PlaytestSession.is_training():
				await _tap("move_down", true)
				Engine.time_scale = 0.25  # simulate a slow-motion scale still active when the player restarts
				await _tap("attack", true)  # Restart training
				await _frames(4)
				arena = await _wait_for_arena()
				_check_clean_state("pause->restart")
			else:
				await _tap_r()
				_note("PLAY pause R remains inert", tree.current_scene == arena and (arena.get("pause_menu") as Node).is_open())
				await _tap_esc()
	if arena != null:
		await _phase_fight(arena, 60)
		await _phase_random(arena, 60)
		menu = await _pause_to_menu(arena)
	var seconds := float(Time.get_ticks_msec() - started) / 1000.0
	var line := "SWEEP %-34s %5.1fs errors=%d stats=%s" % [_session_label, seconds, _error_count_for(_session_label), str(_stats).replace("\n", "")]
	print(line)
	report.append(line)
	_collect_totals()

var totals: Dictionary = {}
var report: Array[String] = []

func _collect_totals() -> void:
	for key in _stats:
		totals[key] = int(totals.get(key, 0)) + int(_stats[key])

func _error_count_for(label: String) -> int:
	var n := 0
	for f in failures:
		if f.begins_with("[%s]" % label):
			n += 1
	return n

## Both fighters start a real Play run without seeding unlock flags.
func run_play_mode_checks() -> void:
	_session_label = "play-mode select"
	for id: StringName in [&"ronin", &"kagari"]:
		PlaytestSession.intro_seen = true
		tree.change_scene_to_file(MENU_SCENE)
		var menu := await _wait_for_menu()
		if menu == null:
			return
		var arena := await _enter_arena(menu, id, false)
		_note("PLAY starts %s without unlocking" % id, arena != null)
		if arena == null:
			return
		var player: Node = arena.get("player")
		_note("PLAY applies %s kit" % id, player.get_meta("character_id", &"") == id)
		DirAccess.remove_absolute(CharacterRegistry.config_path)
	tree.change_scene_to_file(MENU_SCENE)
	var menu := await _wait_for_menu()
	if menu == null:
		return
	(menu.get("play_button") as Button).pressed.emit()
	await _frames(4)
	var sel: Node = menu.get("character_select")
	_note("Enter Lab opens the fighter select screen", sel.visible and PlaytestSession.is_lab())
	await _tap_esc()
	await _frames(4)
	_note("ESC closes the select screen back to the menu", not sel.visible and (menu.get("_box") as Control).visible)

## The arena scene opened on its own (F6 in the editor): no menu, default selection.
func run_direct_arena() -> void:
	_session_label = "direct arena"
	_stats.clear()
	PlaytestSession.intro_seen = true
	tree.change_scene_to_file("res://game/playtest/playtest_arena.tscn")
	var arena := await _wait_for_arena()
	if arena == null:
		return
	await _phase_spawn_and_refusal(arena)
	await _phase_fight(arena, 200)
	await _phase_random(arena, 200)
	await _phase_pause(arena, false, [])
	await _idle_check(arena, "direct arena")
	_check_clean_state("direct arena", true)
	menu_or_end(arena)

func menu_or_end(_arena: Node) -> void:
	_release_all()

func run_all() -> Dictionary:
	OS.add_logger(_catcher)
	_logger_installed = true
	var chars: Array = options.get("chars", CharacterRegistry.ids())
	var pairs: Array = options.get("pairs", PAIRS)
	var flavour := 0
	# isolate saves from the player's real profile
	var tag := String(options.get("tag", "main"))
	CharacterRegistry.config_path = "user://flow_sweep_character_%s.cfg" % tag
	WeaponRegistry.config_path = "user://flow_sweep_loadout_%s.cfg" % tag
	PlaytestLogger.log_dir = "user://flow_sweep_logs_%s" % tag
	DirAccess.remove_absolute(CharacterRegistry.config_path)
	DirAccess.remove_absolute(WeaponRegistry.config_path)
	var ids := WeaponRegistry.available_ids()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			_note("the sweep pairs %s with %s" % [ids[i], ids[j]], PAIRS.any(
				func(pair: Array) -> bool: return pair.has(String(ids[i])) and pair.has(String(ids[j]))))
	await run_play_mode_checks()
	if options.get("full", false) and options.get("tag", "main") == "ronin":
		await run_direct_arena()
	for c in chars:
		for pair in pairs:
			await run_session(StringName(c), pair, flavour, flavour % 2 == 0)
			flavour += 1
	if options.get("expect_coverage", true) and options.get("full", false):
		_note("coverage: weapon switch-cancel exercised", int(totals.get("switch_cancel", 0)) > 0)
		_note("coverage: charge release exercised", int(totals.get("log_weapon_charge_release", 0)) > 0)
		var fighters: Array = options.get("chars", CharacterRegistry.ids())
		if fighters.size() == 1 and CharacterRegistry.get_def(StringName(fighters[0])).has_ability():
			_note("coverage: ability used", int(totals.get("ability_used", 0)) > 0)
		_note("coverage: player died", int(totals.get("died", 0)) > 0)
	await _tick(5)
	_drain_errors()
	OS.remove_logger(_catcher)
	_logger_installed = false
	DirAccess.remove_absolute(CharacterRegistry.config_path)
	DirAccess.remove_absolute(WeaponRegistry.config_path)
	for file in DirAccess.get_files_at(PlaytestLogger.log_dir):
		DirAccess.remove_absolute("%s/%s" % [PlaytestLogger.log_dir, file])
	DirAccess.remove_absolute(PlaytestLogger.log_dir)
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	print("SWEEP TOTALS %s" % str(totals))
	return {"failures": failures, "checks": checks, "totals": totals, "report": report}
