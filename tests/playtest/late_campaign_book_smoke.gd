extends SmokeBase
## Catalogue and normal pre-combat UI checks using a disclosed, isolated IV fixture. The
## chapter's own route/bot proves a real earned campaign journey separately.
func _run() -> void:
	var active_device := AshTutorialKeys.last_device
	AshTutorialKeys.last_device = AshTutorialKeys.DEVICE_KEYBOARD
	var cap := AshTutorialKeys.both("ui_accept")
	_check(cap == AshTutorialKeys.key_text("ui_accept") and not cap.is_empty(), "inspection uses a real bound key")
	AshTutorialKeys.last_device = active_device
	var old_path := BragorChapter.save_path
	var old_lake := NerissaChapter.save_path
	BragorChapter.save_path = "user://catalog_foundry.cfg"
	NerissaChapter.save_path = "user://catalog_lake.cfg"
	var lake := AshLateChapters.by_id(NerissaChapter.ID)
	var forge := AshLateChapters.by_stage(6)
	_check(lake != null and forge != null and lake.previous == forge.id and lake.stage == 7, "IV leads to V")
	_check(CampaignBook.chapter_for_stage(5) == MorthisChapter.ID and CampaignBook.chapter_for_stage(7) == lake.id
		and CampaignBook.chapter_for_stage(99).is_empty() and CampaignBook.chapter_for_stage(0).is_empty(),
		"only real stage ids route")
	_check(not lake.available(), "no IV save cannot open V")
	var prior := BragorChapter.Run.new(BragorChapter.save_path)
	_check(prior.start_new(), "isolated IV store")
	for n: int in prior.ACTORS.size():
		for i: int in prior.ACTORS[n].size():
			_check(prior.accept_actor(n, prior.ACTORS[n][i], i == prior.ACTORS[n].size()-1), "fixture earns a room credit")
	_check(prior.inspect_mark() and prior.subdue() and not lake.available(), "first pending IV ending locks V")
	_check(prior.finish_ending() and lake.available(), "acknowledged Seal IV opens V")
	var digest := FileAccess.get_sha256(BragorChapter.save_path)
	var results := AshResultsScreen.new()
	root.add_child(results)
	results.show_results({"outcome": "VICTORY", "chapter": forge.id})
	await process_frame
	_check(results.bragor_button.visible and results.bragor_button.text == "CONTINUE TO THE FORGETTING SEA", "normal IV Results offer V")
	var menu_scene := load(PlaytestSession.MENU_SCENE) as PackedScene
	var menu: Variant = menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	menu._on_campaign()
	var rows: Dictionary = menu._late_rows
	_check(rows.has(lake.id) and rows[lake.id].resume.visible and not rows[lake.id].resume.disabled, "title's chooser exposes real V")
	_check(not FileAccess.file_exists(NerissaChapter.save_path) and FileAccess.get_sha256(BragorChapter.save_path) == digest,
		"browsing never mints a save or changes IV")
	menu.free()
	results.free()
	BragorChapter.save_path = old_path
	NerissaChapter.save_path = old_lake
	CampaignBook.reset()
	_finish("LATE_CAMPAIGN_BOOK_SMOKE")
