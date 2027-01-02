extends SceneTree
## QA-only: render the actual product Results / Progression pages using a sealed transaction
## previously observed on this exact build's title → Varkhan route (synthetic profile).
var screen: AshResultsScreen
var out: String
func _initialize() -> void:
	call_deferred("_proof")
func _assert(value: bool, note: String) -> void:
	if not value:
		push_error(note)
		quit(2)
		assert(value, note)
func _settle(frames := 3) -> void:
	for i in frames:
		await process_frame
func _press(button: Button) -> void:
	var until := Time.get_ticks_msec() + 2200
	while not screen.accepting_input() and Time.get_ticks_msec() < until:
		await process_frame
	_assert(screen.accepting_input() and button.is_visible_in_tree(), "action not available: "+button.text)
	button.grab_focus()
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.physical_keycode = KEY_ENTER
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
	await _settle(2)
func _capture(label: String, dim: Vector2i) -> void:
	await _settle(2)
	await RenderingServer.frame_post_draw
	var view := root.get_texture().get_image()
	_assert(view != null and view.get_size() == dim, "wrong real framebuffer size: "+str(view.get_size())+" expected "+str(dim))
	var f := out.path_join(label+".png")
	_assert(view.save_png(f) == OK, "native PNG write "+f)
	print("W5_UI_FRAME ", label, " ", view.get_size(), " focus=", root.gui_get_focus_owner().text if root.gui_get_focus_owner() is Button else "-", " renderer=",RenderingServer.get_current_rendering_method())
func _proof() -> void:
	out = OS.get_environment("OUT")
	var data := OS.get_environment("W5_DATA")
	var file := FileAccess.open(data.path_join("settled.var"), FileAccess.READ)
	_assert(file != null, "missing exact settled fixture")
	var summary: Dictionary = file.get_var()
	file.close()
	_assert(summary.progression_receipt.weapon_unlocks.has(&"gauntlets") and summary.progression_receipt.weapon_mastery.has(&"katana"), "missing genuine first receipt")
	VeyrChapter.save_path = "user://replay_veyr.cfg"
	_assert(DirAccess.copy_absolute(data.path_join("veyr.cfg"), ProjectSettings.globalize_path(VeyrChapter.save_path)) == OK, "synthetic save")
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	CampaignBook.chapter = VeyrChapter.ID
	VeyrChapter.run = VeyrChapter.saved_run()
	_assert(VeyrChapter.run.load_save() == OK, "exact source synthetic slot")
	# Real Bellfoundry world and Results instance; do not replay hundreds of combat frames in software GL.
	change_scene_to_file(VeyrChapter.MAP_TWO_SCENE)
	await scene_changed
	var arena := current_scene
	screen = arena.results
	await _settle(3)
	paused = true
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1024,576)
	await _settle()
	screen.show_results(summary)
	await _press(screen.garden_button)
	_assert(screen.progression.visible and not screen.title_label.is_visible_in_tree(), "actual first unlock page")
	await _capture("first-1024x576",Vector2i(1024,576))
	root.size = Vector2i(1920,1080)
	await _capture("first-1920x1080",Vector2i(1920,1080))
	root.size = Vector2i(1280,720)
	await _capture("first-1280x720",Vector2i(1280,720))
	await _press(screen.progression.back)
	_assert(screen.garden_button.has_focus() and not screen.progression.visible, "back to original")
	await _capture("back-1280x720",Vector2i(1280,720))
	# Separate, explicitly synthetic multi-weapon scored receipt, for stress/image clarity.
	var dense := {"has_delta":true,"mode":"lab","weapon_mastery": {&"katana":{"xp_before":56,"xp_after":63,"xp_delta":7,"rank_before":0,"rank_after":1},&"twin_blades":{"xp_before":173,"xp_after":185,"xp_delta":12,"rank_before":1,"rank_after":2}}, "score_cinders":26,"style_mastery":{"edge":{"xp":13,"total":90,"rank_before":0,"rank":1},"vigil":{"xp":5,"total":22,"rank_before":0,"rank":0}},"record":{"board":"lab","place":2,"is_new_best":false,"best":{"time":84.0,"rank":"S"}}}
	root.size = Vector2i(1024,576)
	screen.show_results({"outcome":"VICTORY","rank":"B","progression_receipt":dense})
	await _press(screen.review_button)
	_assert(screen.progression.visible and not screen.progression.advance.visible, "optional scored view")
	await _capture("multi-1024x576",Vector2i(1024,576))
	screen.progression.scroll.scroll_vertical = 9999
	await _capture("multi-bottom-1024x576",Vector2i(1024,576))
	screen.show_results({"chapter":VeyrChapter.ID,"outcome":"VICTORY","progression_receipt":{"has_delta":false}})
	root.size = Vector2i(1280,720)
	await _settle()
	_assert(not screen.progression.visible and not screen.review_button.visible, "zero delta")
	await _capture("zero-1280x720",Vector2i(1280,720))
	print("W5_UI_CAPTURE_OK frames=7")
	quit()
