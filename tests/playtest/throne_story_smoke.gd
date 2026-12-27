extends "res://tests/playtest/support/campaign_story_probe.gd"
## Confirms Part I voice/quiet presentation boundaries, not the eight-ID gate, final strike or campaign exit.

const Story := preload("res://game/campaign/throne/story/throne_story.gd")
const EVENTS: Array[StringName] = [&"grooves", &"shield", &"stone", &"ward", &"crown", &"await_order", &"withdrawal", &"cradle", &"farewell"]
const SPEAKERS: Array[String] = ["KAGARI", "KANE", "MALACHAR", "SOLDIER", "TUR"]

func _run() -> void:
	await _probe_story(Story, EVENTS, SPEAKERS)
	var awaiting: Array[Dictionary] = Story.lines(&"await_order")
	var order: Array[Dictionary] = Story.lines(&"withdrawal")
	_check(awaiting.size() == 1 and awaiting[0].speaker != "KANE" and order.size() == 1 and order[0].speaker == "KANE",
		"winning does not speak the order in Kane's place")
	_check(Story.ORDER_ACTION_LABEL.to_lower().contains("withdraw") and order[0].text.to_lower().contains("all the wounded"),
		"the control declares its intention; no side excluded from aid")
	_check(Story.lines(&"cradle")[0].speaker == "SOLDIER" and Story.lines(&"farewell")[0].speaker == "TUR",
		"the person in the Cradle speaks, then Tur says goodbye")
	_check(Story.lines(&"apples").is_empty() and is_equal_approx(Story.APPLE_HOLD_SECONDS, 4.0),
		"the two apples have four quiet seconds, not an unapproved voiceover")
	_finish("THRONE_STORY_SMOKE")
