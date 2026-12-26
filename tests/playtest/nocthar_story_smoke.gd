extends "res://tests/playtest/support/campaign_story_probe.gd"
## The case explains failed approaches, not a claim that Heaven as a whole saw or rejected the letters.

const Story := preload("res://game/campaign/nocthar/story/nocthar_story.gd")
const EVENTS: Array[StringName] = [&"lamp", &"heel", &"balcony", &"columns", &"false_body", &"true_body", &"case", &"ending", &"rift_hook"]
const SPEAKERS: Array[String] = ["KANE", "KAGARI", "NOCTHAR", "TUR"]

func _run() -> void:
	await _probe_story(Story, EVENTS, SPEAKERS)
	_check(Story.lines(&"false_body")[0].speaker == "KANE" and Story.lines(&"true_body")[0].speaker == "NOCTHAR",
		"empty imprint and living hit have different voices")
	var case_text := str(Story.lines(&"case")).to_lower()
	_check("truce" in case_text and "wax" in case_text and not "heaven" in case_text, "the evidence is a petition and a seal, not a verdict")
	_check(Story.lines(&"ending")[0].text.to_lower().contains("letters"), "letter seals are physically distinguished from the seventh leader seal")
	_finish("NOCTHAR_STORY_SMOKE")
