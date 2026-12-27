extends SmokeBase
## Presentation fixture only. No scripted result awards a seal. Real defeat/clear and save
## callbacks are verified separately by the native first-clear harness and camera captures.

func _event(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ENTER
	event.physical_keycode = KEY_ENTER
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame

func _settle() -> void:
	for i in 3:
		await process_frame

func _run() -> void:
	IsolatedUserConfig.begin("chapter_results")
	var screen := AshResultsScreen.new()
	root.add_child(screen)
	var retries := [0]
	screen.retry_requested.connect(func() -> void: retries[0] += 1)
	var ids: Array[StringName] = [VeyrChapter.ID, GardenChapter.ID, MorthisChapter.ID, BragorChapter.ID,
		NerissaChapter.ID, GharothChapter.ID, NoctharChapter.ID, AzrakarChapter.ID, ThroneChapter.ID]
	for dimensions: Vector2i in [Vector2i(1024,576), Vector2i(1280,720), Vector2i(1920,1080)]:
		root.size = dimensions
		for id: StringName in ids:
			var summary := {"chapter": id, "outcome":"VICTORY", "time":89.0, "attempt_time":24.0,
				"damage_taken":77.0, "attempt_damage":12.0, "wave":17, "kills":0,"rank":"D"}
			var original := summary.duplicate(true)
			screen.show_results(summary)
			await _settle()
			_check(summary == original, "%s presentation does not mutate settlement" % id)
			_check(screen._chapter_name.visible and not screen._seal_col.visible and screen._chapter_receipt.visible
				and screen._chapter_receipt.text == AshResultsScreen.CHAPTER_RECEIPTS[id],
				"%s victory shows the consequence, not a rank" % id)
			_check(screen.visible_tile_count() == 2 and not screen.tile_of("wave").visible and not screen.tile_of("kills").visible
				and screen.rows["time"].text == "00:24" and screen.rows["damage"].text == "12"
				and "01:29" in screen._chapter_time_note.text and screen._time_name_label.text == "LAST ATTEMPT",
				"%s last attempt distinct from counted maps" % id)
			_check(root.get_visible_rect().encloses(screen._panel.get_global_rect()),
				"%s %s entire campaign receipt fits" % [dimensions,id])
		var before_retries: int = retries[0]
		screen.show_results({"chapter":NoctharChapter.ID,"outcome":"VICTORY","rank":"B","max_combo":12})
		await _settle()
		_check(screen._chapter_combat_note.visible and "Style B" in screen._chapter_combat_note.text
			and "Best combo 12" in screen._chapter_combat_note.text
			and root.get_visible_rect().encloses(screen._panel.get_global_rect()),
			"%s real-count-style fixture fits without the Lab seal" % dimensions)
		await _event(true)
		screen.show_results({"chapter": BragorChapter.ID,"outcome":"DEFEAT","campaign_stage":6,
			"checkpoint":"M6_ANVIL","time":19.0,"attempt_time":19.0,"attempt_damage":80.0,
			"defeat_tip":"Step away from the sweep. Strike the opened plate or ask Kagari to catch the hammer chain."})
		await _settle()
		_check(root.gui_get_focus_owner() == screen.retry_button
			and screen.retry_button.get_index() < screen.restart_button.get_index()
			and not screen._chapter_receipt.visible and screen._chapter_action_hint.text.begins_with("Retry at"),
			"%s prioritizes checkpoint Retry, no claimed seal on defeat" % dimensions)
		# Let the real wall-clock grace run out while Enter is still held.
		var deadline := Time.get_ticks_msec() + 700
		while Time.get_ticks_msec() < deadline:
			await process_frame
		_check(not screen.accepting_input(), "held Enter does not bypass grace")
		await _event(false)
		await _settle()
		_check(retries[0] == before_retries and screen.accepting_input(), "release alone cannot select Retry")
		await _event(true)
		await _event(false)
		_check(retries[0] == before_retries + 1, "fresh Enter selects Retry exactly once")
		_check(root.get_visible_rect().encloses(screen._panel.get_global_rect()), "%s defeat fits" % dimensions)
		_check(not screen._defeat_tip_label.clip_text and screen._defeat_tip_label.get_line_count() <= 2
			and screen._defeat_tip_label.get_line_height() * screen._defeat_tip_label.get_line_count() <= screen._defeat_tip_label.size.y + 1,
			"%s long required combat tip fits two readable lines" % dimensions)
		screen.hide()
		await _settle()
	screen.show_results({"outcome":"VICTORY","rank":"S","wave":3,"kills":7,"time":40.0})
	await _settle()
	_check(screen.visible_tile_count() == 8 and screen._seal_col.visible and not screen._chapter_name.visible
		and not screen._chapter_time_note.visible and screen._time_name_label.text == "CLEAR TIME"
		and screen.rows["rank"].text == "S" and screen.rows["wave"].text == "3" and screen.rows["kills"].text == "7",
		"scored Lab victory recovers the original tiles and rank on reused screen")
	screen.show_results({"outcome":"DEFEAT","rank":"D"})
	await _settle()
	_check(root.gui_get_focus_owner() == screen.restart_button and screen.restart_button.get_index() < screen.menu_button.get_index()
		and screen.tile_of("wave").visible and screen._time_name_label.text == "SURVIVED",
		"Lab defeat restores Main Menu first and Wave reached")
	screen.free()
	IsolatedUserConfig.end()
	_finish("CAMPAIGN_RESULTS_SMOKE")
