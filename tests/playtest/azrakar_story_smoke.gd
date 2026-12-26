extends "res://tests/playtest/support/campaign_story_probe.gd"
## Checks the authorship and agency of the VIII script, not the six-arm encounter, physical rescue or eight-ID gate.

const Story := preload("res://game/campaign/azrakar/story/azrakar_story.gd")
const EVENTS: Array[StringName] = [&"pillars", &"paired_hands", &"slab", &"tur_truth", &"yield", &"missed", &"cover", &"eighth", &"sockets"]
const SPEAKERS: Array[String] = ["KANE", "KAGARI", "TUR", "SOLDIER"]

func _run() -> void:
	await _probe_story(Story, EVENTS, SPEAKERS)
	var reply: Array[Dictionary] = Story.lines(&"tur_truth")
	_check(reply[0].speaker == "KANE" and reply[1].speaker == "TUR", "Tur answers for his order; Kane does not absolve him")
	_check(Story.lines(&"eighth")[0].speaker == "SOLDIER" and
		str(Story.lines(&"yield")).to_lower().contains("someone under"), "the person sheltered is distinct from the one surrendering the weapon")
	_check(str(Story.lines(&"sockets")).to_lower().contains("not another seal"), "the ninth fight has no ninth seal")
	_finish("AZRAKAR_STORY_SMOKE")
