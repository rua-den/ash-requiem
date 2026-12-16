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
	IsolatedUserConfig.end()
	print("SELECT_LAZY_PREVIEW_SMOKE failures=%d %s" % [_failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
