extends "res://tests/playtest/support/smoke_base.gd"
## VI subtitles and who receives the bowl. Separate full-route tests must prove saves, the real cart and all roots.

const Story := preload("res://game/campaign/gharoth/story/gharoth_story.gd")
const EVENTS: Array[StringName] = [&"cart", &"wrong_root", &"cart_free", &"road_repaired", &"ration_station", &"grove", &"far_knot", &"shell", &"yield", &"ending", &"tunnel_hook"]

func _run() -> void:
	var subs := AshCampaignSubtitles.new()
	root.add_child(subs)
	await process_frame
	var replay_line_count := 0
	for event: StringName in EVENTS:
		var queue: Array[Dictionary] = Story.lines(event)
		_check(not queue.is_empty(), "registered VI beat: " + str(event))
		for row: Dictionary in queue:
			var who: String = row.get("speaker", "")
			var words: String = row.get("text", "")
			_check(who in ["KANE", "KAGARI", "CARTER", "CHILD"] and not words.is_empty(), "no invented boss VO or blank cue")
			subs.say(who, words)
			await process_frame
			_check(subs.speaker() == who and subs.line() == words and root.get_visible_rect().encloses(subs.box()),
				"visible line: %s" % words)
			replay_line_count += 1
			subs.clear()
	_check(Story.lines(&"road_repaired")[0].text.contains("Another wagon"),
		"optional road repair pays off future civilian passage, not loot")
	var station: Array[Dictionary] = Story.lines(&"ration_station")
	_check(station.size() == 2 and station[0].speaker == "KANE" and "empty bowl" in station[0].text
		and "One sack" in station[0].text and station[1].speaker == "KAGARI" and "next wagon" in station[1].text,
		"separate ration shelf is a future meal, not an item Kane is rewarded")
	var end: Array[Dictionary] = Story.lines(&"ending")
	_check(end.size() == 2 and end[0].speaker == "CHILD" and end[1].speaker == "CARTER",
		"the child recognizes the bowl and the carter returns it, not a pickup reward")
	var unknown: Array[Dictionary] = Story.lines(&"seal")
	_check(unknown.is_empty() and replay_line_count > EVENTS.size(), "no implicit seal dialog or empty chapter")
	subs.free()
	_finish("GHAROTH_STORY_SMOKE")
