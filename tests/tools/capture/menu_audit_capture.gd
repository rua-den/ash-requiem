extends SceneTree

# Windowed contact capture of every menu screen with dummy data (nothing is persisted; user:// is isolated).
#   godot --path . --resolution 1920x1080 --script res://tests/tools/capture/menu_audit_capture.gd -- <out_dir> [screen ...]
# Screens: main select loadout armory_weapons armory_fighters controls pause victory defeat skill vows intro
# No screen names = all of them.

const ALL := ["main", "select", "loadout", "armory_weapons", "armory_fighters", "controls", "pause", "victory", "defeat", "skill", "vows", "intro"]

var _out := "user://"

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _shot(name: String) -> void:
	await _frames(30)
	await RenderingServer.frame_post_draw
	var path := "%s/%s.png" % [_out, name]
	root.get_viewport().get_texture().get_image().save_png(path)
	print("SAVED ", path)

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
	await _frames(10)
	arena.set("ready_ok", false)
	return arena

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	var wanted: Array = []
	for i in range(1, args.size()):
		wanted.append(args[i])
	if wanted.is_empty():
		wanted = ALL.duplicate()
	IsolatedUserConfig.begin("menu_audit_capture")
	for name: String in wanted:
		await _capture(name)
	IsolatedUserConfig.end()
	quit(0)

func _clear() -> void:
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
			SkillTreeFlags.enabled = true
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
			SkillTreeFlags.enabled = true
			SkillRuntime.profile = SkillProfile.new()
			menu = await _menu()
			menu._box.visible = false
			menu.vow_picker.open()
		"pause":
			var arena := await _arena()
			arena.pause_menu.open()
		"victory", "defeat":
			var arena2 := await _arena()
			var won := name == "victory"
			arena2.results.show_results({"outcome": "VICTORY" if won else "DEFEAT", "rank": "A" if won else "C", "max_combo": 25, "issen_true": 3, "issen_deflect": 1, "issen_chain": 0, "damage_taken": 60, "time": 96.5, "kills": 12, "wave": 3, "defeat_reason": "Struck down by a grunt", "defeat_tip": "Guard just before the strike lands."})
			arena2.results.get("_shown_msec")
		"intro":
			var arena3 := await _arena()
			AshIntroCard.show_card(arena3)
	await _shot(name)
