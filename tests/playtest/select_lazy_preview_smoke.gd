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
	_check(n >= 4, "all fighter cards listed (%d)" % n)
	_check(_built(select) == 1, "only one preview built on open (%d)" % _built(select))
	var first := select._cursor
	_check(select._previews[first] != null, "the cursor fighter's preview is the built one")
	var other := (first + 1) % n
	_check(select._preview_players[other] == null and select._preview_holders[other].find_child("*", true, false) == null or select._preview_holders[other].find_children("*", "SubViewport", true, false).is_empty(), "other fighters hold no viewport yet")
	select.cards[other].grab_focus()
	await process_frame
	_check(_built(select) == 2 and select._previews[other] != null, "focusing a card builds its preview")
	var kept: Node3D = select._previews[first]
	select.cards[first].grab_focus()
	await process_frame
	_check(_built(select) == 2 and select._previews[first] == kept, "preview is cached, not rebuilt, on return")
	# A skin change on an unbuilt fighter builds it with the new skin and leaves the rest alone.
	var third := -1
	for i in n:
		if select._previews[i] == null and select._card_skins[i].size() > 1:
			third = i
			break
	if third >= 0:
		select.cycle_skin(third, 1)
		await process_frame
		_check(_built(select) == 3 and select._preview_players[third] != null, "skin change builds that preview")
	# Locked fighters still dim and show the lock overlay once focused.
	for i in n:
		var id: StringName = select.cards[i].get_meta("character_id")
		if not CharacterRegistry.is_unlocked(id):
			select.cards[i].grab_focus()
			await process_frame
			var svc := select._preview_holders[i].get_child(0) as SubViewportContainer
			_check(svc != null and svc.modulate.r < 0.2, "locked fighter preview stays dimmed")
			_check(select._preview_holders[i].find_child("LockedCaption", true, false) != null, "locked overlay present")
			break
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
	IsolatedUserConfig.end()
	print("SELECT_LAZY_PREVIEW_SMOKE failures=%d %s" % [_failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
