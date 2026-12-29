extends SmokeBase
## Unfair falls on campaign map one, at the spots from the playtest logs: jumps,
## dodges and walks into every logged edge with real input, then forces falls to
## prove one fall costs one recovery and the safe spot stays on real deck.

const Sections := preload("res://game/campaign/veyr/terrain/section_paths.gd")
## [label, start (deck height) , outward direction, deck edge coordinate]
const EDGES := [
	["court west, z=-136.5", Vector3(-8, 5, -136.5), Vector3.LEFT, -9.0],
	["court east, z=-124.7", Vector3(8, 5, -124.7), Vector3.RIGHT, 9.0],
	["court south, x=5", Vector3(5, 5, -103), Vector3.BACK, -102.0],
	["court south, x=-8", Vector3(-8, 5, -103), Vector3.BACK, -102.0],
]

var _arena: Node
var _motor: CharacterBody3D

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 92
	IsolatedUserConfig.begin("campaign_fall")
	VeyrChapter.save_path = "user://campaign_fall_%d.cfg" % OS.get_process_id()
	_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "Fresh run")
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	await scene_changed
	await _frames(30)
	_arena = current_scene
	input_target = _arena.player
	_motor = _arena.player.get_node("Motor")
	# Encounters, gates and waves stay asleep; the fall recovery still runs.
	_arena.finished = true
	# R03 moved these two edges: prove the retired aqueduct stand and edge
	# are gaps in the real collider, then exercise the corresponding new rails.
	for old_x: float in [-12.7, -11.7]:
		var old := Vector3(old_x, -1.5, -48)
		_check(_deck_ray(old, 1.5, 2.5).is_empty(), "Retired aqueduct x=%.1f is real void" % old_x)
	await _push_branch_edge("weir east, z=-58", Sections.WEIR, -58.0)
	await _push_branch_edge("aqueduct east, z=-48", Sections.CANAL, -48.0)
	for edge: Array in EDGES:
		await _push_edge(edge)
	await _forced_fall(Vector3(-8, 5, -136.5), Vector3.LEFT, Vector3(-10.5, 3.2, -136.5), "deck beside the rail")
	await _forced_fall(Vector3(-9, 5.9, -136.5), Vector3.LEFT, Vector3(-10.5, 3.2, -136.5), "from the rail top")
	await _safe_spot_set_back()
	await _gate_ramp_saves_a_spot()
	await _rail_is_never_saved()
	await _ramp_along_the_rail()
	await _sight_ignores_the_fence()
	await _other_modes_unaffected()
	DirAccess.remove_absolute(VeyrChapter.save_path)
	IsolatedUserConfig.end()
	_finish("CAMPAIGN_FALL_SMOKE")

func _move_key(action: StringName, pressed: bool) -> void:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			_key((event as InputEventKey).physical_keycode, pressed)
			return

func _hold(direction: Vector3, pressed: bool) -> void:
	if direction.x != 0.0:
		_move_key(&"move_left" if direction.x < 0.0 else &"move_right", pressed)
	else:
		_move_key(&"move_up" if direction.z < 0.0 else &"move_down", pressed)

func _place(feet: Vector3) -> void:
	_motor.global_position = feet + Vector3.UP * 0.91
	_motor.velocity = Vector3.ZERO
	_motor.reset_physics_interpolation()
	_arena._last_safe = _motor.global_position
	_arena.set("_floor_y", _motor.global_position.y)
	_arena.camera_rig.teleport_to_floor(feet.y)
	await _frames(20)

func _outward(edge: Vector3) -> float:
	return _motor.global_position.dot(edge)

func _deck_ray(at: Vector3, above: float, below: float) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * above, at - Vector3.UP * below, 1, [_motor.get_rid()])
	return _motor.get_world_3d().direct_space_state.intersect_ray(query)


func _push_branch_edge(label: String, profile: Array[Vector4], z: float) -> void:
	var row: Vector4 = Sections.sample(profile, z)
	var limit: float = row.x + row.w * 0.5
	var start := Vector3(limit - 1.0, row.y, z)
	var hit: Dictionary = _deck_ray(start, 0.35, 0.35)
	_check(not hit.is_empty() and absf((hit.get("position", Vector3.INF) as Vector3).y - start.y) < 0.05,
		label + " one-metre inset is on the actual deck")
	await _push_edge([label, start, Vector3.RIGHT, limit], profile)


## Walk, jump, dodge and a high follow-jump into one edge; none may cross it or fall.
## For curved rails measure the boundary at the motor's own z on every tick.
func _push_edge(edge: Array, profile: Array[Vector4] = []) -> void:
	var label: String = edge[0]
	var direction: Vector3 = edge[2]
	var limit: float = edge[3] * (direction.x + direction.z)
	for move: String in ["walk", "jump", "dodge", "jump+dodge", "high jump"]:
		await _place(edge[1])
		if not profile.is_empty():
			_check(_motor.is_on_floor(), label + ": " + move + " starts grounded on curved deck")
		var falls: int = _arena.player_falls
		var furthest := -INF
		var within_profile: bool = true
		_hold(direction, true)
		for frame: int in range(120):
			if move.begins_with("jump") and frame % 50 == 5:
				_move_key(&"jump", true)
			elif move.begins_with("jump") and frame % 50 == 15:
				_move_key(&"jump", false)
			if move.ends_with("dodge") and frame % 40 == 18:
				_move_key(&"dodge", true)
			elif move.ends_with("dodge") and frame % 40 == 20:
				_move_key(&"dodge", false)
			if move == "high jump" and frame % 60 == 12:
				_motor.launch(9.5)
			await physics_frame
			# The camera is turned, so a held key can slide along the south wall into a route mouth.
			var in_mouth: bool = direction == Vector3.BACK and absf(_motor.global_position.x) < 2.3
			if _arena.player_falls == falls and not in_mouth:
				var at: Vector3 = _motor.global_position
				var boundary: float = limit
				if not profile.is_empty():
					within_profile = within_profile and at.z <= profile[0].z and at.z >= profile[-1].z
					var row: Vector4 = Sections.sample(profile, at.z)
					boundary = row.x + row.w * 0.5
				furthest = maxf(furthest, _outward(direction) - boundary)
		_hold(direction, false)
		await _frames(40)
		_check(_arena.player_falls == falls and within_profile and furthest <= 0.0,
			"%s: %s stays on the deck (falls %d, max signed edge offset %.2f, in profile %s)"
			% [label, move, _arena.player_falls - falls, furthest, within_profile])

