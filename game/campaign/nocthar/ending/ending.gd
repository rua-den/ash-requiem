extends "res://game/campaign/late/ending_view.gd"
const Story := preload("res://game/campaign/nocthar/story/nocthar_story.gd")
const ART := preload("res://game/campaign/nocthar/art/ending.webp")

func chapter_plate() -> Texture2D:
	return ART

func chapter_title() -> String:
	return "SEAL VII    /    THE UNOPENED LETTERS"

func chapter_lines() -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for key: StringName in [&"ending", &"rift_hook"]:
		lines.append_array(Story.lines(key))
	return lines

func acknowledge() -> bool:
	var run := NoctharChapter.run
	return run == null or not run.chapter_complete or not run.ending_pending or run.finish_ending()
