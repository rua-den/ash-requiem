extends "res://tests/playtest/azrakar_rules_smoke.gd"
## The azrakar fight course with another weapon:
##   godot --headless --fixed-fps 60 --path . --script res://tests/tools/arsenal_boss_bot/course_azrakar.gd -- weapon=bow
## The course bot is timed for Vesper: read a failed check before calling it a broken rule.

const Force := preload("res://tests/tools/arsenal_boss_bot/force_weapon.gd")

func _initialize() -> void:
	Force.attach(self)
	super._initialize()
