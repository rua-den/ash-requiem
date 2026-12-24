extends RefCounted
## Points the Morthis route at the stand-ins in this folder, and back.

const DIR := "res://tests/playtest/support/morthis_stubs/"
const Field := preload("res://game/campaign/morthis/route/morthis_field.gd")
const Route := preload("res://game/campaign/morthis/route/morthis_route.gd")

static var _kept: Dictionary = {}

static func use() -> void:
	_kept = {"scenes": Field.scene_paths.duplicate(), "boss": Field.boss_path, "layout": Route.layout_path,
		"art": Route.art_path, "companion": Route.companion_path}
	for pair: Array in [["g", "puppet_grunt"], ["p", "puppet_lancer"], ["H", "holder"]]:
		Field.scene_paths[pair[0]] = DIR + pair[1] + ".tscn"
	Field.boss_path = DIR + "morthis.tscn"
	Route.layout_path = DIR + "layout.gd"
	Route.art_path = ""
	Route.companion_path = DIR + "companion.tscn"

static func restore() -> void:
	Field.scene_paths.assign(_kept.scenes)
	Field.boss_path = _kept.boss
	Route.layout_path = _kept.layout
	Route.art_path = _kept.art
	Route.companion_path = _kept.companion
