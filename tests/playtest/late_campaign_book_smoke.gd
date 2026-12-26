extends SmokeBase
## Catalogue and normal pre-combat UI checks using a disclosed, isolated IV fixture. The
## chapter's own route/bot proves a real earned campaign journey separately.
func _run() -> void:
	var active_device := AshTutorialKeys.last_device
	AshTutorialKeys.last_device = AshTutorialKeys.DEVICE_KEYBOARD
	var cap := AshCampaignInteract.label()
	_check(cap == AshTutorialKeys.key_text(AshCampaignInteract.ACTION) and not cap.is_empty(), "inspection uses a real bound key")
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
	# A later folder or visiting the lake does not open Gharoth's cart.
	var grove := AshLateChapters.after(lake.id)
	_check(grove != null and grove.id == GharothChapter.ID and grove.stage == 8 and not grove.available(),
		"only acknowledged Seal V can open the forest")
	var lake_slot := NerissaChapter.Run.new(NerissaChapter.save_path)
	_check(lake_slot.start_new() and lake_slot.reach_tower() and lake_slot.clear_archer() and lake_slot.subdue(),
		"isolated completed V fixture")
	_check(not grove.available(), "a first pending V ending cannot open VI")
	_check(lake_slot.finish_ending() and grove.available(), "an acknowledged real V slot opens VI")
	var lake_digest := FileAccess.get_sha256(NerissaChapter.save_path)
	results.show_results({"outcome":"VICTORY","chapter":lake.id})
	await process_frame
	_check(results.bragor_button.visible and results.bragor_button.text == "CONTINUE TO THE FLESH FOREST",
		"completed lake Results offer the forest instead of returning to Morthis")
	_check(FileAccess.get_sha256(NerissaChapter.save_path) == lake_digest, "results leave V byte-identical")
	_check(lake_slot.start_new() and grove.available(), "replaying the lake cannot revoke the forest")
	var old_grove := GharothChapter.save_path
	GharothChapter.save_path = "user://catalog_grove.cfg"
	var night := AshLateChapters.after(grove.id)
	_check(night != null and night.stage == 9 and night.id == NoctharChapter.ID and not night.available(),
		"offering the Night Kingdom never substitutes for rescuing the forest cart")
	var grove_slot := GharothChapter.Run.new(GharothChapter.save_path)
	var roots := {}
	for key: StringName in grove_slot.Source.ROOTS:
		roots[key] = true
	_check(grove_slot.start_new() and grove_slot.clear_demo() and grove_slot.claim_guard(0) and grove_slot.claim_guard(1)
		and grove_slot.free_first_cart() and grove_slot.rescue_food(roots,true) and grove_slot.subdue(),
		"isolated rescued forest fixture")
	_check(not night.available() and grove_slot.finish_ending() and night.available(), "VII requires acknowledged VI")
	results.show_results({"outcome":"VICTORY", "chapter":grove.id})
	await process_frame
	_check(results.bragor_button.visible and results.bragor_button.text == "CONTINUE TO THE NIGHT KINGDOM",
		"ordinary forest Results point at the Night Kingdom")
	_check(grove_slot.start_new() and night.available(), "the road to Nocthar survives Gharoth Replay")
	GharothChapter.save_path = old_grove
	var old_night := NoctharChapter.save_path
	NoctharChapter.save_path = "user://catalog_night.cfg"
	var abyss := AshLateChapters.after(night.id)
	_check(abyss != null and abyss.stage == 10 and abyss.id == AzrakarChapter.ID and not abyss.available(),
		"only the proven night receipt admits the First Abyss")
	var night_slot := NoctharChapter.Run.new(NoctharChapter.save_path)
	_check(night_slot.start_new() and night_slot.read_lamp() and night_slot.clear_columns() and night_slot.subdue()
		and not abyss.available(), "merely subduing Nocthar cannot open VIII")
	_check(night_slot.open_case() and not abyss.available() and night_slot.finish_ending() and abyss.available(),
		"the opened courier case and acknowledged VII are required")
	results.show_results({"outcome":"VICTORY","chapter":night.id})
	await process_frame
	_check(results.bragor_button.visible and results.bragor_button.text == "CONTINUE TO THE FIRST ABYSS",
		"ordinary courier case Results point at the First Abyss")
	_check(night_slot.start_new() and abyss.available(), "the road to Azrakar survives Nocthar Replay")
	NoctharChapter.save_path = old_night
	menu.free()
	results.free()
	BragorChapter.save_path = old_path
	NerissaChapter.save_path = old_lake
	CampaignBook.reset()
	_finish("LATE_CAMPAIGN_BOOK_SMOKE")
