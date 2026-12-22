extends SceneTree

# Windowed captures of the weapon screens: Armory, fighter select and the weapon-slot step.
#   godot --path . --resolution 1600x900 --script res://tests/tools/capture/weapon_ui_capture.gd -- <out_dir> [main]
# "main" captures only the two main screens (Armory and weapon slots), for the other window sizes.

const SETTLE := 45

var _dir := ""
var _suffix := ""

func _initialize() -> void:
	call_deferred("_run")

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _shot(name: String, frames := SETTLE) -> void:
	# Park the real cursor in a corner so no hover tooltip lands in the picture.
	root.warp_mouse(Vector2(2.0, 2.0))
	await _frames(frames)
	await RenderingServer.frame_post_draw
	var path := "%s/%s%s.png" % [_dir, name, _suffix]
	root.get_viewport().get_texture().get_image().save_png(path)
	print("SAVED ", path)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_dir = args[0] if args.size() > 0 else "user://"
	var main_only := args.size() > 1 and args[1] == "main"
	if main_only:
		_suffix = "_%dx%d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y]
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var menu := (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _frames(4)
	var armory: AshArmory = menu.armory
	armory.open(AshArmory.Tab.WEAPONS)
	var views: Array[int] = [0]
	if armory.has_method("set_view"):
		views = [0, 1]
	for view in views:
		if armory.has_method("set_view"):
			armory.call("set_view", view)
		var tag := "object" if view == 0 else "hand"
		for id in armory.entry_ids.duplicate():
			if main_only and id != &"katana" and id != &"chain_whip":
				continue
			armory.select(id)
			await _shot("armory_%s_%s" % [tag, id], SETTLE if view == 0 else 90)
	if not main_only:
		armory.set_tab(AshArmory.Tab.CHARACTERS)
		await _shot("armory_characters", 120)
	armory.close()
	menu.open_character_select(PlaytestSession.Mode.TRAINING)
	await _shot("select")
	menu.character_select.visible = false
	menu.loadout_picker.open_for_run()
	await _shot("slots_main", 100)
	if not main_only:
		menu.loadout_picker.cycle(0, 1)
		await _shot("slots_main_cycled", 100)
	var faces: Array = menu.loadout_picker.get("_slot_buttons")
	(faces[1] as Button).grab_focus()
	await _shot("slots_second", 100)
	if not main_only:
		menu.loadout_picker.choose(1, &"")
		await _shot("slots_second_empty", 60)
	quit(0)
