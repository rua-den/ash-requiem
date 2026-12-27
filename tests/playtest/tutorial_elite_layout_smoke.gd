extends SceneTree
## Tutorial step "elite": the instruction panel must not cover the screen centre, where the elite's head and its
## "!!" telegraph cue appear above the player. Other steps keep the default top placement.
##   godot --headless --path . --script res://tests/playtest/tutorial_elite_layout_smoke.gd

var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures.append(label)

func _step_index(id: String) -> int:
	for i in AshTutorialSteps.STEPS.size():
		if String(AshTutorialSteps.STEPS[i].get("id", "")) == id:
			return i
	return -1

func _run() -> void:
	IsolatedUserConfig.begin("tut_elite_layout")
	var overlay := AshTutorialOverlay.new()
	root.add_child(overlay)
	await process_frame
	var total := AshTutorialSteps.STEPS.size()
	var elite := _step_index("elite")
	var walk := _step_index("move")
	_check(elite >= 0 and bool(AshTutorialSteps.STEPS[elite].get("clear_centre", false)), "elite step asks for a clear screen centre")
	for size in [Vector2i(1280, 720), Vector2i(1024, 576)]:
		root.size = size
		await process_frame
		overlay.show_step(elite, total, AshTutorialSteps.STEPS[elite])
		await process_frame
		await process_frame
		var view := root.get_visible_rect().size
		var rect: Rect2 = overlay._top_panel.get_global_rect()
		var centre := view.x * 0.5
		_check(rect.position.x >= centre + 60.0, "%s: panel starts right of the elite's head column (%.0f vs %.0f)" % [size, rect.position.x, centre + 60.0])
		_check(rect.end.x <= view.x + 0.5, "%s: panel stays on screen (right edge %.0f)" % [size, rect.end.x])
		_check(rect.end.y < view.y * 0.6, "%s: panel leaves the lower half free (bottom %.0f)" % [size, rect.end.y])
		overlay.show_step(walk, total, AshTutorialSteps.STEPS[walk])
		await process_frame
		await process_frame
		var back: Rect2 = overlay._top_panel.get_global_rect()
		_check(absf(back.position.x - (centre - 172.0)) < 1.0, "%s: other steps keep the default placement" % size)
		_check(back.position.y >= 40.0 and back.end.x <= view.x + 0.5,
			"%s: ordinary instruction clears the top-right help strip and stays inside" % size)
	IsolatedUserConfig.end()
	print("TUTORIAL_ELITE_LAYOUT_SMOKE failures=%d %s" % [_failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
