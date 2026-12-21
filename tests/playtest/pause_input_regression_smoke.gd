extends SceneTree
## Direct-to-arena smoke using the viewport keyboard path and isolated player settings.
##   godot --headless --fixed-fps 60 --path . --script res://tests/playtest/pause_input_regression_smoke.gd

const ARENA := "res://game/playtest/playtest_arena.tscn"
var _checks := 0
var _failures: Array[String] = []
var _arena: Node
var _player: Node
var _pause: Node
var _lock_key: Key
var _enemy_id: int

func _initialize() -> void:
	call_deferred("_run")

func _check(id: String, condition: bool, detail: String = "") -> void:
	_checks += 1
	print("PAUSE_INPUT %s %s %s" % [id, "PASS" if condition else "FAIL", detail])
	if not condition:
		_failures.append(id)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _tap(code: Key) -> void:
	_key(code, true)
	await process_frame
	_key(code, false)
	await _frames(3)

func _id() -> int:
	return int(_arena.selector.get_locked_id())

func _test_legacy_f1() -> void:
	var legacy := ConfigFile.new()
	legacy.set_value(InputSettings.SECTION, "attack", KEY_F1)
	# Both overrides were valid before Light fell back to J. Restoring Guard to L in turn
	# displaces Heavy. The migration must remove the affected overrides, not unrelated ones.
	legacy.set_value(InputSettings.SECTION, "guard", KEY_J)
	legacy.set_value(InputSettings.SECTION, "heavy_attack", KEY_L)
	legacy.set_value(InputSettings.SECTION, "jump", KEY_X)
	legacy.set_value(InputSettings.SECTION, "target_switch", KEY_W) # separate, already-invalid duplicate
	legacy.set_value(InputSettings.PAD_SECTION, "guard", "b12")
	legacy.set_value("test", "sentinel", "keep me")
	_check("legacy-fixture-save", UserConfig.save(legacy, InputSettings.config_path) == OK)
	InputSettings.apply_saved()
	_check("legacy-f1-default", InputSettings.current_key("attack") == KEY_J and InputSettings.last_load_conflicts.has("attack"),
		"light=%s conflicts=%s" % [InputSettings.get_binding_text("attack"), str(InputSettings.last_load_conflicts)])
	var reloaded := ConfigFile.new()
	_check("legacy-migration", reloaded.load(InputSettings.config_path) == OK and not reloaded.has_section_key(InputSettings.SECTION, "attack"),
		"legacy F1 removed only from the isolated fixture")
	_check("legacy-f1-cascade-defaults", InputSettings.current_key("guard") == KEY_L and InputSettings.current_key("heavy_attack") == KEY_K,
		"guard=%s heavy=%s" % [InputSettings.get_binding_text("guard"), InputSettings.get_binding_text("heavy_attack")])
	_check("legacy-f1-cascade-persisted", not reloaded.has_section_key(InputSettings.SECTION, "guard") and not reloaded.has_section_key(InputSettings.SECTION, "heavy_attack"),
		"guard_on_disk=%s heavy_on_disk=%s" % [reloaded.has_section_key(InputSettings.SECTION, "guard"), reloaded.has_section_key(InputSettings.SECTION, "heavy_attack")])
	_check("legacy-unrelated-overrides", InputSettings.current_key("jump") == KEY_X and InputSettings.current_pad("guard") == "b12" and reloaded.get_value("test", "sentinel", "") == "keep me")
	InputSettings.apply_saved()
	_check("legacy-f1-reload-no-recurring-cascade", InputSettings.last_load_conflicts == ["target_switch"] and int(reloaded.get_value(InputSettings.SECTION, "target_switch", 0)) == KEY_W,
		"only preexisting unrelated duplicate remains on disk: %s" % str(InputSettings.last_load_conflicts))
	InputSettings.reset_to_defaults()

