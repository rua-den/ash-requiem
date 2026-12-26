extends SmokeBase
## Real Campaign arenas loaded from isolated checkpoint fixtures. Physical inputs are sent through the SceneTree.

const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const HUD := preload("res://game/ui/playtest_hud.gd")
const FOUNDRY := preload("res://game/campaign/bragor/route/foundry_floor.gd")
const GROVE := preload("res://game/campaign/gharoth/route/grove_floor.gd")
const ACTION := AshCampaignInteract.ACTION
const REBOUND := KEY_N

func _run() -> void:
	IsolatedUserConfig.begin("campaign_interact")
	InputSettings.apply_saved()
	_bindings()
	var forge_path: String = "user://campaign-interact-foundry-%d.cfg" % OS.get_process_id()
	var grove_path: String = "user://campaign-interact-grove-%d.cfg" % OS.get_process_id()
	BragorChapter.save_path = forge_path
	BragorChapter.run = BragorChapter.Run.new(forge_path)
	_check(BragorChapter.run.start_new(), "isolated Foundry checkpoint")
	for room: int in BragorChapter.Run.ACTORS.size():
		var ids: Array = BragorChapter.Run.ACTORS[room]
		for i: int in ids.size():
			_check(BragorChapter.run.accept_actor(room, ids[i], i == ids.size() - 1), "seed repaired room for the input test")
	await _exercise(6, FOUNDRY.ANVIL, forge_path, "mark_seen", "IV anvil")
	GharothChapter.save_path = grove_path
	GharothChapter.run = GharothChapter.Run.new(grove_path)
	_check(GharothChapter.run.start_new() and GharothChapter.run.clear_demo() and GharothChapter.run.free_first_cart(),
		"isolated Supply Road checkpoint")
	await _exercise(8, GROVE.REPAIR, grove_path, "road", "VI road")
	for path: String in [forge_path, grove_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	BragorChapter.reset()
	GharothChapter.reset()
	BragorChapter.save_path = BragorChapter.Run.DEFAULT_SAVE_PATH
	GharothChapter.save_path = GharothChapter.Run.DEFAULT_SAVE_PATH
	CampaignBook.reset()
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	InputSettings.reset_to_defaults()
	IsolatedUserConfig.end()
	_finish("CAMPAIGN_INTERACT")

func _bindings() -> void:
	var legacy: ConfigFile = ConfigFile.new()
	legacy.set_value("keys", "heavy_attack", KEY_G)
	legacy.set_value("pad", "heavy_attack", "b%d" % JOY_BUTTON_DPAD_DOWN)
	_check(legacy.save(InputSettings.config_path) == OK, "isolated legacy controls saved")
	InputSettings.apply_saved()
	_check(InputSettings.current_key("heavy_attack") == KEY_G
		and InputSettings.current_pad("heavy_attack") == "b%d" % JOY_BUTTON_DPAD_DOWN,
		"old Heavy bindings keep both inputs")
	_check(InputSettings.current_key(ACTION) != KEY_G and InputSettings.current_key(ACTION) != 0
		and InputSettings.current_pad(ACTION) != "b%d" % JOY_BUTTON_DPAD_DOWN and not InputSettings.current_pad(ACTION).is_empty(),
		"world interaction gets free fallback bindings")
	InputSettings.reset_to_defaults()
	_check(InputSettings.current_key(ACTION) == KEY_G and InputSettings.current_pad(ACTION) == "b%d" % JOY_BUTTON_DPAD_DOWN,
		"default world interaction is G or D-Pad Down")
	_rebind_combat()
	_check(InputSettings.set_binding(ACTION, KEY_SPACE) == "jump"
		and InputSettings.set_binding(ACTION, KEY_ENTER) == "Menu Confirm"
		and InputSettings.set_pad_binding(ACTION, JOY_BUTTON_LEFT_STICK) == "jump"
		and InputSettings.set_pad_binding(ACTION, JOY_BUTTON_A) == "attack",
		"the binding editor refuses Jump, Confirm and Attack conflicts")
	_check(InputSettings.set_binding(ACTION, REBOUND).is_empty(), "rebind world interaction")
	InputSettings.apply_saved()
	_check(InputSettings.current_key(ACTION) == REBOUND and InputSettings.current_key("jump") == KEY_SPACE,
		"saved rebind leaves Jump alone")
	AshTutorialKeys.last_device = AshTutorialKeys.DEVICE_PAD
	_check(AshCampaignInteract.label().contains("D-Pad Down"), "gamepad help names the active button")
	AshTutorialKeys.last_device = AshTutorialKeys.DEVICE_KEYBOARD

func _rebind_combat() -> void:
	var down_id: String = "b%d" % JOY_BUTTON_DPAD_DOWN
	_check(InputSettings.set_binding("heavy_attack", KEY_G).is_empty(), "Heavy can take the default Interact key")
	var relocated_key: int = InputSettings.current_key(ACTION)
	_check(InputSettings.current_key("heavy_attack") == KEY_G and relocated_key != KEY_G and relocated_key != 0
		and InputSettings.current_pad(ACTION) == down_id, "relocating the key leaves Interact's pad binding in place")
	_check(InputSettings.set_pad_binding("heavy_attack", JOY_BUTTON_DPAD_DOWN).is_empty(),
		"Heavy can take the default Interact pad button")
	var relocated_pad: String = InputSettings.current_pad(ACTION)
	_check(InputSettings.current_pad("heavy_attack") == down_id and relocated_pad != down_id and not relocated_pad.is_empty()
		and InputSettings.current_key(ACTION) == relocated_key, "relocating the pad button leaves Interact's key in place")
	_check(InputSettings.set_binding(ACTION, KEY_G) == "heavy_attack"
		and InputSettings.set_pad_binding(ACTION, JOY_BUTTON_DPAD_DOWN) == "heavy_attack",
		"Interact cannot take Heavy's key or pad button")
	var saved: ConfigFile = ConfigFile.new()
	_check(saved.load(InputSettings.config_path) == OK and saved.get_value("keys", ACTION, 0) == relocated_key
		and saved.get_value("pad", ACTION, "") == relocated_pad
		and saved.get_value("keys", "heavy_attack", 0) == KEY_G and saved.get_value("pad", "heavy_attack", "") == down_id,
		"each successful rebind saves the combat and relocated Interact bindings together")
	InputSettings.reset_to_defaults()

func _exercise(stage: int, at: Vector3, path: String, flag: String, label: String) -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.intro_seen = true
	var arena: Node3D = ARENA.instantiate()
	arena.campaign_stage = stage
	_physical(REBOUND, true)
	root.add_child(arena)
	current_scene = arena
	var run: RefCounted = arena._campaign_route.run
	var motor: CharacterBody3D = arena.player.motor
	var original: String = FileAccess.get_sha256(path)
	_place(motor, at + Vector3.BACK * 3.4)
	await _frames(28)
	_place(motor, at)
	await _frames(12)
	_check(not run.get(flag) and FileAccess.get_sha256(path) == original, label + " held through entry and approach writes nothing")
	_physical(REBOUND, false)
	await _frames(3)
	var floor_y: float = motor.global_position.y
	_physical(KEY_SPACE, true)
	await _frames(6)
	var jumped: bool = motor.global_position.y > floor_y + 0.12
	_physical(KEY_SPACE, false)
	await _frames(55)
	_check(jumped and not run.get(flag) and FileAccess.get_sha256(path) == original, label + " physical Jump moves Kane without writing")
	await _tap_physical(KEY_G)
	_check(not run.get(flag) and FileAccess.get_sha256(path) == original, label + " the old G binding writes nothing")
	_physical(KEY_G, true)
	await _frames(2)
	_check(InputSettings.set_binding(ACTION, KEY_G).is_empty(), label + " can rebind while a key is down")
	await _frames(3)
	_check(not run.get(flag) and FileAccess.get_sha256(path) == original, label + " rebinding a held key is not a fresh press")
	_physical(KEY_G, false)
	_check(InputSettings.set_binding(ACTION, REBOUND).is_empty(), label + " returns to the explicit rebind")
	await _frames(3)
	await _tap_physical(KEY_F1)
	_check(paused and HUD.controls_text().contains("N Interact") and HUD.controls_text().contains("Absorb Souls")
		and HUD.controls_text().contains("Call Kagari") and not HUD.controls_text().contains("MOON"), label + " F1 shows Campaign controls")
	_physical(REBOUND, true)
	await _frames(3)
	await _tap_physical(KEY_F1)
	_check(not paused and not run.get(flag) and FileAccess.get_sha256(path) == original, label + " held from F1 cannot interact on resume")
	_physical(REBOUND, false)
	await _frames(3)
	if stage == 8:
		await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	else:
		# Match the fresh Veyr driver, flushing physical edges before route advance.
		await physics_frame
		_physical(REBOUND, true)
		Input.flush_buffered_events()
		await physics_frame
		await physics_frame
		_physical(REBOUND, false)
		Input.flush_buffered_events()
		await _frames(3)
	var updated: String = FileAccess.get_sha256(path)
	_check(run.get(flag) and updated != original, label + " fresh bound Interact commits the actual prop")
	await _tap_physical(REBOUND)
	_check(FileAccess.get_sha256(path) == updated, label + " the same prop is recorded once")
	arena.queue_free()
	await _frames(3)

func _place(motor: CharacterBody3D, at: Vector3) -> void:
	motor.global_position = at + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()

func _physical(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)

func _tap_physical(code: Key) -> void:
	_physical(code, true)
	await _frames(3)
	_physical(code, false)
	await _frames(3)

func _tap_pad(code: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = code
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(3)
