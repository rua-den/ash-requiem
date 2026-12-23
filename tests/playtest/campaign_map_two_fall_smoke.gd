extends SmokeBase
## Campaign map two: jumps, follow-up jumps and dodges into every edge of the deck with
## real input, then the whole walkable route on foot, and the things that must ignore
## the unseen player walls.

const Layout := preload("res://game/campaign/veyr/terrain/layout.gd")
## [label, start (deck height), outward direction]
const EDGES := [
	["forge west", Vector3(-7, 8, -30), Vector3.LEFT],
	["forge east", Vector3(7, 8, -34), Vector3.RIGHT],
	["forge south wall", Vector3(4, 8, 11), Vector3.BACK],
	["vault junction west", Vector3(-7, 8, -42), Vector3.LEFT],
	["approach east", Vector3(7, 8, -50), Vector3.RIGHT],
	["approach narrowing west", Vector3(-4.5, 8, -63.8), Vector3.LEFT],
	["approach narrowing east", Vector3(4.5, 8, -63.8), Vector3.RIGHT],
	["red ramp east", Vector3(2, 10, -70), Vector3.RIGHT],
	["banner widening east", Vector3(6, 12, -81.5), Vector3.RIGHT],
	["banner court west", Vector3(-11, 12, -95), Vector3.LEFT],
	["banner end", Vector3(5, 12, -107), Vector3.FORWARD],
	["vault passage south", Vector3(10, 8, -40), Vector3.BACK],
	["vault passage north", Vector3(10, 8, -44), Vector3.FORWARD],
	["vault south", Vector3(19.5, 8, -37), Vector3.BACK],
	["vault north", Vector3(19.5, 8, -47), Vector3.FORWARD],
	["vault east", Vector3(25.5, 8, -40), Vector3.RIGHT],
	["vault west, south corner", Vector3(13.5, 8, -37.5), Vector3.LEFT],
	["vault west, north corner", Vector3(13.5, 8, -46.5), Vector3.LEFT],
]
const MOVES: Array[String] = ["walk", "jump", "follow jump", "dodge", "jump+dodge", "high jump"]

var _arena: Node
var _motor: CharacterBody3D

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 93
	IsolatedUserConfig.begin("campaign_map_two_fall")
	VeyrChapter.save_path = "user://campaign_map_two_fall_%d.cfg" % OS.get_process_id()
	_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "Fresh run")
	change_scene_to_file(VeyrChapter.MAP_TWO_SCENE)
	await scene_changed
	await _frames(30)
	_arena = current_scene
	input_target = _arena.player
	_motor = _arena.player.get_node("Motor")
	# Encounters, gates and waves stay asleep; the fall recovery still runs.
	_arena.finished = true
	for edge: Array in EDGES:
		await _push_edge(edge)
	await _route_stays_open()
	await _others_ignore_the_fence()
	DirAccess.remove_absolute(VeyrChapter.save_path)
	IsolatedUserConfig.end()
	_finish("CAMPAIGN_MAP_TWO_FALL_SMOKE")

func _move_key(action: StringName, pressed: bool) -> void:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			_key((event as InputEventKey).physical_keycode, pressed)
			return

## Holds the movement keys that walk along a world direction under the turned camera.
func _steer(direction: Vector3) -> void:
	var right: float = direction.dot(_arena.player.camera_right)
	var back: float = direction.dot(_arena.player.camera_back)
	_move_key(&"move_right", right > 0.38)
	_move_key(&"move_left", right < -0.38)
	_move_key(&"move_down", back > 0.38)
	_move_key(&"move_up", back < -0.38)

func _place(feet: Vector3) -> void:
	_motor.global_position = feet + Vector3.UP * 0.91
	_motor.velocity = Vector3.ZERO
	_motor.reset_physics_interpolation()
	_arena._last_safe = _motor.global_position
	_arena.set("_floor_y", _motor.global_position.y)
	_arena.camera_rig.teleport_to_floor(feet.y)
	await _frames(20)

func _over_deck() -> bool:
	var at := _motor.global_position
	var ray := PhysicsRayQueryParameters3D.create(at, at - Vector3.UP * 12.0, 1)
	return not _motor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

