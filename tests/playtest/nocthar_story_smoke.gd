extends "res://tests/playtest/support/campaign_story_probe.gd"
## The case explains failed approaches, not a claim that Heaven as a whole saw or rejected the letters.

const Story := preload("res://game/campaign/nocthar/story/nocthar_story.gd")
const EVENTS: Array[StringName] = [&"lamp", &"heel", &"balcony", &"docket", &"docket_with_note", &"columns", &"false_body", &"true_body", &"case", &"case_with_note", &"ending", &"rift_hook"]
const SPEAKERS: Array[String] = ["KANE", "KAGARI", "NOCTHAR", "TUR"]

func _run() -> void:
	await _probe_story(Story, EVENTS, SPEAKERS)
	_check(Story.lines(&"false_body")[0].speaker == "KANE" and Story.lines(&"true_body")[0].speaker == "NOCTHAR",
		"empty imprint and living hit have different voices")
	var case_text := str(Story.lines(&"case")).to_lower()
	_check("truce" in case_text and "on the fold" in case_text and "bring my sister home" in case_text and "wax" in case_text
		and not "heaven" in case_text, "the petition shows a personal stake without attributing responsibility")
	_check(Story.lines(&"balcony")[0].text.contains("truce") and Story.lines(&"balcony")[0].text.contains("cuff"),
		"optional note establishes a detail the player can remember")
	var found := Story.lines(&"case_with_note")
	var ordinary := Story.lines(&"case")
	_check(found.size() == ordinary.size() and "cuff" in found[0].text and "sister" in found[0].text
		and found[1] == ordinary[1] and found[2] == ordinary[2],
		"optional route callback preserves the same required story and contact window")
	_check(Story.lines(&"ending")[0].text.to_lower().contains("letters"), "letter seals are physically distinguished from the seventh leader seal")
	_finish("NOCTHAR_STORY_SMOKE")
