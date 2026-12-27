class_name AshTutorialDirector
extends Node
## Runs the guided tutorial inside the real arena (PlaytestSession.tutorial). It owns an ordered list of steps
## (AshTutorialSteps), shows each as an instruction with big key caps, spawns the practice targets the step needs
## (a passive dummy, a single telegraphing grunt, an elite) and advances only when the player really does the thing:
## completion is read from gameplay signals (hits, aerial events, guard outcomes, Issen, souls, target lock...).
##
## Observer only: combat code is untouched. It reads signals, spawns and removes enemies through the arena, keeps the
## player topped up (tutorial attackers never kill) and writes `tutorial_completed` once at the end.

signal step_started(index: int, id: StringName)
signal step_completed(index: int, id: StringName)
signal step_skipped(index: int, id: StringName)
signal finished

const HINT_TICKS := 480
const SPAWN_COOLDOWN_TICKS := 40
const RETRY_PAUSE_TICKS := 90
const SPAWN_DISTANCE := 3.6
const SPAWN_LIMIT := 9.0
const KEEP_ALIVE_BELOW := 0.4

var arena: Node
var player: Node
var overlay: AshTutorialOverlay
var steps: Array[Dictionary] = AshTutorialSteps.STEPS
var index := -1
var complete := false
var tick := 0
## Ticks between finishing a step and starting the next (the "STEP COMPLETE" beat). Tests set 0.
var step_delay_ticks := 150
## Called by quit(); the arena's way back to the menu. Tests replace it.
var quit_action := Callable()
var targets: Array = []
var _setup := ""
var _transition := -1
var _spawn_cooldown := 0
var _idle := 0
var _hits := 0
var _last_hit_tick := -100000
var _last_instance := -1
var _moved := 0.0
var _last_pos := Vector3.INF
var _dummy_killed := false
var _lock_prev := 0
var _pad_hold := -1.0
var _skip_count := 0
var _completed_count := 0
## Scheduled calm failure: {"due": tick, "msg": String}, cleared when the step completes.
var _pending_fail: Dictionary = {}
var retries := 0
var _soul_seen := false
var _kill_tick := 0

## Wires the director to a ready arena (player, souls, selector exist). Starts step 1.
func bind(p_arena: Node) -> void:
	arena = p_arena
	player = arena.get("player")
	quit_action = Callable(arena, "_to_menu")
	overlay = AshTutorialOverlay.new()
	add_child(overlay)
	overlay.retry_requested.connect(func() -> void: arena.call("restart"))
	overlay.menu_requested.connect(func() -> void: quit_action.call())
	player.connect("damaged", func(result: Dictionary) -> void: report(&"damaged", {"outcome": String(result.get("outcome", ""))}))
	player.connect("issen_performed", func(kind: String, _t: Node) -> void: report(&"issen", {"kind": kind}))
	player.connect("issen_chain", func(_n: int, _k: String, _t: Node) -> void: report(&"issen_chain"))
	player.connect("aerial_event", func(kind: StringName, _d: Dictionary) -> void: report(&"aerial", {"kind": String(kind)}))
	player.connect("weapon_switched", func(_s: int, _d: Variant, _c: bool) -> void: report(&"weapon_switched"))
	player.connect("weapon_log", func(event: String, _d: Dictionary) -> void:
		if event == "counter":
			report(&"issen", {"kind": "counter"}))
	var souls: Node = arena.get("souls")
	if souls != null:
		souls.connect("absorbed", func(_n: int, _h: float) -> void: report(&"absorbed"))
	var selector: Node = arena.get("selector")
	if selector != null:
		selector.connect("target_changed", _on_target_changed)
	_start_step(0)

# ------------------------------------------------------------------ steps

func current() -> Dictionary:
	return steps[index] if index >= 0 and index < steps.size() else {}

func current_id() -> StringName:
	return StringName(String(current().get("id", "")))

func _available(step: Dictionary) -> bool:
	if String(step.get("needs", "")) == "two_weapons":
		var loadout: Variant = player.get("weapon_loadout") if player != null else null
		var n := 0
		if loadout is WeaponLoadout:
			for def in (loadout as WeaponLoadout).slots:
				if def != null:
					n += 1
		return n >= 2
	return true

