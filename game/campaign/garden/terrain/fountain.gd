extends "res://game/campaign/garden/terrain/garden_base.gd"
## The fountain court, the last room of map 4 and Kagari's arena. It builds alone (the court with a
## closed south side) or inside map 4, at the same positions either way.
##
## var court := preload("res://game/campaign/garden/terrain/fountain.gd").new()
## add_child(court)
## court.build(4)

const COURT_FLOOR := 5.0
## South edge and centre of the 24 m square.
const COURT_SOUTH := -126.0
const COURT_CENTER := Vector3(0, COURT_FLOOR, -138)


func _has_map(map: int) -> bool:
	return map == 4


func _author(_map: int) -> void:
	_court()
	_mark("court_start", 0, COURT_FLOOR, -127.5)


## Ground path through the court: "arena" runs from the south side to the north exit.
func path(id: String) -> PackedVector3Array:
	if id == "arena":
		return _path_through(["court_start", "09", "Garden.09.01", "map_exit"])
	return PackedVector3Array()


func _court() -> void:
	_deck("FountainCourt", -12, 12, COURT_SOUTH, COURT_FLOOR, -150, COURT_FLOOR, ROCK)
	_group("09", "FountainCourt", Vector2(0, -130), [Vector2(0, -139.5)])
	_mark("09_center", COURT_CENTER.x, COURT_CENTER.y, COURT_CENTER.z)
	_mark("map_exit", 0, COURT_FLOOR, -146.5)
	# The fountain stands on the north side, clear of the fight and of the camera line.
	_prop(0, COURT_FLOOR, -148.8, Vector3(6.0, 1.1, 1.6))
	_box("FountainWater", Vector3(0, COURT_FLOOR + 1.12, -148.8), Vector3(5.4, 0.06, 1.1), WATER, false)
	_box("FountainSpire", Vector3(0, COURT_FLOOR + 1.6, -149.75), Vector3(1.2, 3.2, 0.4), WALL)