func _forced_fall(stand: Vector3, direction: Vector3, outside: Vector3, label: String) -> void:
	await _place(Vector3(-8, 5, -136.5))
	_motor.global_position = stand + Vector3.UP * 0.92
	_motor.velocity = Vector3.ZERO
	await _frames(20)
	var falls: int = _arena.player_falls
	_hold(direction, true)
	_motor.global_position = outside
	_motor.velocity = Vector3.ZERO
	await _frames(180)
	_hold(direction, false)
	await _frames(30)
	_check(_arena.player_falls == falls + 1, "Forced fall %s, direction held: one recovery (got %d)"
		% [label, _arena.player_falls - falls])
	_check(absf(_motor.global_position.y - 5.9) < 0.1, "Forced fall %s: recovered onto the deck, y=%.2f"
		% [label, _motor.global_position.y])

## Running along an edge keeps the safe spot following, but set in from the edge.
func _safe_spot_set_back() -> void:
	await _place(Vector3(-8.4, 5, -128))
	_hold(Vector3.FORWARD, true)
	await _frames(100)
	_hold(Vector3.FORWARD, false)
	await _frames(20)
	var safe: Vector3 = _arena._last_safe
	_check(safe.x >= -8.11 and safe.z < -133.0, "Safe spot follows along the west rail, set back: " + str(safe))
	# The wheel ledge has a bare east side.
	await _place(Vector3(-23, 0, -70))
	_motor.global_position = Vector3(-20.7, 0.92, -70)
	await _frames(20)
	safe = _arena._last_safe
	_check(safe.x <= -21.3, "Safe spot is set back from the open wheel ledge edge: " + str(safe))

## The steepest ramp in map one (slope 0.75): the spot underfoot is the one saved.
func _gate_ramp_saves_a_spot() -> void:
	for z: float in [-15.0, -15.5, -16.0, -16.5, -16.75]:
		await _place(Vector3(0, (-14.0 - z) * 0.75 + 0.1, z))
		_arena._last_safe = Vector3.ZERO
		await _frames(5)
		var off: float = _arena._last_safe.distance_to(_motor.global_position)
		_check(_motor.is_on_floor() and off < 0.2, "Gate ramp z=%.2f saves the spot underfoot (off by %.2f)" % [z, off])

## A parapet top 0.9 m up never counts as deck. The fence keeps the motor off it, so the probe is asked directly.
func _rail_is_never_saved() -> void:
	await _place(Vector3(-8, 5, -128))
	var space := _motor.get_world_3d().direct_space_state
	_check(_arena._toward_deck(space, _motor.global_position) != Vector3.ZERO, "A rail 1 m away does not count as deck")
	_motor.global_position = Vector3(-9, 6.8, -128)
	_arena._last_safe = Vector3.ZERO
	_arena._save_safe_spot(_motor)
	var safe: Vector3 = _arena._last_safe
	_check(safe == Vector3.ZERO or safe.x >= -8.11, "Standing on the rail never saves the rail: " + str(safe))

## A long descent close to a parapet must not read as a fall.
func _ramp_along_the_rail() -> void:
	var start: Vector4 = Sections.sample(Sections.CANAL, -37.5)
	await _place(Vector3(start.x - start.w * 0.5 + 0.6, start.y, start.z))
	_check(_motor.is_on_floor(), "Aqueduct descent starts on its actual upper deck")
	var falls: int = _arena.player_falls
	_hold(Vector3.FORWARD, true)
	for frame: int in range(200):
		if frame % 45 == 20:
			_move_key(&"jump", true)
		elif frame % 45 == 25:
			_move_key(&"jump", false)
		await physics_frame
	_hold(Vector3.FORWARD, false)
	await _frames(40)
	var at: Vector3 = _motor.global_position
	var end: Vector4 = Sections.sample(Sections.CANAL, at.z)
	var feet: Vector3 = at - Vector3.UP * 0.9
	var hit: Dictionary = _deck_ray(feet, 0.35, 0.35)
	_check(_arena.player_falls == falls and _motor.is_on_floor()
		and at.z <= -44.0 and at.z >= Sections.CANAL[-1].z
		and start.y - end.y >= 3.5 and absf(feet.y - end.y) < 0.15
		and not hit.is_empty(), "Aqueduct ramp along the rail descends without a false recovery, at " + str(at))

func _sight_ignores_the_fence() -> void:
	await _place(Vector3(-8, 5, -136.5))
	_check(_arena.player._issen_sight_clear(Vector3(-11, 6.3, -136.5)), "Sight ray passes above the parapet")

func _other_modes_unaffected() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	change_scene_to_file(PlaytestSession.ARENA_SCENE)
	await scene_changed
	await _frames(10)
	_check(current_scene.player.motor.collision_mask == 1, "The Lab arena motor still only collides with layer one")
	current_scene.queue_free()
	await _frames(3)
