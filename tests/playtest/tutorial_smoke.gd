extends SceneTree

# Guided tutorial: the director walks every step in the real arena and each step completes only on the right
# gameplay event (wrong events leave it open or trigger the calm retry), the run ends on the completion card and
# stores tutorial_completed in the isolated config. Key prompts always show the CURRENT bindings: after a rebind
# the caps, text and hint show the new key and never the default; an unbound action says so.
#   godot --headless --path . --script res://tests/playtest/tutorial_smoke.gd

const ARENA := "res://game/playtest/playtest_arena.tscn"

var _fails := 0
var _checks := 0
var _quit_calls := 0
var _instance := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_fails += 1
		print("TUTORIAL_SMOKE FAIL ", label)

func _ticks(count: int) -> void:
	for i in count:
		await physics_frame

func _until(condition: Callable, max_ticks: int = 400) -> bool:
	for i in max_ticks:
		if condition.call():
			return true
		await physics_frame
	return condition.call()

func _boot() -> Node:
	var arena: Node = (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	for i in 300:
		await physics_frame
		if bool(arena.get("ready_ok")):
			break
	return arena

func _fresh() -> AshTutorialDirector:
	var arena: Node = await _boot()
	var director: AshTutorialDirector = arena.get("tutorial")
	director.step_delay_ticks = 0
	director.quit_action = func() -> void: _quit_calls += 1
	return director

func _id(director: AshTutorialDirector) -> String:
	return String(director.current_id())

func _hit(director: AshTutorialDirector, style: String) -> void:
	_instance += 1
	var target: Node = director.targets[0]
	target.hit_taken.emit(target, {"style_event": style, "attack_instance": _instance, "damage": 5.0})

func _damaged(director: AshTutorialDirector, outcome: String) -> void:
	director.player.damaged.emit({"outcome": outcome, "damage": 0.0})

## Emits `wrong` and asserts the step did not move, then emits `right` and asserts it advanced.
func _expect(director: AshTutorialDirector, id: String, wrong: Callable, right: Callable) -> void:
	_check(_id(director) == id, "at step %s (was %s)" % [id, _id(director)])
	if _id(director) != id:
		return
	if wrong.is_valid():
		wrong.call()
		_check(_id(director) == id, "%s: wrong event does not complete" % id)
	right.call()
	_check(_id(director) != id, "%s: right event completes" % id)

func _labels(node: Node, out: Array[String] = []) -> Array[String]:
	if node is AshKeyCap:
		out.append((node as AshKeyCap).label)
	for child in node.get_children():
		_labels(child, out)
	return out

func _all_strings(value: Variant, out: Array[String] = []) -> Array[String]:
	if value is String:
		out.append(value)
	elif value is Array:
		for v in value:
			_all_strings(v, out)
	elif value is Dictionary:
		for k in value:
			_all_strings(value[k], out)
	return out

func _run() -> void:
	IsolatedUserConfig.begin("tutorial_smoke")
	InputSettings.register_runtime_actions()
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.endless = false
	PlaytestSession.tutorial = true
	PlaytestSession.intro_seen = true
	_check(InputSettings.config_path.begins_with("user://iso_"), "config is isolated")
	_check(not GameSettings.tutorial_completed(), "tutorial_completed starts false")

	_check_data()

	var director: AshTutorialDirector = await _fresh()
	var arena: Node = director.arena
	var player: Node = director.player
	var total := director.steps.size()
	_check(total == AshTutorialSteps.count() and total >= 18, "all steps loaded (%d)" % total)
	_check(arena.get("grunts").is_empty() or director.targets.size() <= 1, "no wave spawned by the arena")
	_check(director.index == 0 and _id(director) == "move", "starts on step 1 (move)")
	_check(director.overlay.step_label.text == "STEP 1 / %d" % total, "progress label reads Step 1 / N")
	var started: Array[String] = []
	var completed: Array[String] = []
	director.step_started.connect(func(_i: int, id: StringName) -> void: started.append(String(id)))
	var seen_text := {}
	director.step_completed.connect(func(_i: int, id: StringName) -> void:
		completed.append(String(id))
		seen_text[String(id)] = director.overlay.done_label.text)

	# player is kept alive
	player.set("health", 5.0)
	await _ticks(3)
	_check(float(player.get("health")) >= float(player.get("max_health")) - 0.01, "player auto-heals")

	# 1 move: standing still does nothing, walking 4 m completes
	await _ticks(20)
	_check(_id(director) == "move", "move: standing still does not complete")
	var motor := player.get_node("Motor") as Node3D
	for i in 30:
		motor.global_position += Vector3(0.2, 0, 0)
		await physics_frame
	_check(_id(director) != "move", "move: walking completes")

	# 2 zoom: a real zoom key press completes (a different key does not)
	_check(_id(director) == "zoom", "at zoom")
	var other := InputEventKey.new()
	other.physical_keycode = KEY_Z
	other.pressed = true
	director._input(other)
	_check(_id(director) == "zoom", "zoom: unrelated key does not complete")
	var zoom := InputEventKey.new()
	zoom.physical_keycode = InputSettings.default_key("camera_zoom_in") as Key
	zoom.pressed = true
	director._input(zoom)
	_check(_id(director) != "zoom", "zoom: zoom key completes")

	# practice dummy present, passive
	await _until(func() -> bool: return director.targets.size() == 1)
	_check(director.targets.size() == 1, "light: a dummy is spawned")
	_check(int(arena.get("director").get("max_attackers")) == 0, "light: dummy is passive (0 attack tokens)")

	# 3 light x3: heavy hit ignored, two lights not enough, a late third restarts the count, three in time completes
	_check(_id(director) == "light", "at light")
	_hit(director, "heavy_neutral_hit")
	_hit(director, "light_opener_hit")
	_hit(director, "light_follow_hit")
	_check(_id(director) == "light", "light: two lights are not a chain")
	director.tick += 400
	_hit(director, "light_finish_hit")
	_check(_id(director) == "light", "light: a late third hit restarts the chain")
	_hit(director, "light_opener_hit")
	_hit(director, "light_follow_hit")
	_check(_id(director) != "light", "light: three quick hits complete")

	await _until(func() -> bool: return director.targets.size() == 1)
	await _expect(director, "heavy", func() -> void: _hit(director, "light_opener_hit"), func() -> void: _hit(director, "heavy_neutral_hit"))
	await _expect(director, "dash", func() -> void: _hit(director, "heavy_neutral_hit"), func() -> void: _hit(director, "dash_attack_hit"))
	await _expect(director, "jump", func() -> void: player.aerial_event.emit(&"slam_land", {}), func() -> void: player.aerial_event.emit(&"jump", {}))
	await _until(func() -> bool: return director.targets.size() == 1)
	await _expect(director, "launcher", func() -> void: player.aerial_event.emit(&"launcher", {}), func() -> void: player.aerial_event.emit(&"follow_jump", {}))
	await _expect(director, "air", func() -> void: _hit(director, "light_opener_hit"), func() -> void: _hit(director, "air_light_1_hit"))
	await _expect(director, "slam", func() -> void: player.aerial_event.emit(&"slam_start", {}), func() -> void: player.aerial_event.emit(&"slam_land", {}))

	# 10 dodge: the attacker is real; a hit is a calm retry (message, same step), a guard is not a dodge
	_check(_id(director) == "dodge", "at dodge")
	await _until(func() -> bool: return director.targets.size() == 1)
	_check(int(arena.get("director").get("max_attackers")) == 1, "dodge: one attacker allowed")
	var retries := director.retries
	_damaged(director, "guard")
	_check(_id(director) == "dodge", "dodge: a guard does not count")
	_damaged(director, "hit")
	_check(_id(director) == "dodge" and director.retries == retries + 1, "dodge: being hit retries the step")
	_check(director.overlay.hint_is_notice and director.overlay.hint_label.text.contains("hit you"), "dodge: calm notice says what went wrong")
	_check(director.targets.is_empty(), "dodge: attacker is reset")
	await _until(func() -> bool: return director.targets.size() == 1, 600)
	_check(director.targets.size() == 1, "dodge: attacker respawns after the retry")
	_damaged(director, "dodge")
	_check(_id(director) == "guard", "dodge: a dodge completes")
	_check(String(seen_text.get("dodge", "")).contains("took no damage"), "dodge: shows what you should have seen")

	await _until(func() -> bool: return director.targets.size() == 1, 600)
	await _expect(director, "guard", func() -> void: _damaged(director, "dodge"), func() -> void: _damaged(director, "guard"))
	await _until(func() -> bool: return director.targets.size() == 1, 600)
	_check(_id(director) == "perfect", "at perfect")
	_damaged(director, "guard")
	_check(_id(director) == "perfect" and director.overlay.hint_label.text.contains("tap guard just before it hits"), "perfect: ordinary guard explains itself and retries")
	await _until(func() -> bool: return director.targets.size() == 1, 600)
	_damaged(director, "perfect_guard")
	_check(_id(director) == "issen", "perfect: perfect guard completes")
	await _until(func() -> bool: return director.targets.size() == 1, 600)
	_check(_id(director) == "issen", "at issen")
	_damaged(director, "dodge")
	_check(_id(director) == "issen" and director.overlay.hint_label.text.contains("wait until the weapon is about to hit"), "issen: plain dodge retries with an explanation")
	await _until(func() -> bool: return director.targets.size() == 1, 600)
	player.issen_performed.emit("deflect", null)
	_check(_id(director) == "issen", "issen: a deflect is not a true Issen")
	player.issen_performed.emit("true", null)
	_check(_id(director) == "deflect", "issen: true Issen completes")

	# 14 deflect: a perfect guard alone schedules a retry (window to follow up), a follow-up inside it completes
	await _until(func() -> bool: return director.targets.size() == 1, 600)
	retries = director.retries
	_damaged(director, "perfect_guard")
	_check(_id(director) == "deflect" and director.retries == retries, "deflect: perfect guard alone gives time to follow up")
	await _ticks(50)
	_check(director.retries == retries + 1, "deflect: no follow-up in time retries the step")
	await _until(func() -> bool: return director.targets.size() == 1, 600)
	_damaged(director, "perfect_guard")
	player.weapon_log.emit("counter", {"weapon": "test"})
	_check(_id(director) == "chain", "deflect: counter after perfect guard completes")
	await _ticks(50)
	_check(_id(director) == "chain" and director.retries == retries + 1, "deflect: completed step is not retried later")

	# 15 chain Issen (optional)
	await _until(func() -> bool: return director.targets.size() == 2, 600)
	_check(director.targets.size() == 2 and int(arena.get("director").get("max_attackers")) == 2, "chain: two attackers")
	_check(director.overlay.tag_label.text == "OPTIONAL", "chain: marked optional")
	await _expect(director, "chain", func() -> void: player.issen_performed.emit("true", null), func() -> void: player.issen_chain.emit(2, "true", null))

	# 16 elite: attacks do not break it, a real break completes
	await _until(func() -> bool: return director.targets.size() == 1 and director.targets[0] is AshElite, 600)
	_check(_id(director) == "elite" and director.targets[0] is AshElite, "elite: an elite is spawned")
	var elite: AshElite = director.targets[0]
	_hit(director, "light_opener_hit")
	await _ticks(5)
	_check(_id(director) == "elite", "elite: ordinary hits do not complete")
	elite.add_posture(AshElite.MAX_POSTURE)
	await _until(func() -> bool: return _id(director) != "elite", 30)
	_check(_id(director) != "elite", "elite: posture break completes")

	# 17 absorb: a dummy, its death, then the absorb
	await _until(func() -> bool: return director.targets.size() == 1 and _id(director) == "absorb", 600)
	_check(_id(director) == "absorb", "at absorb")
	var souls: Node = arena.get("souls")
	var dummy: Node = director.targets[0]
	_hit(director, "light_opener_hit")
	_check(_id(director) == "absorb", "absorb: hitting the dummy does not complete")
	var first_text: String = director.overlay.text_label.text
	dummy.died.emit(dummy)
	_check(director.overlay.text_label.text != first_text and director.overlay.text_label.text.contains("soul"), "absorb: killing the dummy changes the prompt to absorb")
	_check(_id(director) == "absorb", "absorb: killing alone does not complete")
	souls.absorbed.emit(1, 6.0)
	_check(_id(director) != "absorb", "absorb: absorbing completes")

	# 18 / 19 lock on and switch
	await _until(func() -> bool: return director.targets.size() == 2 and _id(director) == "lock", 600)
	var selector: Node = arena.get("selector")
	_check(_id(director) == "lock", "at lock")
	selector.target_changed.emit({"locked_id": 0, "selected_id": 4})
	_check(_id(director) == "lock", "lock: selecting without locking does not complete")
	selector.target_changed.emit({"locked_id": 4, "selected_id": 4})
	_check(_id(director) == "switch_target", "lock: locking completes")
	selector.target_changed.emit({"locked_id": 4, "selected_id": 4})
	_check(_id(director) == "switch_target", "switch: same target does not complete")
	selector.target_changed.emit({"locked_id": 7, "selected_id": 7})
	_check(_id(director) != "switch_target", "switch: other target completes")

	# 20 weapon switch (skipped automatically with a single weapon)
	if _id(director) == "weapon":
		await _until(func() -> bool: return director.targets.size() == 1, 600)
		await _expect(director, "weapon", func() -> void: player.weapon_switch_denied.emit("cooldown"), func() -> void: player.weapon_switched.emit(1, null, false))
	else:
		print("TUTORIAL_SMOKE note: weapon step skipped (single weapon loadout)")
	_check(director.complete, "run reaches the completion card")
	_check(director.overlay.is_card_open and director.overlay.card.visible, "completion card is open")
	_check(director.overlay.retry_button != null and director.overlay.menu_button != null, "card has Retry and Back to menu")
	_check(GameSettings.tutorial_completed(), "tutorial_completed stored once finished")
	_check(completed.size() >= total - 2, "step_completed fired for the steps (%d)" % completed.size())
	director.overlay.menu_button.pressed.emit()
	_check(_quit_calls == 1, "Back to menu goes through quit_action")
	_check(director.targets.is_empty(), "targets cleared on completion")

	arena.queue_free()
	await _ticks(3)
	await _check_skip_quit_rebind()
	await _check_menu_and_arena()

	GameSettings.set_tutorial_completed(false)
	InputSettings.reset_to_defaults()
	PlaytestSession.tutorial = false
	IsolatedUserConfig.end()
	print("TUTORIAL_SMOKE %s checks=%d fails=%d" % ["PASSED" if _fails == 0 else "FAILED", _checks, _fails])
	quit(1 if _fails > 0 else 0)

func _check_data() -> void:
	var seen := {}
	for step in AshTutorialSteps.STEPS:
		var id := String(step.get("id", ""))
		_check(id != "" and not seen.has(id), "step id unique: %s" % id)
		seen[id] = true
		for field in ["title", "text", "see", "keys", "setup", "done", "hint"]:
			_check(step.has(field), "%s has %s" % [id, field])
		for item in step.get("keys", []):
			var name := String(item)
			_check(AshTutorialKeys.is_connector(name) or name == "move" or InputMap.has_action(name), "%s key action exists: %s" % [id, name])
	# No default key or button names are written into any text: the prompts must come from {action} tokens.
	var banned: Array[String] = ["Tab", "Space", "Pad A", "Pad B", "Pad X", "Pad Y", "LB", "RB", "L3", "R3"]
	for action in InputSettings.tracked_actions():
		var label := InputSettings.get_binding_text(action)
		if label.length() == 1 and label not in ["A", "I"]:  # "A" and "I" are ordinary English words
			banned.append(label)
	var rx := RegEx.new()
	for word in banned:
		rx.compile("\\b%s\\b" % word)
		for text in _all_strings(AshTutorialSteps.STEPS):
			if rx.search(text) != null:
				_check(false, "hard-coded key name '%s' in: %s" % [word, text.left(60)])
	for text in _all_strings(AshTutorialSteps.STEPS):
		for token in _tokens(text):
			_check(AshTutorialKeys.both(token) != "", "token {%s} resolves" % token)

func _tokens(text: String) -> Array[String]:
	var out: Array[String] = []
	var rx := RegEx.new()
	rx.compile("\\{([a-z_]+)\\}")
	for m in rx.search_all(text):
		out.append(m.get_string(1))
	return out

## Skip and quit keys, then the rebind rules: caps, text and hint follow the live InputMap.
func _check_skip_quit_rebind() -> void:
	var director: AshTutorialDirector = await _fresh()
	var overlay := director.overlay
	_quit_calls = 0
	var skip := InputEventKey.new()
	skip.physical_keycode = director.skip_key() as Key
	skip.pressed = true
	director._input(skip)
	_check(director.index == 1, "skip key moves to the next step")
	var quit := InputEventKey.new()
	quit.physical_keycode = director.quit_key() as Key
	quit.pressed = true
	director._input(quit)
	_check(_quit_calls == 1, "quit key quits")

	# default prompt for the light step
	director.skip_step()
	_check(_id(director) == "light", "at light for the rebind checks")
	AshTutorialKeys.last_device = AshTutorialKeys.DEVICE_UNKNOWN
	overlay._render()
	_check(not AshTutorialKeys.pad_mode(), "no pad connected: keyboard mode")
	_check(_labels(overlay.caps_box).has("J") and not _labels(overlay.caps_box).has("A"), "default caps show keyboard J only, no pad glyph")
	# fake gamepad input switches to pad glyphs only
	var stick_noise := InputEventJoypadMotion.new()
	stick_noise.axis = JOY_AXIS_LEFT_X
	stick_noise.axis_value = 0.1
	overlay._input(stick_noise)
	_check(not AshTutorialKeys.pad_mode(), "tiny stick noise does not switch to pad")
	var pad_press := InputEventJoypadButton.new()
	pad_press.button_index = JOY_BUTTON_A
	pad_press.pressed = true
	overlay._input(pad_press)
	await _ticks(2)
	_check(AshTutorialKeys.pad_mode(), "pad button switches to pad mode")
	_check(_labels(overlay.caps_box).has("A") and not _labels(overlay.caps_box).has("J"), "pad mode shows A only, no J (no mixed display)")
	_check(AshTutorialKeys.both("attack") == "pad A", "running text shows pad only")
	var key_press := InputEventKey.new()
	key_press.physical_keycode = KEY_J
	key_press.pressed = true
	overlay._input(key_press)
	await _ticks(2)
	_check(not AshTutorialKeys.pad_mode() and _labels(overlay.caps_box).has("J") and not _labels(overlay.caps_box).has("A"), "key press switches back to keyboard only")

	# rebind attack to H: caps, text and hint show H, never J
	_check(InputSettings.set_binding("attack", KEY_H) == "", "rebind attack to H")
	await _ticks(2)
	var caps := _labels(overlay.caps_box)
	_check(caps.has("H") and not caps.has("J"), "after rebind the key cap shows H and not J")
	_check(AshTutorialKeys.resolve("Press {attack}.") == "Press H.", "resolve uses the new key (keyboard only)")
	overlay.show_hint(String(director.current().get("hint", "")))
	_check(overlay.hint_label.text.contains("H") and not overlay.hint_label.text.contains(" J"), "hint shows H, not J")
	# rebind again while the hint is on screen: it updates by itself
	_check(InputSettings.set_binding("attack", KEY_G) == "", "rebind attack to G mid-step")
	await _ticks(2)
	_check(_labels(overlay.caps_box).has("G") and not _labels(overlay.caps_box).has("H"), "mid-step rebind updates the cap")
	_check(overlay.hint_label.text.contains("G") and not overlay.hint_label.text.contains("H or"), "mid-step rebind updates the visible hint")
	# gamepad button
	InputSettings.set_pad_binding("attack", JOY_BUTTON_DPAD_DOWN)
	overlay._input(pad_press)
	await _ticks(2)
	_check(_labels(overlay.caps_box).has("D-Pad Down") and not _labels(overlay.caps_box).has("A"), "pad rebind shows D-Pad Down not A")
	# a different action's rebind shows too (dodge on the dash step)
	InputSettings.set_binding("dodge", KEY_V)
	overlay._input(key_press)
	director.skip_step()
	director.skip_step()
	_check(_id(director) == "dash", "at dash")
	_check(_labels(overlay.caps_box).has("V") and not _labels(overlay.caps_box).has("F"), "dodge cap follows the rebind")

	# unbound: says so, points to CONTROLS & SETTINGS, caps show NOT BOUND
	InputMap.action_erase_events("heavy_attack")
	InputSettings.revision += 1
	director.skip_step()
	director.skip_step()
	director.skip_step()
	director._start_step(3)
	await _ticks(2)
	_check(_id(director) == "heavy", "at heavy")
	_check(_labels(overlay.caps_box).has("NOT BOUND"), "unbound action shows NOT BOUND")
	_check(overlay.hint_label.text.contains("CONTROLS & SETTINGS"), "unbound action points to CONTROLS & SETTINGS")
	_check(AshTutorialKeys.resolve("{heavy_attack}").contains("CONTROLS & SETTINGS"), "token text says it is unbound")

	# the tutorial's own skip key moves away when a gameplay action takes it
	InputSettings.reset_to_defaults()
	InputSettings.register_runtime_actions()
	var default_skip := director.skip_key()
	_check(default_skip == KEY_N, "skip key is N by default")
	InputSettings.set_binding("weapon_switch", KEY_N)
	_check(director.skip_key() != KEY_N, "skip key steps aside when N is rebound to an action")
	InputSettings.reset_to_defaults()
	for i: int in director.steps.size():
		director.skip_step()
	var recap := overlay.find_child("Recap", true, false) as Label
	_check(director.complete and recap != null and "0 lessons completed" in recap.text and "skipped" in recap.text,
		"skipping lessons finishes without claiming mastery")
	director.arena.queue_free()
	await _ticks(3)

## Menu button with NEW tag, pressing it starts a real tutorial arena, Restart tutorial in the pause menu, and a plain
## Training start does not start the tutorial.
func _check_menu_and_arena() -> void:
	GameSettings.set_tutorial_completed(false)
	var menu: Node = (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _ticks(3)
	var button: Button = menu.tutorial_button
	_check(button != null and button.text == "TUTORIAL", "main menu has a TUTORIAL button")
	_check(menu.new_tag != null and menu.new_tag.visible, "NEW tag shown until completed")
	menu.queue_free()
	await _ticks(2)
	GameSettings.set_tutorial_completed(true)
	var menu2: Node = (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu2)
	await _ticks(3)
	_check(not menu2.new_tag.visible, "NEW tag hidden once completed")
	PlaytestSession.tutorial = false
	menu2.tutorial_button.pressed.emit()
	await _ticks(10)
	_check(PlaytestSession.tutorial and PlaytestSession.mode == PlaytestSession.Mode.TRAINING, "TUTORIAL sets the tutorial session")
	var arena: Node = current_scene
	_check(arena != null and arena.get("tutorial") != null, "the arena started a tutorial director")
	if arena != null and arena.get("tutorial") != null:
		var found := false
		var pause_menu: Node = arena.get("pause_menu")
		for b in pause_menu.find_children("*", "Button", true, false):
			if (b as Button).text == "RESTART TUTORIAL":
				found = true
		_check(found, "pause menu offers Restart tutorial")
	if arena != null:
		arena.queue_free()
	await _ticks(3)
	# a plain Training start clears the flag
	PlaytestSession.tutorial = true
	var menu3: Node = (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu3)
	await _ticks(3)
	# `_start` is guarded by the same persisted loadout boundary as a real Training run.
	CharacterRegistry.select(CharacterRegistry.selected())
	menu3.set("_pending_character_id", CharacterRegistry.selected())
	var training_ids: Array = []
	for def in WeaponRegistry.load_loadout().slots:
		if def != null:
			training_ids.append(String(def.id))
	menu3.set("_confirmed_loadout_ids", training_ids)
	menu3.set("_run_loadout_confirmed", true)
	menu3._start(PlaytestSession.Mode.TRAINING)
	await _ticks(10)
	_check(not PlaytestSession.tutorial, "starting Training clears the tutorial flag")
	_check(current_scene != null and current_scene.get("tutorial") == null, "plain Training has no tutorial director")
	if current_scene != null:
		current_scene.queue_free()
	await _ticks(3)
