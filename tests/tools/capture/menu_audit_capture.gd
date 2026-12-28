extends SceneTree

# Windowed contact capture of every menu screen with dummy data (nothing is persisted; user:// is isolated).
#   godot --path . --script res://tests/tools/capture/menu_audit_capture.gd -- <out_dir> [size=1920x1080] [screen ...]
# Screens: main select loadout armory_weapons armory_fighters controls pause victory defeat skill vows intro
# No screen names = all of them.

const ALL := ["main", "select", "loadout", "armory_weapons", "armory_fighters", "controls", "pause", "victory", "defeat", "skill", "vows", "intro"]

var _out := "user://"
var _expected_size := Vector2i.ZERO
var _failed := false

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _shot(name: String) -> void:
	await _frames(30)
	await RenderingServer.frame_post_draw
	var path := "%s/%s.png" % [_out, name]
	var img := root.get_texture().get_image()
	var expected := _expected_size if _expected_size != Vector2i.ZERO else root.size
	if img == null or img.get_size() != expected or img.save_png(path) != OK:
		push_error("Could not save %s at framebuffer size %s" % [path, expected])
		_failed = true
		return
	print("SAVED ", path, " ", img.get_size())

func _menu() -> Node:
	var menu := (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _frames(5)
	return menu

func _arena() -> Node:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	var arena := (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	for frame in 360:
		await process_frame
		if arena.ready_ok and arena.find_children("*", "AshLoadingScreen", true, false).is_empty():
			break
	if not arena.ready_ok or not arena.find_children("*", "AshLoadingScreen", true, false).is_empty():
		push_error("Arena did not finish loading for menu audit")
		_failed = true
	arena.set("ready_ok", false)
	return arena

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out)) != OK:
		push_error("Menu audit needs a native window and writable output directory")
		quit(1)
		return
	var wanted: Array = []
	for i in range(1, args.size()):
		var arg: String = args[i]
		if arg.begins_with("size="):
			var size: String = arg.trim_prefix("size=")
			var parsed: PackedStringArray = size.split("x")
			if parsed.size() != 2 or not parsed[0].is_valid_int() or not parsed[1].is_valid_int():
				push_error("Expected size=WIDTHxHEIGHT")
				quit(1)
				return
			_expected_size = Vector2i(int(parsed[0]), int(parsed[1]))
			if _expected_size.x <= 0 or _expected_size.y <= 0:
				push_error("Expected a positive capture size")
				quit(1)
				return
		elif arg in ALL:
			wanted.append(arg)
		else:
			push_error("Unknown menu audit screen: " + arg)
			quit(1)
			return
	if wanted.is_empty():
		wanted = ALL.duplicate()
	IsolatedUserConfig.begin("menu_audit_capture")
	if _expected_size != Vector2i.ZERO:
		GameSettings.set_display({
			"window_mode": GameSettings.MODE_WINDOWED,
			"resolution": GameSettings.resolution_text(_expected_size),
			"render_scale": 1.0,
		})
	for name: String in wanted:
		await _capture(name)
	IsolatedUserConfig.end()
	quit(int(_failed))

func _clear() -> void:
	paused = false
	for c in root.get_children():
		c.queue_free()
	await _frames(3)

func _capture(name: String) -> void:
	await _clear()
	var menu: Node
	match name:
		"main":
			menu = await _menu()
		"select":
			menu = await _menu()
			menu.open_character_select(PlaytestSession.Mode.PLAY)
		"loadout":
			menu = await _menu()
			menu._box.visible = false
			menu.loadout_picker.open_for_run()
		"armory_weapons":
			menu = await _menu()
			menu._box.visible = false
			menu.armory.open(AshArmory.Tab.WEAPONS)
		"armory_fighters":
			menu = await _menu()
			menu._box.visible = false
			menu.armory.open(AshArmory.Tab.CHARACTERS)
		"controls":
			menu = await _menu()
			menu._box.visible = false
			menu.controls_menu.open()
		"skill":

			SkillProfile.config_path = "user://menu_audit_profile.cfg"
			var profile := SkillProfile.new()
			profile.cinders = 95
			profile.unlocked = {"pyre_open_hand": "", "vigil_steady_guard": ""}
			profile.mastery_xp = {"edge": 340, "vigil": 230, "pyre": 120}
			var screen := AshSkillTreeScreen.new()
			root.add_child(screen)
			await _frames(3)
			screen.open(profile, SkillTree.shared())
		"vows":

			SkillRuntime.profile = SkillProfile.new()
			menu = await _menu()
			menu._box.visible = false
			menu.vow_picker.open()
		"pause":
			var arena := await _arena()
			arena.pause_menu.open()
			if not arena.pause_menu.is_open():
				push_error("Pause menu never opened for the audit")
				_failed = true
				return
		"victory", "defeat":
			var arena2 := await _arena()
			var won := name == "victory"
			arena2.results.show_results({"outcome": "VICTORY" if won else "DEFEAT", "rank": "A" if won else "C", "max_combo": 25, "issen_true": 3, "issen_deflect": 1, "issen_chain": 0, "damage_taken": 60, "time": 96.5, "kills": 12, "wave": 3, "defeat_reason": "Struck down by a grunt", "defeat_tip": "Guard just before the strike lands."})
		"intro":
			var arena3 := await _arena()
			AshIntroCard.show_card(arena3)
	await _shot(name)
