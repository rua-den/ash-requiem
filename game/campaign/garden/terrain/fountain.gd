extends "res://game/campaign/garden/terrain/terrace_strips.gd"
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
	_terrace_strip("FountainCourt", [
		Vector4(-126, -9.65, 9.55, 5), Vector4(-127.7, -9.85, 9.85, 5), Vector4(-130, -11.65, 10.3, 5),
		Vector4(-132.7, -12.15, 10.9, 5), Vector4(-135.1, -10.85, 9.15, 5), Vector4(-137.1, -10.75, 10.25, 5),
		Vector4(-140.1, -12.25, 12.25, 5), Vector4(-142.9, -12.05, 12.05, 5), Vector4(-145.4, -10, 9.5, 5),
		Vector4(-147, -9.65, 9.8, 5), Vector4(-148.8, -10.6, 10.5, 5), Vector4(-150, -9.7, 8.9, 5),
	], ROCK)
	_group("09", "FountainCourt", Vector2(0, -130), [Vector2(0, -139.5)])
	_mark("09_center", COURT_CENTER.x, COURT_CENTER.y, COURT_CENTER.z)
	_mark("map_exit", 0, COURT_FLOOR, -146.5)
	# The fountain stands on the north side, clear of the fight and of the camera line.
	_prop(0, COURT_FLOOR, -148.8, Vector3(6.0, 1.1, 1.6))
	_box("FountainWater", Vector3(0, COURT_FLOOR + 1.12, -148.8), Vector3(5.4, 0.06, 1.1), WATER, false)
	_box("FountainSpire", Vector3(0, COURT_FLOOR + 1.6, -149.75), Vector3(1.2, 3.2, 0.4), WALL)
