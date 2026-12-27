extends "res://tests/playtest/support/smoke_base.gd"
## Shared presentation checks for late campaign chapters. Their own smokes keep distinct narrative assertions.

func _probe_story(script: GDScript, events: Array[StringName], speakers: Array[String]) -> void:
	var viewer := AshCampaignSubtitles.new()
	root.add_child(viewer)
	await process_frame
	for event: StringName in events:
		var rows: Array[Dictionary] = script.call("lines", event)
		_check(not rows.is_empty(), "registered story beat: " + String(event))
		for row: Dictionary in rows:
			var who: String = row.get("speaker", "")
			var words: String = row.get("text", "")
			_check(who in speakers and not words.strip_edges().is_empty(), "named speaker and words")
			viewer.say(who, words)
			await process_frame
			var box := viewer.box()
			_check(viewer.line() == words and viewer.speaker() == who and box.has_area() and root.get_visible_rect().encloses(box),
				"subtitle fits: %s" % words)
			viewer.clear()
	viewer.free()
	var unknown: Array[Dictionary] = script.call("lines", &"unregistered_probe_event")
	_check(unknown.is_empty(), "unregistered event has no fallback reveal")
