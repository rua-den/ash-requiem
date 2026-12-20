extends SceneTree
## Fighter Select builds only the cursor fighter's 3D preview on open; the others on first focus or skin change.
## Previews stay cached while the screen is open and everything is freed on close.
##   godot --headless --path . --script res://tests/playtest/select_lazy_preview_smoke.gd

var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _built(select: CharacterSelect) -> int:
	var n := 0
	for p in select._previews:
		if p != null:
			n += 1
	return n

func _run() -> void:
	IsolatedUserConfig.begin("select_lazy_preview")
	PlaytestSession.intro_seen = true
	var select := CharacterSelect.new()
	root.add_child(select)
	select.open(PlaytestSession.Mode.PLAY)
	await process_frame
	await process_frame
	var n := select.cards.size()
	_check(n == 2 and n == CharacterRegistry.ids().size(), "both fighter cards listed (%d)" % n)
	_check(_built(select) == 1, "only one preview built on open (%d)" % _built(select))
	var first := select._cursor
	_check(select._previews[first] != null, "the cursor fighter's preview is the built one")
	var other := (first + 1) % n
	_check(select._preview_players[other] == null and select._preview_holders[other].find_children("*", "SubViewport", true, false).is_empty(), "unfocused fighter has no preview viewport")
	select.cards[other].grab_focus()
	await process_frame
	_check(_built(select) == 2 and select._previews[other] != null, "focusing a card builds its preview")
	var kept: Node3D = select._previews[first]
	select.cards[first].grab_focus()
	await process_frame
	_check(_built(select) == 2 and select._previews[first] == kept, "preview is cached, not rebuilt, on return")
	# Reopen to exercise a skin change before the other fighter has been focused.
	select._close()
	await process_frame
	_check(select._previews.is_empty() and select._stage.get_child_count() == 0 and select.cards.is_empty(), "close frees every preview and card")
	select.open(PlaytestSession.Mode.PLAY)
	await process_frame
	first = select._cursor
	other = (first + 1) % n
	_check(_built(select) == 1 and select._previews[other] == null, "reopen starts with one preview")
	kept = select._previews[first]
	select.cycle_skin(other, 1)
	await process_frame
	_check(_built(select) == 2 and select._preview_players[other] != null, "skin change builds the unfocused preview")
	_check(select._previews[first] == kept, "skin change leaves the active preview cached")
	var rot := select._previews[first].rotation.y
	await process_frame
	await process_frame
	_check(not is_equal_approx(select._previews[first].rotation.y, rot), "preview rotation still advances with unbuilt slots")
	select._close()
	await process_frame
	await process_frame
	_check(select._previews.is_empty() and select._stage.get_child_count() == 0 and select.cards.is_empty(), "close frees every preview and card")
	select.queue_free()
	await process_frame
	await _check_mode_and_copy()
	IsolatedUserConfig.end()
	print("SELECT_LAZY_PREVIEW_SMOKE failures=%d %s" % [_failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)

func _check_mode_and_copy() -> void:
	root.size = Vector2i(1280, 720)
	var menu: Node = (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	var select: CharacterSelect = menu.character_select
	for entry: Array in [[menu.play_button, "THE LAB"], [menu._training_button, "TRAINING"], [menu._endless_button, "ENDLESS"]]:
		(entry[0] as Button).pressed.emit()
		await process_frame
		await process_frame
		_check(select.visible and select._mode_line.text == entry[1], "%s mode on fighter select (got %s)" % [entry[1], select._mode_line.text])
		select.back_button.pressed.emit()
		await process_frame
	menu._endless_button.pressed.emit()
	await process_frame
	var kagari: int = CharacterRegistry.ids().find(&"kagari")
	select.cards[kagari].grab_focus()
	await process_frame
	await process_frame
	var panel: Control = select._info_panels[kagari]
	var ability: Label = panel.get_node("Ability").find_children("*", "Label", true, false)[1] as Label
	var passive: Label = panel.get_node("Passive").find_children("*", "Label", true, false)[1] as Label
	var ability_text: String = ability.text.replace("\u00a0", " ").to_lower()
	var passive_text: String = passive.text.replace("\u00a0", " ").to_lower()
	_check(ability_text.contains("half speed") and ability_text.contains("6 s"), "Kagari's ability shows enemy slow and six-second duration")
	_check(passive_text.contains("perfect guard") and passive_text.contains("10 hp") and passive_text.contains("active ward") and passive_text.contains("1.5 s"), "Kagari's passive shows the heal and active ward extension")
	for body: Label in [ability, passive]:
		_check(body.is_visible_in_tree() and body.get_visible_line_count() == body.get_line_count() and body.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and select._info_stage.get_global_rect().encloses(body.get_global_rect()), "feature copy is not truncated or clipped at 1280x720: %s" % body.text)
	select.back_button.pressed.emit()
	menu.queue_free()
	await process_frame
	await process_frame
	PlaytestSession.endless = false
