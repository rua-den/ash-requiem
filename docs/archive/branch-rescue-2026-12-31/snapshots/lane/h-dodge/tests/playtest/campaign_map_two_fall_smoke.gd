extends SmokeBase
## Campaign map two: jumps, follow-up jumps and dodges into every edge of the deck with
## real input, then the whole walkable route on foot, and the things that must ignore
## the unseen player walls: a real grunt, a caster bolt and Varkhan's charge.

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
## Varkhan against a player by a wall: [label, player feet, boss feet (6 m off: a charge, within its reach)].
const CHARGES := [
	["forge west wall", Vector3(-7.4, 8, -30), Vector3(-1.4, 8, -30)],
	["forge west wall, along it", Vector3(-7.4, 8, -30), Vector3(-5, 8, -24.5)],
	["forge south wall", Vector3(4, 8, 11.3), Vector3(4, 8, 5.3)],
	["vault north corner", Vector3(25.9, 8, -47.4), Vector3(21, 8, -43.9)],
	["banner court west wall", Vector3(-11.4, 12, -95), Vector3(-5.4, 12, -95)],
	["approach narrowing east wall", Vector3(4.6, 8, -63.8), Vector3(2, 8, -58.4)],
]
const MOVES: Array[String] = ["walk", "jump", "follow jump", "dodge", "jump+dodge", "high jump"]
## The longest dodge any build has (Kagari's 3.0 m plus the 0.3 m skill, over 18 ticks).
const FASTEST_DODGE_MPS := 11.0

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
		await _push_edge(edge, MOVES)
	# The campaign fighter dodges 2.2 m; the walls also have to hold the fastest dodge there is.
	var campaign_dodge: float = _arena.player.dodge_speed
	_arena.player.dodge_speed = FASTEST_DODGE_MPS
	var dodges: Array[String] = ["dodge", "jump+dodge"]
	for edge: Array in EDGES:
		await _push_edge(edge, dodges)
	_arena.player.dodge_speed = campaign_dodge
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
func _push_edge(edge: Array, moves: Array[String]) -> void:
	var direction: Vector3 = edge[2]
	for move: String in moves:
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
			% [edge[0], "%s at %.1f m/s" % [move, _arena.player.dodge_speed], _arena.player_falls - falls, left_deck])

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
	await _grunt_against_the_fence()
	await _bolt_crosses_the_fence()
	for charge: Array in CHARGES:
		await _varkhan_charges(charge)

## The arena's own spawn path plus the floor meta the campaign field gives each actor.
func _spawn_enemy(path: String, feet: Vector3) -> Node3D:
	var enemy: Node3D = _arena._spawn_grunt(load(path) as PackedScene, feet)
	enemy.set_meta(&"veyr_ground", feet.y)
	enemy.set_meta(&"veyr_spawn", feet)
	return enemy

## Floor under the body at the level it walks on (its height while airborne does not matter).
func _on_deck(body: Node3D) -> bool:
	var at := body.global_position
	at.y = float(body.get_meta(&"veyr_ground")) + 0.4
	var ray := PhysicsRayQueryParameters3D.create(at, at - Vector3.UP * 1.0, 1)
	return not body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

