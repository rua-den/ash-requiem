extends SmokeBase
## Isolated menu/Results fixture. Real input progression is an independent test.
const Home := preload("res://tests/playtest/support/throne_home_fixture.gd")
const Menu := preload("res://game/ui/main_menu.tscn")
func _run() -> void:
	var home := Home.new()
	_check(home.setup(), "eight isolated validated owner files")
	var saved := ThroneChapter.save_path
	ThroneChapter.save_path = "user://throne-chooser-%d.cfg" % Time.get_ticks_usec()
	var menu: Variant = Menu.instantiate()
	root.add_child(menu)
	await process_frame
	menu._on_campaign()
	var final_entry := AshLateChapters.after(AzrakarChapter.ID)
	_check(final_entry != null and final_entry.stage == 11 and final_entry.id == ThroneChapter.ID, "VIII leads to a finale, not Seal IX")
	var row: Dictionary = menu._late_rows[ThroneChapter.ID]
	_check(menu._default_chapter_button() == row.resume and not row.resume.disabled, "normal title offers the eight-seal finale without scrolling down eight replay rows")
	var early := InputEventKey.new()
	early.keycode = KEY_ENTER
	early.physical_keycode = KEY_ENTER
	early.pressed = true
	Input.parse_input_event(early)
	Input.flush_buffered_events()
	early = early.duplicate()
	early.pressed = false
	Input.parse_input_event(early)
	Input.flush_buffered_events()
	_check(not FileAccess.file_exists(ThroneChapter.save_path), "Enter before first layout cannot start a hidden row")
	await _check_ring(menu, row.resume)
	var results := AshResultsScreen.new()
	root.add_child(results)
	results.show_results({"outcome":"VICTORY","chapter":AzrakarChapter.ID})
	await process_frame
	_check(results.bragor_button.visible and results.bragor_button.text == "CONTINUE TO THE ASH THRONE", "normal VIII Results offer the finale")
	_check(not FileAccess.file_exists(ThroneChapter.save_path), "browsing eight grooves cannot mint a crown")
	var current := ThroneChapter.Run.new(ThroneChapter.save_path)
	_check(current.start_new() and current.pass_gate() and current.break_stone() and current.take_crown(), "isolated unissued order fixture")
	menu._refresh_chapters()
	_check("your order" in row.status.text and not row.resume.disabled and row.replay.disabled,
		"before the order the title offers continuation, never replacement")
	_check(current.order_withdrawal(), "isolated already-issued order fixture")
	menu._refresh_chapters()
	_check("withdrawal has begun" in row.status.text and row.replay.disabled, "epilogue is distinct from a still-pending order")
	_check(current.finish_ending(), "acknowledged finale fixture")
	menu._refresh_chapters()
	_check("Part I complete" in row.status.text and row.resume.disabled and not row.replay.disabled, "clear finite finish and only deliberate replay")
	menu._close_chapters()
	menu._on_campaign()
	await _check_ring(menu, menu._default_chapter_button())
	menu.free()
	results.free()
	menu = Menu.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	_check(menu.campaign_button.has_focus(), "finished Part I lands on Campaign even with tutorial unfinished")
	_check(menu._part_i_heading.text == "PART I COMPLETE" and not menu.new_tag.visible,
		"completed title acknowledges the achievement rather than advertising a new tutorial")
	menu.free()
	var damaged := FileAccess.open(home.paths[5], FileAccess.WRITE)
	damaged.store_string("this is not a valid chapter save")
	damaged.close()
	var before := FileAccess.get_sha256(home.paths[5])
	menu = Menu.instantiate()
	root.add_child(menu)
	await process_frame
	menu._on_campaign()
	_check(not menu._late_rows.has(ThroneChapter.ID) and menu._locked_throne_hint != null and "Restore the unreadable VI Gharoth save." in menu._locked_throne_hint.text,
		"damaged owner reads name the correct repair without offering a bypass")
	_check(FileAccess.get_sha256(home.paths[5]) == before, "recovery hint never rewrites the damaged save")
	menu.free()
	DirAccess.remove_absolute(ThroneChapter.save_path)
	ThroneChapter.save_path = saved
	home.close()
	CampaignBook.reset()
	_finish("THRONE_CHOOSER_SMOKE")

func _check_ring(menu: Variant, first: Button) -> void:
	for frame: int in 4:
		await process_frame
	var scroll: ScrollContainer = menu._chapter_scroll
	_check(first.has_focus() and scroll.get_global_rect().encloses(first.get_global_rect()), "initial focus %s inside %s at %s, current %s" % [first.text, scroll.get_global_rect(), first.get_global_rect(), root.gui_get_focus_owner()])
	var original: Vector2i = root.size
	for resolution: Vector2i in [Vector2i(1024, 576), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = resolution
		for button: Button in menu._chapter_ring:
			button.grab_focus()
			await process_frame
			await process_frame
			if scroll.is_ancestor_of(button):
				_check(scroll.get_global_rect().grow(0.5).encloses(button.get_global_rect()),
					"%s visible at %s" % [button.text, resolution])
	root.size = original
