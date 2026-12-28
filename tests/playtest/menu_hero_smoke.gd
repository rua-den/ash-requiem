extends SceneTree
## Static main-menu backdrop, transparent fighter portraits and a live Results hero in a standing Idle clip.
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

func _check_studio(viewport: SubViewport, label: String) -> void:
	_check(viewport != null and viewport.transparent_bg and viewport.own_world_3d, label + " composites its own transparent world")
	if viewport == null:
		return
	var world: Node = viewport.get_child(0)
	var fill: DirectionalLight3D = world.get_node_or_null("FillLight")
	var rim: DirectionalLight3D = world.get_node_or_null("RimLight")
	var camera: Camera3D = viewport.get_camera_3d()
	_check(fill != null and rim != null and camera != null, label + " has camera, fill and rim")
	if fill == null or rim == null or camera == null:
		return
	var toward_camera: Vector3 = camera.global_basis.z
	_check(fill.global_basis.z.dot(toward_camera) > 0.0 and fill.light_color.b > fill.light_color.r, label + " has cool fill from the camera side")
	_check(rim.global_basis.z.dot(toward_camera) < 0.0 and rim.light_color.r > rim.light_color.b, label + " has warm rim from behind")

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
	await _frames(CharacterSelect.PORTRAIT_DELAY_FRAMES + 1)
	_check_studio(character_select._portrait_views[0], "fighter card")
	character_select._close()
	await _frames(2)
	_check(box.visible and menu.get_viewport().gui_get_focus_owner() == menu.get("play_button"), "closing character select restores ENTER THE LAB focus")
	var entries: Array[Button] = menu.buttons
	_check(entries.filter(func(button: Button) -> bool: return button.text == "TRAINING").is_empty()
		and entries.filter(func(button: Button) -> bool: return button.text == "ENTER LAB").size() == 1,
		"main menu exposes one Lab entry and no duplicate Training button")
	var found := entries.filter(func(button: Button) -> bool: return button.text == "3-WAVE CHALLENGE")
	_check(found.size() == 1, "main menu offers the 3-Wave Challenge")
	if found.size() == 1:
		var challenge: Button = found[0]
		var at := entries.find(challenge)
		_check(at == entries.find(menu.get("play_button")) + 1, "3-Wave Challenge sits directly under ENTER LAB")
		_check(String(challenge.get_meta(&"menu_description")).contains("Scored") and String(challenge.get_meta(&"menu_description")).contains("rewards")
			and String(menu.play_button.get_meta(&"menu_description")).contains("No rewards"), "descriptions tell the scored run from practice")
		_check(menu.play_button.get_node(menu.play_button.focus_neighbor_bottom) == challenge
			and menu.play_button.get_node(menu.play_button.focus_next) == challenge
			and challenge.get_node(challenge.focus_neighbor_top) == menu.play_button
			and challenge.get_node(challenge.focus_neighbor_bottom) == entries[at + 1], "focus order runs through the Challenge")
		for pressed: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			click.position = challenge.get_global_rect().get_center()
			click.global_position = click.position
			root.push_input(click, true)
		await _frames(2)
		_check(character_select.visible and PlaytestSession.mode != PlaytestSession.Mode.CAMPAIGN and not PlaytestSession.endless,
			"clicking the Challenge opens fighter select")
		character_select._close()
		await _frames(2)
		_check(menu.get_viewport().gui_get_focus_owner() == challenge, "closing its fighter select restores Challenge focus")
		var footer: Control = menu.get("_footer")
		_check(box.get_global_rect().position.y >= 0.0 and box.get_global_rect().end.y <= footer.get_global_rect().position.y,
			"menu column fits above the footer")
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
		_check_studio(results.hero.viewport, outcome + " figure")
		_check(not results.hero.player.has_node("GroundImpact"), "%s: results omit combat impact meshes" % outcome)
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
