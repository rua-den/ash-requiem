extends SceneTree
## Safety net: test runs must never write the player's real user:// config files.
##   godot --headless --path . --script res://tests/playtest/user_config_isolation_smoke.gd

var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _fingerprint() -> Dictionary:
	var out := {}
	for p in UserConfig.PROTECTED_PATHS:
		out[p] = "absent" if not FileAccess.file_exists(p) else "%s:%d" % [FileAccess.get_md5(p), FileAccess.get_modified_time(p)]
	return out

func _run() -> void:
	var before := _fingerprint()
	_check(UserConfig.in_test_mode(), "headless script run counts as test mode")
	for p in UserConfig.PROTECTED_PATHS:
		_check(UserConfig.is_blocked(p), "default path is protected: " + p)
	_check(not UserConfig.is_blocked("user://iso_something.cfg"), "throwaway paths stay writable")

	# Worst case: a smoke forgets to redirect and rebinds a key, selects a character, saves a loadout.
	var blocked_before := UserConfig.blocked_count
	InputSettings.config_path = "user://input_settings.cfg"
	CharacterRegistry.config_path = "user://character.cfg"
	WeaponRegistry.config_path = "user://loadout.cfg"
	InputSettings.set_binding("dodge", KEY_F8)
	GameSettings.set_camera_zoom(24.0)
	CharacterRegistry.select(&"warden")
	WeaponRegistry.save_loadout([&"katana_alt", &"katana"])
	_check(UserConfig.blocked_count >= blocked_before + 3, "unredirected writes were refused (%d)" % (UserConfig.blocked_count - blocked_before))
	InputSettings.reset_to_defaults()
	InputSettings.revision += 0
	_check(_fingerprint() == before, "real user configs untouched by unredirected writes %s -> %s" % [before, _fingerprint()])

	# IsolatedUserConfig: redirected writes work, then everything is restored and cleaned.
	IsolatedUserConfig.begin("isolation_smoke")
	_check(InputSettings.config_path != "user://input_settings.cfg", "begin redirects input path")
	_check(InputSettings.set_binding("dodge", KEY_F8) == "" and FileAccess.file_exists(InputSettings.config_path), "redirected write succeeds")
	var iso_path := InputSettings.config_path
	InputSettings.reset_to_defaults()
	IsolatedUserConfig.end()
	_check(InputSettings.config_path == "user://input_settings.cfg", "end restores input path")
	_check(CharacterRegistry.config_path == "user://character.cfg" and WeaponRegistry.config_path == "user://loadout.cfg", "end restores registries")
	_check(not FileAccess.file_exists(iso_path), "end removes throwaway files")
	_check(_fingerprint() == before, "real user configs unchanged at the end")

	if _failures.is_empty():
		print("USER CONFIG ISOLATION SMOKE: PASS")
		quit(0)
	else:
		print("USER CONFIG ISOLATION SMOKE: FAIL ", _failures)
		quit(1)