func _start_step(i: int) -> void:
	while i < steps.size() and not _available(steps[i]):
		i += 1
	if i >= steps.size():
		_finish()
		return
	index = i
	_transition = -1
	_idle = 0
	_hits = 0
	_last_hit_tick = -100000
	_last_instance = -1
	_moved = 0.0
	_last_pos = Vector3.INF
	_dummy_killed = false
	_pending_fail = {}
	var step := steps[i]
	_apply_setup(String(step.get("setup", "none")))
	overlay.show_step(i, steps.size(), step)
	_warn_unbound(step)
	step_started.emit(i, current_id())

func _complete_step() -> void:
	if _transition >= 0 or complete:
		return
	var id := current_id()
	_pending_fail = {}
	overlay.hide_hint()
	overlay.show_done(String(current().get("see", "")))
	_completed_count += 1
	step_completed.emit(index, id)
	if step_delay_ticks <= 0:
		_start_step(index + 1)
	else:
		_transition = step_delay_ticks

## A step whose key is not bound cannot be done: say so at once and point to the settings.
func _warn_unbound(step: Dictionary) -> void:
	var missing := AshTutorialKeys.unbound_in(step.get("keys", []))
	if missing.is_empty():
		return
	var names: PackedStringArray = []
	for a in missing:
		names.append("Move" if a == "move" else InputSettings.friendly_name(a))
	overlay.show_notice("%s is not bound to any key or button. Set it in CONTROLS & SETTINGS (main menu), or skip this step." % ", ".join(names), 600.0)

## Calm failure: tell the player what went wrong, then reset the step (targets respawn, counters clear).
func retry_step(message: String) -> void:
	if complete or _transition >= 0:
		return
	retries += 1
	_pending_fail = {}
	_hits = 0
	_idle = 0
	_last_instance = -1
	_clear_targets()
	_spawn_cooldown = RETRY_PAUSE_TICKS
	overlay.set_progress_note("")
	overlay.show_notice(message)

## Skip key: moves on at once. Ignored during the completion card.
func skip_step() -> void:
	if complete or index < 0:
		return
	if _transition < 0:
		_skip_count += 1
		step_skipped.emit(index, current_id())
	_start_step(index + 1)

func quit() -> void:
	if quit_action.is_valid():
		quit_action.call()

func _finish() -> void:
	complete = true
	index = steps.size()
	_clear_targets()
	_set_attackers(0)
	GameSettings.set_tutorial_completed(true)
	var collector: Node = player.get("collector") if player != null else null
	if collector != null and collector.has_method("set_input_gated"):
		collector.call("set_input_gated", true)
	var recap := AshTutorialSteps.COMPLETION_RECAP
	if _skip_count > 0 or _completed_count < steps.size():
		recap = "%d lessons completed · %d skipped. Replay the tutorial from the main menu to practice." % [_completed_count, _skip_count]
	overlay.show_completion(recap)
	finished.emit()

# ------------------------------------------------------------------ completion events

## Entry point for every observed gameplay event. Completes the current step when it is the one it waits for.
func report(kind: StringName, data: Dictionary = {}) -> void:
	if complete or index < 0 or index >= steps.size() or _transition >= 0:
		return
	var done: Dictionary = steps[index]["done"]
	if StringName(String(done["on"])) != kind:
		if kind == &"damaged":
			_on_wrong_outcome(String(data.get("outcome", "")))
		return
	match kind:
		&"hit":
			if not hit_matches(String(done["match"]), String(data.get("style", ""))):
				return
			var instance := int(data.get("instance", 0))
			if instance > 0 and instance == _last_instance:
				return  # one swing counts once even when it hits twice
			_last_instance = instance
			if tick - _last_hit_tick > int(done.get("window", 60)):
				if _hits > 0 and steps[index].has("fail_window"):
					overlay.show_notice(String(steps[index]["fail_window"]), 4.0)
				_hits = 0
			_last_hit_tick = tick
			_hits += 1
			_idle = 0
			var need := int(done.get("count", 1))
			overlay.set_progress_note("%d / %d" % [mini(_hits, need), need] if need > 1 else "")
			if _hits < need:
				return
		&"aerial":
			if String(data.get("kind", "")) != String(done["kind"]):
				return
		&"damaged":
			if not (done["outcomes"] as Array).has(String(data.get("outcome", ""))):
				_on_wrong_outcome(String(data.get("outcome", "")))
				return
		&"issen":
			if not (done["kinds"] as Array).has(String(data.get("kind", ""))):
				return
	_complete_step()