func _bind_f1_in_controls() -> void:
	await _tap(KEY_ESCAPE)
	_pause._controls_button.pressed.emit()
	await process_frame
	var controls: ControlsMenu = _pause.controls_menu
	var button: Button = controls._rows["attack"]["button"]
	button.pressed.emit()
	await process_frame
	await _tap(KEY_F1)
	_check("f1-ui-reservation", not controls.is_listening() and InputSettings.current_key("attack") == KEY_J and controls._status.text == "F1 is reserved for Quick Help",
		"light=%s status=%s" % [InputSettings.get_binding_text("attack"), controls._status.text])
	await _tap(KEY_ESCAPE)
	await _tap(KEY_ESCAPE)
	await _tap(KEY_F1)
	_check("f1-only-help", paused and _pause.quick_help.is_visible_in_tree() and _player.action_runner.current_action == null and not Input.is_action_pressed(&"attack"))
	# Light is the deliberate close button, not a combat input while reading the help.
	_key(KEY_J, true)
	await _frames(4)
	_check("help-close-no-stale-attack", not paused and _player.action_runner.current_action == null and not _player.collector.get_held(&"attack"))
	_key(KEY_J, false)
	await _frames(3)

func _test_lock() -> void:
	_key(_lock_key, true)
	await _frames(4)
	_check("lock-live-fixture", _id() == _enemy_id and Input.is_physical_key_pressed(_lock_key) and _player.collector.get_held(&"target_lock"))
	await _tap(KEY_F1)
	await _tap(KEY_F1)
	_check("help-preserves-live-held-lock", not paused and _id() == _enemy_id and _player.collector.get_held(&"target_lock"))
	_key(_lock_key, false)
	await _frames(4)
	_check("release-after-help", _id() == 0, "locked=%d" % _id())

	_key(_lock_key, true)
	await _frames(4)
	await _tap(KEY_F1)
	_key(_lock_key, false)
	await _frames(3)
	_check("help-freezes-selection", paused and _id() == _enemy_id and not Input.is_physical_key_pressed(_lock_key))
	await _tap(KEY_F1)
	_check("release-during-help", not paused and _id() == 0, "locked=%d" % _id())

	_key(_lock_key, true)
	await _frames(4)
	await _tap(KEY_F1)
	_key(_lock_key, false)
	_key(_lock_key, true)
	await _frames(3)
	await _tap(KEY_F1)
	_check("release-then-repress-inside-help", not paused and _id() == 0 and Input.is_physical_key_pressed(_lock_key),
		"locked=%d" % _id())
	_key(_lock_key, false)
	await _frames(3)

	await _tap(KEY_F1)
	_key(_lock_key, true)
	_key(KEY_W, true)
	await _frames(3)
	await _tap(KEY_F1)
	_check("held-in-help-does-not-acquire", not paused and _id() == 0 and not _player.collector.get_held(&"target_lock") and _player.collector.get_direction().y < 0,
		"lock=%d moves=%s" % [_id(), _player.collector.get_direction()])
	_key(_lock_key, false)
	_key(KEY_W, false)
	await _frames(3)

	# A different bound source keeping the same action down also survives rehydration.
	var extra := InputEventKey.new()
	extra.physical_keycode = KEY_U
	InputMap.action_add_event(&"target_lock", extra)
	_key(_lock_key, true)
	_key(KEY_U, true)
	await _frames(4)
	_check("fresh-lock-after-help", _id() == _enemy_id)
	await _tap(KEY_F1)
	_key(_lock_key, false)
	await _tap(KEY_F1)
	_check("other-held-source-retains-lock", _id() == _enemy_id and _player.collector.get_held(&"target_lock"))
	_key(KEY_U, false)
	await _frames(4)
	_check("last-source-release-clears-lock", _id() == 0)
	InputMap.action_erase_event(&"target_lock", extra)

	_key(_lock_key, true)
	await _frames(4)
	await _tap(KEY_ESCAPE)
	_key(_lock_key, false)
	await _frames(3)
	await _tap(KEY_ESCAPE)
	_check("regular-pause-release", not paused and _id() == 0)

