extends SmokeBase
## Presentation fixture. Actual F1 pause/resume and no-motion-with-held-input are covered by hud_pause.

const Pause := preload("res://game/ui/pause_menu.gd")
const Hud := preload("res://game/ui/playtest_hud.gd")

func _run() -> void:
	IsolatedUserConfig.begin("campaign_help_layout")
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	CampaignBook.chapter = AzrakarChapter.ID # longest guide, with companion and mercy instruction
	var menu := Pause.new()
	root.add_child(menu)
	await process_frame
	menu._root.show()
	menu._box.hide()
	menu.quick_help.show()
	for dimensions: Vector2i in [Vector2i(1280,720),Vector2i(1024,576),Vector2i(1920,1080)]:
		root.size = dimensions
		menu._refresh_quick_help()
		for i in 4:
			await process_frame
		var lines := Hud.controls_text().split("\n")
		var rows: Array[Node] = menu._story_help_rows.get_children()
		_check(menu._story_help_rows.visible and not menu.quick_help_label.visible and lines.size() == rows.size(),
			"%s one visible icon row per existing control group" % dimensions)
		for i: int in rows.size():
			var caption: Label = rows[i].find_children("*","Label",true,false)[0]
			_check(caption.text == lines[i] and caption.get_theme_font_size("font_size") >= 20
				and root.get_visible_rect().encloses(caption.get_global_rect()),
				"%s row %d readable and within viewport" % [dimensions, i])
		_check(root.get_visible_rect().encloses(menu._quick_resume.get_global_rect()),
			"%s Resume remains accessible" % dimensions)
	var old_text := menu._story_help_text
	InputSettings.set_binding(AshCampaignInteract.ACTION, KEY_V)
	menu._refresh_quick_help()
	await process_frame
	_check(menu._story_help_text != old_text and menu._story_help_text.contains(AshCampaignInteract.label()),
		"binding changes feed existing Campaign guide, not a hard-coded key")
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	menu._refresh_quick_help()
	_check(menu.quick_help_label.visible and not menu._story_help_rows.visible
		and menu.quick_help_label.text == Hud.controls_text(),
		"scored Lab retains its original complete control guide")
	menu.free()
	InputSettings.reset_to_defaults()
	IsolatedUserConfig.end()
	_finish("CAMPAIGN_HELP_LAYOUT_SMOKE")