## The player did something else than the step asks: explain and retry, using the step's `fail` table.
func _on_wrong_outcome(outcome: String) -> void:
	var table: Dictionary = steps[index].get("fail", {})
	if not table.has(outcome):
		return
	var entry: Variant = table[outcome]
	var message := String(entry[0]) if entry is Array else String(entry)
	var delay := int(entry[1]) if entry is Array else 0
	if delay <= 0:
		retry_step(message)
	elif _pending_fail.is_empty():
		_pending_fail = {"due": tick + delay, "msg": message}

## Which hit events a step's `match` accepts (style_event names: light_opener_hit, air_light_1_hit, ...).
static func hit_matches(rule: String, style: String) -> bool:
	match rule:
		"air":
			return style.begins_with("air_") or style.begins_with("slam")
		"light":
			return style.contains("light") and not style.begins_with("air_")
		"heavy":
			return style.contains("heavy")
		"dash":
			return style.contains("dash_attack")
	return false

func _on_enemy_hit(_enemy: Variant, event: Dictionary) -> void:
	report(&"hit", {"style": String(event.get("style_event", "")), "instance": int(event.get("attack_instance", 0))})

func _on_enemy_died(enemy: Variant = null) -> void:
	if String(current().get("setup", "")) == "dummy_kill" and targets.has(enemy):
		_dummy_killed = true
		_soul_seen = false
		_kill_tick = tick
		overlay.set_text(String(current().get("prompt2", "")))

func _on_target_changed(snapshot: Dictionary) -> void:
	var locked := int(snapshot.get("locked_id", 0))
	if locked > 0 and _lock_prev == 0:
		report(&"lock")
	elif locked > 0 and _lock_prev > 0 and locked != _lock_prev:
		report(&"lock_switch")
	_lock_prev = locked

# ------------------------------------------------------------------ targets

func _desired(setup: String) -> int:
	match setup:
		"dummy", "attacker", "elite":
			return 1
		"dummy_kill":
			return 0 if _dummy_killed else 1
		"two_dummies", "two_attackers":
			return 2
	return 0

func _kind(setup: String) -> StringName:
	return &"elite" if setup == "elite" else &"grunt"

func _apply_setup(setup: String) -> void:
	if setup != _setup:
		_clear_targets()
		_setup = setup
	match setup:
		"attacker", "elite":
			_set_attackers(1)
		"two_attackers":
			_set_attackers(2)
		_:
			_set_attackers(0)
	_spawn_cooldown = 0

## The grunt director hands out attack tokens: 0 tokens means every grunt only circles (a passive dummy).
func _set_attackers(count: int) -> void:
	var director: Node = arena.get("director")
	if director != null:
		director.set("max_attackers", count)
		if director.has_method("reset"):
			director.call("reset")

func _clear_targets() -> void:
	for t in targets:
		if is_instance_valid(t):
			arena.call("despawn_enemy", t)
	targets.clear()

func _spawn_position(slot: int, count: int) -> Vector3:
	var motor := player.get_node("Motor") as Node3D
	var base := motor.global_position
	base.y = 0.0
	var forward: Vector3 = -(player.get("camera_back") as Vector3)
	var right: Vector3 = player.get("camera_right")
	var side := right * ((float(slot) - float(count - 1) * 0.5) * 2.6)
	var pos := base + forward * SPAWN_DISTANCE + side
	if Vector2(pos.x, pos.z).length() > SPAWN_LIMIT:
		pos = base - forward * SPAWN_DISTANCE + side
	var flat := Vector2(pos.x, pos.z)
	if flat.length() > SPAWN_LIMIT:
		flat = flat.normalized() * SPAWN_LIMIT
	return Vector3(flat.x, 0.0, flat.y)

