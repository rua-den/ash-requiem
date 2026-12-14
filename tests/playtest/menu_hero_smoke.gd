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
	_check(menu.get_viewport().gui_get_focus_owner() == menu.get("tutorial_button"), "fresh profile focuses GUIDED TRAINING first")
	var box: Control = menu.get("_box")
	box.visible = false
	await _frames(2)
	_check(not box.visible and menu.find_children("*", "AshHeroPreview", true, false).is_empty(), "menu overlay keeps the static backdrop free of 3D previews")
	box.visible = true
	await _frames(2)
	menu._on_play()
	await _frames(2)
	var character_select := menu.get("character_select") as CharacterSelect
	_check(character_select.visible and not box.visible, "ENTER THE LAB still routes to character select")
	character_select._close()
	await _frames(2)
	_check(box.visible and menu.get_viewport().gui_get_focus_owner() == menu.get("play_button"), "closing character select restores ENTER THE LAB focus")
	menu._on_training()
	await _frames(2)
	character_select._close()
	await _frames(2)
	_check(menu.get_viewport().gui_get_focus_owner() == menu.get("_training_button"), "closing Training character select restores Training focus")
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
		_check((results.hero.modulate.v < 0.6) == (outcome == "DEFEAT"), "%s: dimmed only on defeat" % outcome)
		var panel_left: float = (results.get_viewport().get_visible_rect().size.x - results.get("_panel").get_combined_minimum_size().x) * 0.5
		_check(results.hero.offset_right <= panel_left and results.hero.offset_right > results.hero.offset_left, "%s: hero sits left of the stat panel without overlapping it" % outcome)
		results.queue_free()
		await _frames(2)
	IsolatedUserConfig.end()
	print("MENU_HERO_SMOKE failures=%d %s" % [_failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
