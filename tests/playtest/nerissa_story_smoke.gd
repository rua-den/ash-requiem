extends "res://tests/playtest/support/smoke_base.gd"
## Authored V dialogue and the positional/timing contract of the existing subtitle UI, not a V gameplay test.

const Story := preload("res://game/campaign/nerissa/story/nerissa_story.gd")
const EVENTS: Array[StringName] = [&"shore", &"tower", &"survivor", &"wrong_step", &"true_step", &"boss_open", &"yield", &"ending", &"root_hook"]
var _boss_is_telling := true

func _run() -> void:
	var subs := AshCampaignSubtitles.new()
	root.add_child(subs)
	await process_frame
	for event: StringName in EVENTS:
		var text: Array[Dictionary] = Story.lines(event)
		_check(not text.is_empty(), "has script for the route's %s event" % event)
		for row: Dictionary in text:
			var who: String = row.get("speaker", "")
			var words: String = row.get("text", "")
			_check((who in ["KANE", "KAGARI", "NERISSA"] or (event == &"survivor" and who == "A REMEMBERED VOICE")) and not words.strip_edges().is_empty(), "valid subtitle")
			subs.say(who, words)
			await process_frame
			_check(subs.line() == words and subs.speaker() == who and root.get_visible_rect().encloses(subs.box()),
				"readable presenter output: %s" % words)
			subs.clear()
	_check(Story.lines(&"wrong_step")[0].speaker == "NERISSA" and Story.lines(&"true_step")[0].speaker == "KAGARI",
		"the memory calls Kane back, the living ally calls him out")
	_check(Story.lines(&"unknown").is_empty(), "no implicit story or ending for unknown events")
	# The first spoken answer after the physical crossing must wait while a boss tell has focus.
	subs.hold = func() -> bool: return _boss_is_telling
	var first: Dictionary = Story.lines(&"boss_open")[0]
	subs.say(first.speaker, first.text)
	await _frames(2)
	_check(subs.line().is_empty() and subs.pending() == 1, "a held attack cue takes priority")
	_boss_is_telling = false
	await _frames(2)
	_check(subs.line() == first.text and subs.pending() == 0, "line plays when attack cue ends")
	subs.free()
	_finish("NERISSA_STORY_SMOKE")