## Every move into one edge; none may leave the deck or cost a fall.
func _push_edge(edge: Array) -> void:
	var direction: Vector3 = edge[2]
	for move: String in MOVES:
		await _place(edge[1])
		var falls: int = _arena.player_falls
		var left_deck := Vector3.INF
		_steer(direction)
		for frame: int in range(120):
			if move.begins_with("jump") and frame % 50 == 5:
				_move_key(&"jump", true)
			elif move.begins_with("jump") and frame % 50 == 15:
				_move_key(&"jump", false)
			if move == "follow jump" and (frame % 50 == 5 or frame % 50 == 22):
				_move_key(&"jump", true)
			elif move == "follow jump" and (frame % 50 == 10 or frame % 50 == 27):
				_move_key(&"jump", false)
			if move.ends_with("dodge") and frame % 40 == 18:
				_move_key(&"dodge", true)
			elif move.ends_with("dodge") and frame % 40 == 20:
				_move_key(&"dodge", false)
			if move == "high jump" and frame % 60 == 12:
				_motor.launch(9.5)
			await physics_frame
			if not left_deck.is_finite() and not _over_deck():
				left_deck = _motor.global_position
		_steer(Vector3.ZERO)
		await _frames(40)
		_check(_arena.player_falls == falls and not left_deck.is_finite(),
			"%s: %s stays on the deck (falls %d, left the deck at %s)"
			% [edge[0], move, _arena.player_falls - falls, left_deck])

## Walks every authored path and back with the gates open; a wall across one stops the walk.
func _route_stays_open() -> void:
	var route: RefCounted = _arena._campaign_route
	route.passages.update_gate("red_door", true)
	route.passages.update_gate("vault_gate", true)
	var layout: Node3D = route.layout
	var legs: Array[PackedVector3Array] = [
		PackedVector3Array([layout.point("map_return"), layout.point("map_entry")]),
		layout.path("forge"), layout.path("vault"), layout.path("boss")]
	for index: int in range(legs.size()):
		for reverse: bool in [false, true]:
			var leg: PackedVector3Array = legs[index].duplicate()
			if reverse:
				leg.reverse()
			await _walk(leg, "leg %d%s" % [index, " back" if reverse else ""])

func _walk(leg: PackedVector3Array, label: String) -> void:
	await _place(leg[0])
	var falls: int = _arena.player_falls
	var reached := 0
	for waypoint: Vector3 in leg.slice(1):
		for frame: int in range(900):
			var offset := waypoint - _motor.global_position
			offset.y = 0.0
			if offset.length() < 0.6:
				reached += 1
				break
			_steer(offset.normalized())
			await physics_frame
	_steer(Vector3.ZERO)
	await _frames(10)
	_check(reached == leg.size() - 1 and _arena.player_falls == falls,
		"Route %s is open on foot (%d/%d, at %s)" % [label, reached, leg.size() - 1, _motor.global_position])

func _others_ignore_the_fence() -> void:
	await _place(Vector3(-6, 8, -30))
	var space := _motor.get_world_3d().direct_space_state
	var from := Vector3(-7, 10.5, -30)
	var to := Vector3(-9, 10.5, -30)
	_check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Layout.PLAYER_FENCE_LAYER)).is_empty(),
		"A player wall stands above the forge parapet")
	# Camera, sight lines, bolts, arrows and enemy ground checks all cast on layer one.
	_check(space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty(),
		"Layer one passes above the parapet")
	_check(_arena.player._issen_sight_clear(Vector3(-11, 9.3, -30)), "Sight ray passes above the parapet")
	for kind: String in ["grunt/G", "boss/V"]:
		var path: String = "res://game/enemy/grunt.tscn" if kind == "grunt/G" \
			else "res://game/campaign/maps/map_two_boss.tscn"
		var enemy: Node = (load(path) as PackedScene).instantiate()
		var masked := 0
		for body: Node in enemy.find_children("*", "CollisionObject3D", true, false) + [enemy]:
			if body is CollisionObject3D:
				masked |= (body as CollisionObject3D).collision_mask & Layout.PLAYER_FENCE_LAYER
		_check(masked == 0, "The player wall does not block %s" % kind)
		enemy.free()
