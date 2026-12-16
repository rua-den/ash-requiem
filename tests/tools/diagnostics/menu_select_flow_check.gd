extends SceneTree
# Drives the real menu flow: main menu -> Training -> select a fighter (keyboard) -> arena.
#   godot --path . --script res://tests/tools/diagnostics/menu_select_flow_check.gd -- <id>

func _initialize() -> void:
	call_deferred("_run")

func _key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await process_frame

func _run() -> void:
	IsolatedUserConfig.begin("menu_select_flow_check")
	var args := OS.get_cmdline_user_args()
	var id := StringName(args[0]) if args.size() > 0 else &"kagari"
	change_scene_to_file("res://game/ui/main_menu.tscn")
	for i in 20:
		await process_frame
	var menu: Node = current_scene
	print("FLOW menu ", menu)
	menu.call("open_character_select", PlaytestSession.Mode.TRAINING)
	for i in 30:
		await process_frame
	var sel: Node = menu.get("character_select")
	var cards: Array = sel.get("cards")
	var idx := CharacterRegistry.ids().find(id)
	print("FLOW cards ", cards.size(), " target idx ", idx)
	if idx < 0:
		push_error("Fighter is not in the active roster: %s" % id)
		IsolatedUserConfig.end()
		quit(1)
		return
	(cards[idx] as Button).grab_focus()
	for i in 10:
		await process_frame
	await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	await process_frame
	var picker: Node = menu.get("loadout_picker")
	if picker != null and picker.visible:
		(picker.get("_confirm") as Button).pressed.emit()
	for i in 30:
		await process_frame
	print("FLOW scene after confirm ", current_scene)
	for i in 300:
		await physics_frame
	var arena: Node = current_scene
	var kit: Node = arena.get("character_kit") if arena != null else null
	print("FLOW kit ", kit.get_hud_data() if kit != null else "none")
	var player: Node = arena.get("player") if arena != null else null
	for code in [KEY_U, KEY_J, KEY_J, KEY_L]:
		await _key(code)
		for i in 40:
			await physics_frame
	print("FLOW alive hp=", player.get("health") if player != null else "?")
	print("FLOW done")
	IsolatedUserConfig.end()
	quit(0 if player != null and player.get_meta("character_id", &"") == id else 1)
