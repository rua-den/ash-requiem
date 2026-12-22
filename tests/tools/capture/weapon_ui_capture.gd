extends SceneTree

# Windowed captures of the weapon screens: Armory, fighter select and the weapon-slot step.
#   godot --path . --resolution 1600x900 --script res://tests/tools/capture/weapon_ui_capture.gd -- <out_dir> [mode] [WxH]
# mode: "all" (default), "main" (the two main screens, for other sizes) or "moves" (every weapon mid-swing).
# WxH renders the menus in an offscreen viewport of that size, for sizes the desktop cannot open as a window.

const SETTLE := 45

var _dir := ""
var _suffix := ""
var _offscreen: SubViewport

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
	var source: Viewport = _offscreen if _offscreen != null else root
	source.get_texture().get_image().save_png(path)
	print("SAVED ", path)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_dir = args[0] if args.size() > 0 else "user://"
	var mode := args[1] if args.size() > 1 else "all"
	var host: Node = root
	if args.size() > 2:
		var parts := args[2].split("x")
		_offscreen = SubViewport.new()
		_offscreen.size = Vector2i(int(parts[0]), int(parts[1]))
		_offscreen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(_offscreen)
		host = _offscreen
		_suffix = "_" + args[2]
	elif mode == "main":
		_suffix = "_%dx%d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y]
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var menu := (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	host.add_child(menu)
	await _frames(4)
	if mode == "moves":
		await _moves(menu.armory)
	else:
		await _screens(menu, mode == "main")
	quit(0)

func _screens(menu: Node, main_only: bool) -> void:
	var armory: AshArmory = menu.armory
	armory.open(AshArmory.Tab.WEAPONS)
	for view in [0, 1]:
		armory.set_view(view)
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
	await _shot("select", 90)
	if not main_only:
		menu.character_select.cards[1].grab_focus()
		await _shot("select_second", 90)
		menu.character_select.cards[0].grab_focus()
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

## One picture per weapon move, taken halfway through the swing of its last hit.
func _moves(armory: AshArmory) -> void:
	armory.open(AshArmory.Tab.WEAPONS)
	armory.set_view(AshArmoryStage.View.HAND)
	for id in armory.entry_ids.duplicate():
		armory.select(id)
		await _frames(3)
		var demo := armory.stage.demo
		var done: Array[String] = []
		for i in 3000:
			await process_frame
			var move := demo.current_move()
			var title := String(move["title"])
			var action: CombatAction = demo.player.action_runner.current_action
			if action == null or done.has(title) or demo.step != (move["ids"] as Array).size() - 1:
				continue
			var elapsed := float(demo.player.action_runner.elapsed_ticks) / ActionRunner.TICKS_PER_SECOND
			if elapsed >= action.startup_seconds + action.active_seconds * 0.5:
				done.append(title)
				await _shot("move_%s_%d_%s" % [id, done.size(), title.to_snake_case()], 0)
				if done.size() == demo.moves.size():
					break
