extends SceneTree
## Static main-menu backdrop with a live Results hero: no 3D menu preview is constructed, while Results keeps its
## standing Idle clip and defeat dimming.
##   godot --headless --path . --script res://tests/playtest/menu_hero_smoke.gd

var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _clip(hero: AshHeroPreview) -> String:
	for node in hero.player.find_children("*", "AnimationPlayer", true, false):
		var anim := node as AnimationPlayer
		if anim.is_playing():
			return String(anim.current_animation)
	return ""

func _run() -> void:
	IsolatedUserConfig.begin("menu_hero_smoke")
	var menu := (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	_check(menu.get("hero") == null, "main menu has no live hero preview")
	_check(menu.find_children("*", "AshHeroPreview", true, false).is_empty(), "main menu has no AshHeroPreview node")
	_check(menu.find_children("*", "SubViewport", true, false).is_empty(), "main menu has no 3D preview viewport")
	await _frames(AshHeroPreview.BUILD_DELAY_FRAMES + 3)
	_check(menu.get("hero") == null, "main menu still has no hero after deferred build delay")
	_check(menu.find_children("*", "AshHeroPreview", true, false).is_empty(), "main menu never constructs AshHeroPreview")
	_check(menu.find_children("*", "SubViewport", true, false).is_empty(), "main menu has no 3D preview viewport after deferred delay")
	_check(menu.get_viewport().gui_get_focus_owner() == menu.get("tutorial_button"), "fresh profile focuses TUTORIAL first")
	var box: Control = menu.get("_box")
	box.visible = false
	await _frames(2)
	_check(not box.visible and menu.find_children("*", "AshHeroPreview", true, false).is_empty(), "menu overlay keeps the static backdrop free of 3D previews")
	box.visible = true
	await _frames(2)
	menu.play_button.pressed.emit()
	await _frames(2)
	var character_select := menu.get("character_select") as CharacterSelect
	_check(character_select.visible and not box.visible, "ENTER THE LAB still routes to character select")
	character_select._close()
	await _frames(2)
	_check(box.visible and menu.get_viewport().gui_get_focus_owner() == menu.get("play_button"), "closing character select restores ENTER THE LAB focus")
	var entries: Array[Button] = menu.buttons
	_check(entries.filter(func(button: Button) -> bool: return button.text == "TRAINING").is_empty()
		and entries.filter(func(button: Button) -> bool: return button.text == "ENTER LAB").size() == 1,
		"main menu exposes one Lab entry and no duplicate Training button")
	menu._on_endless()
	await _frames(2)
	character_select._close()
	await _frames(2)
	_check(menu.get_viewport().gui_get_focus_owner() == menu.get("_endless_button"), "closing Endless character select restores Endless focus")
	menu.queue_free()
	await _frames(3)
	GameSettings.set_tutorial_completed(true)
	var completed_menu := (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(completed_menu)
	await _frames(2)
	_check(completed_menu.get_viewport().gui_get_focus_owner() == completed_menu.get("play_button"), "completed profile focuses ENTER THE LAB first")
	completed_menu.queue_free()
	GameSettings.set_tutorial_completed(false)
	await _frames(2)
	for outcome in ["VICTORY", "DEFEAT"]:
		var results := AshResultsScreen.new()
		root.add_child(results)
		results.show_results({"outcome": outcome})
		await _frames(AshHeroPreview.BUILD_DELAY_FRAMES + 3)
		_check(results.hero != null and results.hero.built, "%s: results hero built" % outcome)
		var clip := _clip(results.hero)
		var low := clip.to_lower()
		_check(not clip.is_empty() and low.contains("idle") and not low.contains("crouch") and not low.contains("sword"), "%s: results plays the standing idle clip (%s)" % [outcome, clip])
		_check(results.hero.modulate.v > 0.95 and results.hero.modulate.a > 0.95, "%s: results hero is never dimmed" % outcome)
		var vw: float = results.get_viewport().get_visible_rect().size.x
		var panel: Control = results.get("_panel")
		await _frames(2)
		_check(panel.global_position.x + panel.size.x * 0.5 > vw * 0.6 and panel.global_position.x + panel.size.x <= vw + 0.5, "%s: panel is pinned to the right edge" % outcome)
		_check(results.hero.offset_right <= panel.global_position.x and results.hero.offset_right > results.hero.offset_left, "%s: hero sits left of the panel without overlapping it" % outcome)
		_check(results.hero.offset_left < vw * 0.3, "%s: hero starts in the left third" % outcome)
		results.queue_free()
		await _frames(2)
	for rank in ["D", "C", "B", "A", "S", "SS"]:
		var results := AshResultsScreen.new()
		root.add_child(results)
		results.show_results({"outcome": "VICTORY", "rank": rank})
		var label: Label = results.rows["rank"]
		_check(label.text == rank and label.get_theme_constant("outline_size") > 0, "rank %s has its own outlined glyph" % rank)
		_check(label.get_theme_color("font_color") == AshResultsScreen.RANK_LOOK[rank][0], "rank %s uses its own colour" % rank)
		_check(label.get_theme_font_size("font_size") >= 80, "rank %s is a large display glyph" % rank)
		results.queue_free()
		await _frames(1)
	IsolatedUserConfig.end()
	print("MENU_HERO_SMOKE failures=%d %s" % [_failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