func _test_help_mixed_sources() -> void:
	var extra := InputEventKey.new()
	extra.physical_keycode = KEY_U
	InputMap.action_add_event(&"target_lock", extra)

	# U starts only inside Help. It must not sustain Q's old lock after Q is let go.
	_key(_lock_key, true)
	await _frames(4)
	await _tap(KEY_F1)
	_key(KEY_U, true)
	await _tap(KEY_F1)
	_check("mixed-help-q-still-continues", not paused and _id() == _enemy_id)
	_key(_lock_key, false)
	await _frames(4)
	_check("mixed-help-new-u-does-not-sustain-q", _id() == 0 and not _player.collector.get_held(&"target_lock") and Input.is_physical_key_pressed(KEY_U),
		"locked=%d held=%s physical_u=%s" % [_id(), _player.collector.get_held(&"target_lock"), Input.is_physical_key_pressed(KEY_U)])
	_key(KEY_U, false)
	await _frames(4)

	# Inverse: release Q while Help is open, not U. Held-in-Help U must not eat the first fresh Q.
	_key(_lock_key, true)
	await _frames(4)
	await _tap(KEY_H)
	_check("mixed-help-h-alias", paused and _pause.quick_help.visible and _id() == _enemy_id)
	_key(KEY_U, true)
	_key(_lock_key, false)
	await _tap(KEY_H)
	_check("mixed-help-resume-no-new-held-source", not paused and _id() == 0 and not _player.collector.get_held(&"target_lock"),
		"locked=%d held=%s physical_u=%s" % [_id(), _player.collector.get_held(&"target_lock"), Input.is_physical_key_pressed(KEY_U)])
	_key(_lock_key, true)
	await _frames(4)
	_check("mixed-help-fresh-q-acquires-under-modal-u", _id() == _enemy_id and Input.is_physical_key_pressed(KEY_U), "locked=%d enemy=%d" % [_id(), _enemy_id])
	_key(_lock_key, false)
	await _frames(4)
	_check("mixed-help-fresh-q-release-clears", _id() == 0 and not _player.collector.get_held(&"target_lock"))
	_key(KEY_U, false)
	await _frames(4)

	# A complete U tap inside Help must be ignored; Q still has its ordinary release after Resume.
	_key(_lock_key, true)
	await _frames(4)
	await _tap(KEY_F1)
	await _tap(KEY_U)
	await _tap(KEY_F1)
	_check("mixed-help-modal-tap-keeps-old-q", not paused and _id() == _enemy_id and _player.collector.get_held(&"target_lock"))
	_key(_lock_key, false)
	await _frames(4)
	_check("mixed-help-modal-tap-not-latent", _id() == 0 and not _player.collector.get_held(&"target_lock"))
	InputMap.action_erase_event(&"target_lock", extra)

func _run() -> void:
	IsolatedUserConfig.begin("pause_input_regression")
	InputSettings.reset_to_defaults()
	_test_legacy_f1()
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = true
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 42
	_arena = (load(ARENA) as PackedScene).instantiate()
	root.add_child(_arena)
	current_scene = _arena
	await _frames(60)
	if _arena.grunts.is_empty():
		_check("arena-has-enemy", false, "no enemy spawned")
		_finish()
		return
	_player = _arena.player
	_pause = _arena.pause_menu
	_lock_key = InputSettings.current_key("target_lock") as Key
	var enemy: Node3D = _arena.grunts[0]
	_player.motor.global_position = Vector3.ZERO
	enemy.global_position = Vector3(0, 0, -3)
	enemy.set_physics_process(false)
	_enemy_id = int(enemy.get("stable_id"))
	await _frames(4)
	await _bind_f1_in_controls()
	await _test_lock()
	await _test_help_mixed_sources()

	_check("h-still-rebindable", InputSettings.set_binding("attack", KEY_H) == "")
	await _tap(KEY_H)
	_check("bound-h-attacks-not-help", not paused and not _pause.quick_help.visible and _player.action_runner.current_action != null)
	await _tap(KEY_F1)
	_check("f1-opens-with-h-rebound", paused and _pause.quick_help.visible)
	paused = false
	_arena.queue_free()
	_arena = null
	_player = null
	_pause = null
	await _frames(4)
	_finish()

func _finish() -> void:
	InputSettings.reset_to_defaults()
	IsolatedUserConfig.end()
	print("PAUSE_INPUT_REGRESSION checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(0 if _failures.is_empty() else 1)
