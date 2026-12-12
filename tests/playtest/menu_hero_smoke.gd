extends SceneTree
## Live hero on the main menu and results screen: built after the first frames, standing Idle clip, the baked chibi is
## masked, focus order untouched, viewport freed with the scene, defeat dims the figure.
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
	var hero: AshHeroPreview = menu.get("hero")
	await process_frame
	_check(hero != null and not hero.built and hero.player == null, "hero is not built in the menu's first frame")
	await _frames(AshHeroPreview.BUILD_DELAY_FRAMES + 3)
	_check(hero.built and hero.player != null, "hero built a few frames later")
	_check(hero.viewport.own_world_3d and hero.viewport.transparent_bg, "own World3D and transparent viewport")
	var clip := _clip(hero)
	var low := clip.to_lower()
	_check(not clip.is_empty() and low.contains("idle") and not low.contains("crouch") and not low.contains("sword"), "plays the standing idle clip (%s)" % clip)
	_check(menu.get_viewport().gui_get_focus_owner() == menu.get("play_button"), "ENTER THE LAB keeps focus first")
	_check(AshArmoryStage._idle_rank("Idle_Loop") == 0 and AshArmoryStage._idle_rank("Crouch_Idle") > 2, "idle ranking sanity")
	var box: Control = menu.get("_box")
	box.visible = false
	await _frames(2)
	_check(hero.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED and not hero.visible, "hero stops rendering while an overlay hides the menu column")
	box.visible = true
	await _frames(2)
	_check(hero.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS and hero.visible, "hero renders again when the menu column returns")
	var viewport := hero.viewport
	menu.queue_free()
	await _frames(3)
	_check(not is_instance_valid(viewport), "viewport freed with the menu")
	for outcome in ["VICTORY", "DEFEAT"]:
		var results := AshResultsScreen.new()
		root.add_child(results)
		results.show_results({"outcome": outcome})
		await _frames(AshHeroPreview.BUILD_DELAY_FRAMES + 3)
		_check(results.hero != null and results.hero.built, "%s: results hero built" % outcome)
		_check((results.hero.modulate.v < 0.6) == (outcome == "DEFEAT"), "%s: dimmed only on defeat" % outcome)
		var panel_left: float = (results.get_viewport().get_visible_rect().size.x - results.get("_panel").get_combined_minimum_size().x) * 0.5
		_check(results.hero.offset_right <= panel_left and results.hero.offset_right > results.hero.offset_left, "%s: hero sits left of the stat panel without overlapping it" % outcome)
		results.queue_free()
		await _frames(2)
	IsolatedUserConfig.end()
	print("MENU_HERO_SMOKE failures=%d %s" % [_failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
