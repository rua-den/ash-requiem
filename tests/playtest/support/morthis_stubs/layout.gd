extends Node3D
## Stand-in for the Morthis terrain (M2): one flat floor, the PLAN's markers along -z.

const PLAYER_FENCE_LAYER := 1 << 5
## group -> [entry z, far z, centre x, width]
const FLOORS := {
	"10a": [-4.0, -16.0, 0.0, 14.0], "10b": [-18.0, -30.0, 0.0, 14.0], "10c": [-32.0, -44.0, 0.0, 14.0],
	"W": [-33.0, -44.0, 15.0, 10.0], "10d": [-46.0, -58.0, 0.0, 14.0], "10e": [-60.0, -72.0, 0.0, 14.0],
	"10f": [-74.0, -86.0, 0.0, 14.0], "10z": [-90.0, -110.0, 0.0, 20.0],
}
const MARKS := {
	"map_entry": Vector3(0, 0, 0), "M5_ENTRY": Vector3(0, 0, 0), "M5_WELL": Vector3(0, 0, -45),
	"M5_COURT": Vector3(0, 0, -87), "two_at_well": Vector3(15, 0, -38), "well": Vector3(18, 0, -40),
	"plate_688": Vector3(-5, 0, -24), "plate_702": Vector3(-5, 0, -66), "small_bell": Vector3(5, 0, -80),
	"last_plate": Vector3(3, 0, -105), "kagari_start": Vector3(-2, 0, 1), "arrow_from": Vector3(0, 0, -14),
	"10z_center": Vector3(0, 0, -100), "10z_string_1": Vector3(-6, 0, -96), "10z_string_2": Vector3(6, 0, -96),
	"10z_string_3": Vector3(-6, 0, -104), "10z_string_4": Vector3(6, 0, -104),
}

var points: Dictionary = {}
var _areas: Dictionary = {}

func build(_stage: int) -> void:
	points = MARKS.duplicate()
	var data := preload("res://game/campaign/morthis/logic/encounter_data.tres")
	for id: String in FLOORS:
		var row: Array = FLOORS[id]
		points[id] = Vector3(row[2], 0, row[0])
		_areas[id] = AABB(Vector3(row[2] - row[3] * 0.5, 0, row[1]), Vector3(row[3], 1, row[0] - row[1]))
		var index := 0
		for actor: Dictionary in data.actor_list(id):
			points[actor.id] = Vector3(row[2] - 3.0 + 2.0 * index, 0, row[0] - 8.0)
			index += 1
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 130)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, -55)
	add_child(floor_body)

func point(id: String) -> Vector3:
	return points.get(id, Vector3.INF)

func area(id: String) -> AABB:
	return _areas.get(id, AABB())

# The route fixture is rectangular; expose the same cross-section interface as the real cliff.
func gate_span(id: String, _north: bool) -> Vector2:
	var box: AABB = area(id)
	return Vector2(box.position.x, box.end.x)

func fight_span(id: String, z: float) -> Vector2:
	var box: AABB = area(id)
	return gate_span(id, false) if z >= box.position.z and z <= box.end.z else Vector2(INF, INF)

func court_rim() -> PackedVector2Array:
	var b: AABB = area("10z")
	return PackedVector2Array([Vector2(b.position.x, b.position.z), Vector2(b.end.x, b.position.z),
		Vector2(b.end.x, b.end.z), Vector2(b.position.x, b.end.z)])
