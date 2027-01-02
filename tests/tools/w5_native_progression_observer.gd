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
func _cover_present(arena: Node) -> bool:
	for child: Node in arena.get_children():
		if child is CanvasLayer and child.visible and child.layer == AshLoadingScreen.LAYER:
			for descendant: Node in child.get_children():
				if descendant is AshLoadingScreen and descendant.is_visible_in_tree():
					return true
	return false
func _visible_copy(node: Node) -> String:
	var words := ""
	for l: Label in node.find_children("*", "Label", true, false):
		if l.is_visible_in_tree():
			words += l.text + "|"
	return words
func _shown_label(page: Control, message: String) -> Label:
	for l: Label in page.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and l.text == message:
			return l
	return null
func _capture(label: String, dim: Vector2i, check_page: bool, content: String) -> void:
	await _settle(2)
	await RenderingServer.frame_post_draw
	_assert(not _cover_present(current_scene), "boot cover still visible on "+label)
	_assert(screen.visible and screen.title_label.is_visible_in_tree() != check_page
		and screen.progression.is_visible_in_tree() == check_page, "wrong presented page "+label)
	var visible_root: Control = screen.progression if check_page else screen._results_page
	var words := _visible_copy(visible_root)
	_assert(content in words, "receipt content absent on "+label+" "+words)
	var heading: Label = _shown_label(visible_root, "Progression") if check_page else screen.title_label
	_assert(heading != null and heading.is_visible_in_tree(), "heading not present on "+label)
	var view := root.get_texture().get_image()
	_assert(view != null and view.get_size() == dim, "wrong real framebuffer size: "+str(view.get_size())+" expected "+str(dim))
	# Fail if the actual pixel buffer is a loading cover or stale frame. The semantic
	# heading must have readable bright text at its on-canvas rectangle, not merely be a node.
	var ratio := Vector2(view.get_size()) / root.get_visible_rect().size
	var rect := heading.get_global_rect()
	var first := Vector2i((rect.position * ratio).floor())
	var last := Vector2i((rect.end * ratio).ceil())
	var bright := 0
	for y in range(maxi(first.y, 0), mini(last.y, view.get_height()), 2):
		for x in range(maxi(first.x, 0), mini(last.x, view.get_width()), 2):
			var pixel := view.get_pixel(x, y)
			if pixel.r > 0.55 and pixel.g > 0.43 and pixel.b > 0.27:
				bright += 1
	_assert(bright >= 20, "actual heading missing from framebuffer of "+label+" bright="+str(bright))
	if check_page:
		var outer := view.get_pixel(6, 6)
		_assert(outer.b > outer.r and outer.r < 0.10 and outer.g < 0.10,
			"full progression backdrop missing on "+label+" corner="+str(outer))
	var f := out.path_join(label+".png")
	_assert(view.save_png(f) == OK, "native PNG write "+f)
	print("W5_UI_FRAME ", label, " ", view.get_size(), " rendered_heading_pixels=", bright, " text=", words, " focus=", root.gui_get_focus_owner().text if root.gui_get_focus_owner() is Button else "-", " renderer=",RenderingServer.get_current_rendering_method())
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
	# Wait for the real warmup to finish with gameplay processing enabled. Pausing earlier
	# freezes AshVfxWarmup and leaves the layer-100 Loading cover above Results.
	var boot_deadline := Time.get_ticks_msec() + 90000
	var frames := 0
	while (not arena.ready_ok or _cover_present(arena)) and frames < 100 and Time.get_ticks_msec() < boot_deadline:
		await process_frame
		frames += 1
	_assert(arena.ready_ok and not _cover_present(arena), "startup cover did not clear")
	print("W5_NATIVE_BOOT_READY frames=", frames, " cover=false")
	paused = true
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1024,576)
	await _settle()
	screen.show_results(summary)
	await _press(screen.garden_button)
	_assert(screen.progression.visible and not screen.title_label.is_visible_in_tree(), "actual first unlock page")
	await _capture("first-1024x576",Vector2i(1024,576),true,"WEAPON UNLOCKED · MOON (Gauntlets)")
	root.size = Vector2i(1920,1080)
	await _capture("first-1920x1080",Vector2i(1920,1080),true,"56 → 63 XP")
	root.size = Vector2i(1280,720)
	await _capture("first-1280x720",Vector2i(1280,720),true,"+40 Cinders")
	await _press(screen.progression.back)
	_assert(screen.garden_button.has_focus() and not screen.progression.visible, "back to original")
	_assert(not ("WEAPON UNLOCKED · MOON" in _visible_copy(screen._results_page)), "Back must not repeat the progression page")
	await _capture("back-1280x720",Vector2i(1280,720),false,"Seal I")
	# Separate, explicitly synthetic multi-weapon scored receipt, for stress/image clarity.
	var dense := {"has_delta":true,"mode":"lab","weapon_mastery": {&"katana":{"xp_before":56,"xp_after":63,"xp_delta":7,"rank_before":0,"rank_after":1},&"twin_blades":{"xp_before":173,"xp_after":185,"xp_delta":12,"rank_before":1,"rank_after":2}}, "score_cinders":26,"style_mastery":{"edge":{"xp":13,"total":90,"rank_before":0,"rank":1},"vigil":{"xp":5,"total":22,"rank_before":0,"rank":0}},"record":{"board":"lab","place":2,"is_new_best":false,"best":{"time":84.0,"rank":"S"}}}
	root.size = Vector2i(1024,576)
	screen.show_results({"outcome":"VICTORY","rank":"B","progression_receipt":dense})
	await _press(screen.review_button)
	_assert(screen.progression.visible and not screen.progression.advance.visible, "optional scored view")
	await _capture("multi-1024x576",Vector2i(1024,576),true,"173 → 185 XP")
	screen.progression.scroll.scroll_vertical = 9999
	await _settle(2)
	_assert(screen.progression.scroll.scroll_vertical > 0, "dense scroll did not reach lower records")
	await _capture("multi-bottom-1024x576",Vector2i(1024,576),true,"Placed #2")
	screen.show_results({"chapter":VeyrChapter.ID,"outcome":"VICTORY","progression_receipt":{"has_delta":false}})
	root.size = Vector2i(1280,720)
	await _settle()
	_assert(not screen.progression.visible and not screen.review_button.visible, "zero delta")
	_assert(screen.garden_button.is_visible_in_tree() and screen.garden_button.has_focus(), "zero delta offers direct Garden")
	await _capture("zero-1280x720",Vector2i(1280,720),false,"Seal I")
	print("W5_UI_CAPTURE_OK frames=7")
	quit()