## Real hits knock a grunt into the west rail, grounded then launched; its own motion holds it on the deck
## and it walks away again afterwards.
func _grunt_against_the_fence() -> void:
	for launch: float in [0.0, 9.0]:
		var label := "launched" if launch > 0.0 else "grounded"
		await _place(Vector3(-5, 8, -30))
		var grunt: AshGrunt = _spawn_enemy("res://game/enemy/grunt.tscn", Vector3(-7, 8, -30))
		await _frames(2)
		grunt.receiver.apply_damage({"damage": 1.0, "style_event": "probe_heavy", "hitstun_seconds": 0.6,
			"knockback_speed_mps": 14.0, "launch_velocity_mps": Vector3(0, launch, 0)})
		var west := INF
		var highest := 0.0
		var on_deck := true
		for frame: int in range(90):
			_arena.player.health = _arena.player.max_health
			await physics_frame
			west = minf(west, grunt.global_position.x)
			highest = maxf(highest, grunt.global_position.y - 8.0)
			on_deck = on_deck and _on_deck(grunt)
		_check(launch == 0.0 or highest > 0.9, "The %s grunt really left the ground (%.2f m)" % [label, highest])
		_check(west < -7.3, "The %s grunt reaches the west rail (x %.2f)" % [label, west])
		_check(west >= -8.0 and on_deck, "The %s grunt never leaves the deck (x %.2f)" % [label, west])
		_motor.global_position.x = 0.0
		for frame: int in range(240):
			_arena.player.health = _arena.player.max_health
			await physics_frame
		_check(grunt.global_position.x > -4.0, "The %s grunt walks off the rail again (x %.2f)" % [label, grunt.global_position.x])
		_arena.despawn_enemy(grunt)
		await _frames(2)

## A real caster bolt flies out across the rail and through the player wall above it.
func _bolt_crosses_the_fence() -> void:
	await _place(Vector3(0, 8, -20))
	var caster: AshCaster = _spawn_enemy("res://game/enemy/caster/caster.tscn", Vector3(-6, 8, -30))
	caster.set_physics_process(false)
	var bolt := AshCasterBolt.spawn(caster.get_parent(), caster, _arena.player, caster.global_position,
		Vector3.LEFT, caster.tuning, 0.0)
	var farthest := bolt.global_position.x
	for frame: int in range(60):
		await physics_frame
		if not is_instance_valid(bolt):
			break
		farthest = minf(farthest, bolt.global_position.x)
	_check(farthest < -9.0, "The bolt passes the forge's west wall line (x %.2f)" % farthest)
	if is_instance_valid(bolt):
		bolt.queue_free()
	_arena.despawn_enemy(caster)
	await _frames(2)

## Varkhan's own brain picks the charge from range. The wall must not stop him short of the player, he stays
## on the floor the whole time, and afterwards he can still walk back out.
func _varkhan_charges(charge: Array) -> void:
	var label: String = charge[0]
	await _place(charge[1])
	var boss: AshElite = _spawn_enemy("res://game/campaign/veyr/logic/boss.tscn", charge[2])
	var charged := false
	var struck := false
	var nearest := INF
	var on_deck := true
	for frame: int in range(240):
		_arena.player.health = _arena.player.max_health
		await physics_frame
		on_deck = on_deck and _on_deck(boss)
		if boss.last_kind == "lunge" and boss.state in [AshGrunt.State.ACTIVE, AshGrunt.State.RECOVERY]:
			charged = true
			struck = struck or boss.last_attack_result != "miss"
			var gap := boss.global_position - _motor.global_position
			nearest = minf(nearest, Vector2(gap.x, gap.z).length())
			if boss.state == AshGrunt.State.RECOVERY:
				break
	_check(charged and struck and nearest < 2.0, "%s: Varkhan's charge reaches the player (charged %s, %s, %.2f m)"
		% [label, charged, boss.last_attack_result, nearest])
	_check(on_deck, "%s: Varkhan stays over the floor (at %s)" % [label, boss.global_position])
	# Walk the player back to where he started: a stuck boss could not follow.
	_motor.global_position = (charge[2] as Vector3) + Vector3.UP * 0.91
	var closest := INF
	for frame: int in range(360):
		_arena.player.health = _arena.player.max_health
		await physics_frame
		on_deck = on_deck and _on_deck(boss)
		var gap := boss.global_position - _motor.global_position
		closest = minf(closest, Vector2(gap.x, gap.z).length())
	_check(closest < 3.3 and on_deck, "%s: Varkhan leaves the wall again (%.2f m from the player)" % [label, closest])
	_arena.despawn_enemy(boss)
	await _frames(2)
