extends SceneTree
## HUD hints smoke: premise card (key + timeout dismiss), soul absorb prompt/progress/flash, controls hint strip.

func _initialize() -> void:
	call_deferred("_run")

func _key_event(action: String) -> InputEventKey:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var k := (ev as InputEventKey).duplicate() as InputEventKey
			k.pressed = true
			return k
	return null

func _run() -> void:
	var checks := {}
	IsolatedUserConfig.begin("hud_hints_smoke")
	InputSettings.apply_saved()

	# premise card: dismiss by key
	var card := AshIntroCard.new()
	var dismissed_count := [0]
	card.dismissed.connect(func() -> void: dismissed_count[0] += 1)
	card.show_intro(root)
	await process_frame
	checks["card shown"] = card.is_open and card.is_inside_tree()
	checks["card text"] = AshIntroCard.GOAL.contains("Survive 3 waves") and AshIntroCard.ADVICE.contains("Answer with steel.") and not AshIntroCard.HOOK.is_empty()
	card._input(_key_event("attack"))
	checks["card key dismiss"] = not card.is_open and dismissed_count[0] == 1
	card._input(_key_event("attack"))
	checks["card dismiss once"] = dismissed_count[0] == 1
	# premise card: dismiss by timeout
	var card2 := AshIntroCard.new()
	var d2 := [0]
	card2.dismissed.connect(func() -> void: d2[0] += 1)
	card2.show_intro(root)
	card2.set_process(false)
	card2._process(7.9)
	checks["card open before timeout"] = card2.is_open
	card2._process(0.2)
	checks["card timeout dismiss"] = not card2.is_open and d2[0] == 1
	var card3 := AshIntroCard.new()
	card3.show_intro(root)
	card3._input(_key_event("move_up"))
	checks["card ignores move key"] = card3.is_open
	card3.dismiss()

	# soul hints
	var hud := load("res://game/ui/playtest_hud.gd").new() as CanvasLayer
	root.add_child(hud)
	var previous_mode := PlaytestSession.mode
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	hud.set_stats({"weapons": ["Vesper", ""]})
	checks["one story weapon hides the empty slot and switch key"] = hud.weapon_slots.single_story_weapon and hud.weapon_slots.key_text.is_empty()
	hud.set_stats({"weapons": ["Vesper", "Moon"]})
	checks["two story weapons restore switch"] = not hud.weapon_slots.single_story_weapon and not hud.weapon_slots.key_text.is_empty()
	PlaytestSession.mode = PlaytestSession.Mode.LAB
	hud.set_stats({"weapons": ["Vesper", ""]})
	checks["Lab keeps the slot and key"] = not hud.weapon_slots.single_story_weapon and not hud.weapon_slots.key_text.is_empty()
	PlaytestSession.mode = previous_mode
	await process_frame
	var player := Node3D.new()
	var motor := Node3D.new()
	motor.name = "Motor"
	player.add_child(motor)
	root.add_child(player)
	var director := AshSoulDirector.new()
	root.add_child(director)
	hud.bind_souls(director, player)
	hud._process(0.016)
	checks["no prompt without souls"] = not hud.absorb_prompt.visible and not hud.absorb_ring.visible
	director.rules.spawn(Vector3(50, 0, 0), 1, 0)
	hud._process(0.016)
	checks["prompt for a far soul (absorb has no range)"] = hud.absorb_prompt.visible and hud.absorb_prompt.text.begins_with("Press [") and hud.absorb_prompt.text.contains("Absorb Soul")
	checks["prompt shows bound key"] = hud.absorb_prompt.text.contains(InputSettings.get_binding_text("absorb_souls"))
	director.rules.begin_absorb(motor.global_position, 0, true, true)
	director.tick = director.rules.tuning.absorb_startup_ticks / 2
	hud._process(0.016)
	checks["progress while absorbing"] = hud.absorb_ring.visible and hud.absorb_ring.progress > 0.4 and hud.absorb_ring.progress < 0.6 and not hud.absorb_prompt.visible
	director.absorbed.emit(1, 7.0)
	checks["absorbed flash"] = hud._absorb_flash_label.text == "Absorbed +7 HP" and hud._absorb_flash_label.modulate.a > 0.9
	director.absorb_lost.emit("hit")
	checks["broken flash"] = hud._absorb_flash_label.text == "Absorb broken"
	director.rules.interrupt()
	hud._process(0.016)
	checks["ring hides after absorb"] = not hud.absorb_ring.visible

	# controls hint strip
	hud.show_controls_hint()
	checks["controls hint shown"] = hud.controls_hint.modulate.a > 0.9 and hud.controls_hint.text.contains("Dodge")
	var zin := InputSettings.get_binding_text(InputSettings.ZOOM_IN_ACTION)
	var zout := InputSettings.get_binding_text(InputSettings.ZOOM_OUT_ACTION)
	checks["strip lists zoom keys"] = zin != "(unbound)" and hud.controls_hint.text.contains("%s/%s Zoom" % [zin, zout])
	checks["F1 list lists zoom keys"] = hud.controls_text().contains("%s/%s camera zoom" % [zin, zout])
	var zin_key := InputSettings.current_key(InputSettings.ZOOM_IN_ACTION)
	InputSettings.set_binding(InputSettings.ZOOM_IN_ACTION, KEY_Z)
	checks["zoom hint follows rebinding"] = hud.controls_hint_text().contains("Z/%s Zoom" % zout)
	InputSettings.set_binding(InputSettings.ZOOM_IN_ACTION, zin_key)
	hud._process(14.0)
	checks["controls hint still up"] = hud.controls_hint.modulate.a > 0.0
	hud._process(1.5)
	checks["controls hint fades"] = hud.controls_hint.modulate.a == 0.0

	# PauseMenu owns the F1 panel now. HUD's half of that contract: cancel and suppress the strip while paused.
	hud.show_controls_hint()
	hud.dismiss_controls_hint()
	paused = true
	checks["quick controls hides strip"] = not hud.controls_hint.is_visible_in_tree() and hud.controls_hint.modulate.a == 0.0
	hud.show_controls_hint()
	checks["strip skipped while panel open"] = hud.controls_hint.modulate.a == 0.0
	paused = false
	hud.show_controls_hint()
	checks["strip returns when panel closed"] = hud.controls_hint.is_visible_in_tree() and hud.controls_hint.modulate.a > 0.9

	# Practice death text says how to start over: there is no restart key, only the pause menu button.
	var mode_before := PlaytestSession.mode
	for row: Array in [[PlaytestSession.Mode.TRAINING, false, "RESTART TRAINING"], [PlaytestSession.Mode.LAB, false, "RESTART LAB"], [PlaytestSession.Mode.TRAINING, true, "RESTART TUTORIAL"]]:
		PlaytestSession.mode = row[0]
		PlaytestSession.tutorial = row[1]
		hud.refresh_controls()
		checks["death text names %s" % row[2]] = hud.death_label.text == "YOU DIED" and hud.death_hint.text == "Open the pause menu (Esc / Pad Start) and choose %s" % row[2]
		checks["%s: no restart key in the F1 list" % row[2]] = hud.controls_text().contains("restart from the pause menu") and not hud.controls_text().contains("R restart")
	PlaytestSession.tutorial = false
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	hud.refresh_controls()
	checks["a scored death offers no restart"] = hud.death_hint.text.is_empty() and not hud.controls_text().contains("restart")
	PlaytestSession.mode = mode_before

	var fails := 0
	for name in checks:
		if checks[name]:
			print("HUD_HINTS PASS %s" % name)
		else:
			fails += 1
			print("HUD_HINTS FAIL %s" % name)
	print("HUD_HINTS %s" % ("FAILED" if fails > 0 else "OK"))
	IsolatedUserConfig.end()
	quit(1 if fails > 0 else 0)
