extends "res://tests/playtest/support/smoke_base.gd"
## Run text through the campaign's real subtitle presenter. The route smoke owns world triggers and seals.

const Story := preload("res://game/campaign/bragor/story/bragor_story.gd")
const Subtitles := preload("res://game/campaign/subtitles.gd")
const EVENTS: Array[StringName] = [&"entry", &"witness", &"anvil", &"first_plate", &"last_plate", &"yield", &"ending", &"nerissa_hook"]

func _run() -> void:
	var subs: AshCampaignSubtitles = Subtitles.new()
	root.add_child(subs)
	await process_frame
	var clues: Dictionary = {}
	for event: StringName in EVENTS:
		var rows: Array[Dictionary] = Story.lines(event)
		_check(not rows.is_empty(), "%s has lines" % event)
		var copy: String = ""
		for line: Dictionary in rows:
			var who: String = line.get("speaker", "")
			var words: String = line.get("text", "")
			_check(who in ["KANE", "KAGARI", "BRAGOR"] and not words.strip_edges().is_empty(), "speaker and line: " + str(event))
			subs.say(who, words)
			await process_frame
			_check(subs.line() == words and subs.speaker() == who, "a real subtitle shows %s's line" % who)
			var box: Rect2 = subs.box()
			_check(box.has_area() and root.get_visible_rect().encloses(box), "visible line fits: " + words)
			subs.clear()
			copy += " " + words.to_lower()
		clues[event] = copy
	_check("cradle" in String(clues[&"anvil"]) and "blade" in String(clues[&"last_plate"]),
		"the player can learn the clamp and blade connection before the skippable ending")
	_check(Story.lines(&"missing").is_empty(), "unknown beat has no fallback reveal")
	var changed: Array[Dictionary] = Story.lines(&"anvil")
	changed[0]["text"] = "changed by presenter"
	_check(Story.lines(&"anvil")[0]["text"] != changed[0]["text"], "a consumer cannot overwrite another run's script")
	subs.free()
	_finish("BRAGOR_STORY_SMOKE")