func _ensure_targets() -> void:
	targets = targets.filter(func(t: Variant) -> bool: return is_instance_valid(t) and bool((t as Object).get("alive")))
	var want := _desired(_setup)
	if _spawn_cooldown > 0:
		_spawn_cooldown -= 1
	# A dummy killed for the absorb step: when its soul faded unabsorbed, bring a new one.
	if _dummy_killed and _setup == "dummy_kill":
		var souls: Node = arena.get("souls")
		var open_souls := souls != null and not (souls.get("rules") as AshSoulRules).souls.is_empty()
		_soul_seen = _soul_seen or open_souls
		var gone := _soul_seen and not open_souls
		var never_came := not _soul_seen and tick - _kill_tick > 180
		if (gone or never_came) and not bool(player.get("absorbing")):
			_dummy_killed = false
			_soul_seen = false
			overlay.set_text("")
			overlay.show_notice("The soul faded: souls only last a few seconds. Another dummy is coming, try again.")
	while targets.size() < want and _spawn_cooldown <= 0:
		var enemy: Node = arena.call("spawn_enemy", _kind(_setup), _spawn_position(targets.size(), want))
		if enemy == null:
			break
		targets.append(enemy)
		if _setup in ["dummy", "dummy_kill", "two_dummies"]:
			enemy.set("_strafe_sign", 0.0)  # a dummy holds its ground instead of circling
		if enemy.has_signal("hit_taken") and not enemy.is_connected("hit_taken", _on_enemy_hit):
			enemy.connect("hit_taken", _on_enemy_hit)
		if enemy.has_signal("died") and not enemy.is_connected("died", _on_enemy_died):
			enemy.connect("died", _on_enemy_died)
		_spawn_cooldown = SPAWN_COOLDOWN_TICKS
	if _setup in ["dummy", "two_dummies", "elite"]:
		for t in targets:
			var receiver: Variant = (t as Node).get("receiver")
			if receiver != null and float(receiver.health) < float(receiver.max_health) * KEEP_ALIVE_BELOW:
				receiver.health = receiver.max_health  # practice targets in these steps never die

# ------------------------------------------------------------------ frame

func _physics_process(_delta: float) -> void:
	if arena == null or player == null or not is_instance_valid(player):
		return
	tick += 1
	_keep_player_alive()
	if complete:
		return
	if _transition >= 0:
		_transition -= 1
		if _transition < 0:
			_start_step(index + 1)
		return
	if not _pending_fail.is_empty() and tick >= int(_pending_fail["due"]):
		retry_step(String(_pending_fail["msg"]))
	_ensure_targets()
	_poll_move()
	_poll_break()
	_idle += 1
	if _idle == HINT_TICKS:
		overlay.show_hint(String(current().get("hint", "")))

## Tutorial attackers never kill: the player is topped up every tick, so a single hit never reaches zero.
func _keep_player_alive() -> void:
	var hp := float(player.get("health"))
	var max_hp := float(player.get("max_health"))
	if hp < max_hp and hp > 0.0:
		player.set("health", max_hp)

func _poll_move() -> void:
	if String(current().get("done", {}).get("on", "")) != "moved":
		return
	var motor := player.get_node("Motor") as Node3D
	var pos := motor.global_position
	pos.y = 0.0
	if _last_pos.is_finite():
		_moved += pos.distance_to(_last_pos)
	_last_pos = pos
	if _moved > 0.0:
		var need := float(current()["done"]["meters"])
		overlay.set_progress_note("%d / %d m" % [int(minf(_moved, need)), int(need)])
		if _moved >= need:
			_complete_step()

func _poll_break() -> void:
	if String(current().get("done", {}).get("on", "")) != "broken":
		return
	for t in targets:
		if t is AshElite and (t as AshElite).state == AshGrunt.State.STAGGER:
			_complete_step()
			return
		if t is AshElite:
			overlay.set_progress_note("POSTURE %d%%" % int(100.0 * (t as AshElite).posture / AshElite.MAX_POSTURE))

func _process(delta: float) -> void:
	if _pad_hold >= 0.0:
		_pad_hold += delta
		if _pad_hold >= AshTutorialSteps.QUIT_HOLD_SECONDS:
			_pad_hold = -1.0
			quit()

func skip_key() -> int:
	return AshTutorialKeys.free_key(AshTutorialSteps.SKIP_KEY_CANDIDATES)

func quit_key() -> int:
	return AshTutorialKeys.free_key(AshTutorialSteps.QUIT_KEY_CANDIDATES)

func _input(event: InputEvent) -> void:
	if complete or arena == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		var code: int = key.physical_keycode if key.physical_keycode != 0 else key.keycode
		if code == skip_key():
			skip_step()
			get_viewport().set_input_as_handled()
			return
		if code == quit_key():
			# Mark handled first: quit() leaves the scene, after which this node has no viewport.
			get_viewport().set_input_as_handled()
			quit()
			return
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == AshTutorialSteps.SKIP_PAD \
			and not AshTutorialKeys.pad_in_use(AshTutorialSteps.SKIP_PAD):
		if event.pressed:
			_pad_hold = 0.0
		elif _pad_hold >= 0.0:
			_pad_hold = -1.0
			skip_step()
	if event.is_pressed() and not event.is_echo() and (event.is_action_pressed("camera_zoom_in") or event.is_action_pressed("camera_zoom_out")):
		report(&"zoom")
