extends SmokeBase
## Garden grey-box terrain: markers, fight floors, camera sight lines, both-way walks with the real
## player motor, and jumps and dodges at every edge Kane could fall from.

const Layout := preload("res://game/campaign/garden/terrain/layout.gd")
const Fountain := preload("res://game/campaign/garden/terrain/fountain.gd")
const Base := preload("res://game/campaign/garden/terrain/garden_base.gd")
const Garden := preload("res://game/campaign/garden/terrain/terrace_strips.gd")
const Data := preload("res://game/campaign/garden/logic/encounter_data.tres")
const PLAYER_SCENE := preload("res://game/player/player.tscn")
const STEP := 1.0 / 60.0
const MIN_WIDTH := 8.6
const SPAWN_REACH := 11.0
## Body centre above the floor, and the radius that must be clear around a marker.
const CENTER := 0.9
const RADIUS := 0.35
## The fastest real dodge (the skill tree's 3.6 m cap over 18 ticks), sent as player.gd marks it.
const DODGE_SPEED := 12.0
const DODGE_TICKS := 18
## The higher of the two player jumps (the air follow-jump), taken from the ground with a running start.
const JUMP_SPEED := 9.5
const RUN_START := 8.0
## 42 former edge samples retired when the inner shoulder of two slopes straightened.
## Keep their exact locations from f70d736, including all six failing downhill slides.
## Testing both footprints prevents a moved rail from making a failed trajectory disappear.
const FORMER_SLOPE_EDGES: Array[Vector3] = [
	Vector3(-15.982025, 3.182925, -26.457314), Vector3(-16.001013, 3.260649, -26.651623),
	Vector3(-16.147232, 3.616199, -27.540497), Vector3(-16.186157, 3.684032, -27.710079),
	Vector3(-16.3978, 4.025623, -28.564058), Vector3(-16.440268, 4.089502, -28.723757),
	Vector3(-16.630085, 4.410341, -29.525852), Vector3(-16.666306, 4.480394, -29.700985),
	Vector3(-16.789665, 4.7467, -30.366751), Vector3(-16.837349, 4.871161, -30.677904),
	Vector3(-16.921801, 5.095394, -31.238485), Vector3(-16.968004, 5.220219, -31.550547),
	Vector3(-17.038225, 5.436348, -32.09087), Vector3(-17.073696, 5.563381, -32.408451),
	Vector3(-17.114079, 5.770116, -32.925289), Vector3(-17.128378, 5.899648, -33.249119),
	Vector3(-17.120403, 6.073555, -33.683887), Vector3(-17.086666, 6.218146, -34.045364),
	Vector3(-17.028477, 6.391936, -34.479839), Vector3(-16.967978, 6.53155, -34.828876),
	Vector3(-16.89818, 6.740222, -35.350555), Vector3(-16.864443, 6.884813, -35.712032),
	Vector3(6.267942, 0.127747, -75.319366), Vector3(6.297424, 0.20177, -75.504425),
	Vector3(6.489072, 0.499686, -76.249214), Vector3(6.535475, 0.552994, -76.382484),
	Vector3(6.835388, 0.900369, -77.250923), Vector3(6.881714, 0.954477, -77.386192),
	Vector3(7.173607, 1.30195, -78.254875), Vector3(7.219647, 1.35784, -78.3946),
	Vector3(7.50136, 1.702628, -79.256569), Vector3(7.547235, 1.759238, -79.398094),
	Vector3(7.767211, 2.130093, -80.325233), Vector3(7.794631, 2.205032, -80.512581),
	Vector3(7.720282, 2.629611, -81.574028), Vector3(7.676637, 2.691684, -81.72921),
	Vector3(7.191915, 3.113773, -82.784431), Vector3(7.179259, 3.121951, -82.804878),
	Vector3(6.573165, 3.513772, -83.784431), Vector3(6.560509, 3.521951, -83.804878),
	Vector3(6.201532, 3.829611, -84.574028), Vector3(6.157887, 3.891684, -84.72921),
]
const BUILDS := {
	"map 3": {"script": Layout, "map": 3, "paths": ["road", "ledge"]},
	"map 4": {"script": Layout, "map": 4, "paths": ["approach", "U", "D", "shortcut", "court"]},
	"fountain alone": {"script": Fountain, "map": 4, "paths": ["arena"], "groups": ["09"], "edges": 40,
		"ids": ["09", "Garden.09.01", "09_center", "court_start", "map_exit"]},
}

var _layout: Base
var _motor: AshPlayerMotor
var _tick: int = 0
var _since_frame: int = 0


func _run() -> void:
	var player: Node3D = PLAYER_SCENE.instantiate()
	_motor = player.get_node("Motor")
	player.remove_child(_motor)
	player.free()
	root.add_child(_motor)
	_motor.collision_mask |= Layout.PLAYER_FENCE_LAYER
	for label: String in BUILDS:
		var started: int = Time.get_ticks_msec()
		var build: Dictionary = BUILDS[label]
		_layout = build.script.new()
		root.add_child(_layout)
		_layout.build(build.map)
		await _frames(3)
		_check_markers(label, build)
		_check_gates(label)
		_check_hollows(label)
		for group: String in build.get("groups", Data.groups_on_map(build.map)):
			_check(_layout.area(group).has_surface(), label + " has a fight floor for " + group)
		_check_floors(label)
		_check_sight(label, build.paths)
		for id: String in build.paths:
			await _walk_route(label, id)
		await _check_edges(label, build.get("edges", 100))
		print(label, " took ", (Time.get_ticks_msec() - started) / 1000.0, " s")
		root.remove_child(_layout)
		_layout.queue_free()
		await _frames(2)
	_finish("garden_terrain_smoke")


## A point just inside each new cut receives a ground hit; a point across the rim does
## not. These are world-layer rays, not predicates which simply repeat the author data.
func _check_hollows(label: String) -> void:
	var cuts: Array = []
	match label:
		"map 3":
			cuts = [["Gate07g", -117.0, 1]]
		"map 4":
			cuts = [["RootWestNeck", -49.0, 1], ["ChannelD2", -55.0, -1], ["Pool08c", -98.5, 1],
				["FountainCourt", -135.1, 1]]
	for cut: Array in cuts:
		var sec: Vector3 = (_layout as Garden).section(cut[0], cut[1])
		var side: float = cut[2]
		var lip := Vector3(sec.x if side < 0 else sec.y, sec.z, cut[1])
		var inside: Vector3 = lip - Vector3.RIGHT * side * 0.85
		var outside: Vector3 = lip + Vector3.RIGHT * side * 0.85
		_check(not _ray(inside + Vector3.UP * 0.3, inside - Vector3.UP * 0.3).is_empty()
			and _ray(outside + Vector3.UP * 0.35, outside - Vector3.UP * 0.35).is_empty(),
			label + " playable lip over real void: " + str(cut))


func _required(map: int) -> Array[String]:
	var ids: Array[String] = ["map_entry"]
	for group: String in Data.groups_on_map(map):
		ids.append(group)
		for actor: Dictionary in Data.actor_list(group):
			ids.append(actor.id)
	for checkpoint: Dictionary in Data.checkpoints:
		if checkpoint.map == map:
			ids.append(checkpoint.id)
	for table: Dictionary in [Data.chests, Data.gates]:
		for id: String in table:
			if table[id].map == map:
				ids.append(id)
	return ids


func _check_markers(label: String, build: Dictionary) -> void:
	for id: String in build.get("ids", _required(build.map)):
		_check(_layout.point(id).is_finite(), label + " has marker " + id)
	for id: String in _layout.points:
		var point: Vector3 = _layout.point(id)
		var hit: Dictionary = _ray(point + Vector3.UP * 0.35, point - Vector3.UP * 0.35)
		_check(not hit.is_empty() and (hit.position as Vector3).distance_to(point) < 0.05, id + " rests on the floor")
		_check(not _blocked(point), id + " has room for a body")
		var marker: Marker3D = _layout.get_node_or_null("Anchors/" + id.replace(".", "_"))
		_check(marker != null and marker.position == point and marker.get_meta("garden_id") == id,
			id + " Marker3D matches the runtime point")
	for group: String in build.get("groups", Data.groups_on_map(build.map)):
		var entry: Vector3 = _layout.point(group)
		var spawns: Array[Dictionary] = Data.actor_list(group)
		for actor: Dictionary in spawns:
			var spawn: Vector3 = _layout.point(actor.id)
			_check(spawn.z < entry.z and spawn.distance_to(entry) <= SPAWN_REACH,
				"%s is ahead of the line and within 11 m (%.2f)" % [actor.id, spawn.distance_to(entry)])
			_check(_inside(_layout.area(group), spawn, 0.5), actor.id + " stands inside its fight floor")
		_check(not _layout.point("Garden.%s.%02d" % [group, spawns.size() + 1]).is_finite(),
			group + " has no spare spawn marker")
	if build.map == 4 and build.script == Layout:
		# The assassin only gets its turn while Kane is busy with the grunt: the grunt stands nearer the line and
		# too far off for one combo to take both.
		var assassin: Vector3 = _layout.point("Garden.U3.01")
		var grunt: Vector3 = _layout.point("Garden.U3.02")
		var line: Vector3 = _layout.point("U3")
		_check(Data.actor_list("U3")[0].kind == "A" and Data.actor_list("U3")[1].kind == "G" \
			and grunt.distance_to(line) < assassin.distance_to(line) and grunt.distance_to(assassin) >= 8.0,
			"U3's assassin stands behind and apart from the grunt that opens with it")


## A bar as wide as the opening, standing at the marker, leaves no body-sized way past on either side.
func _check_gates(label: String) -> void:
	if _layout.get_script() != Layout:
		return
	for id: String in Layout.GATE_WIDTHS:
		var at: Vector3 = _layout.point(id)
		if not at.is_finite():
			continue
		for side: float in [-1.0, 1.0]:
			var past: Vector3 = at + Vector3.RIGHT * side * (Layout.GATE_WIDTHS[id] * 0.5 + RADIUS)
			var floor_hit: Dictionary = _ray(past + Vector3.UP * 0.4, past - Vector3.UP * 0.4)
			_check(floor_hit.is_empty() or _blocked(Vector3(past.x, at.y, past.z)),
				"%s %s cannot be walked round" % [label, id])


func _inside(box: AABB, point: Vector3, margin: float) -> bool:
	return point.x >= box.position.x + margin and point.x <= box.end.x - margin \
		and point.z >= box.position.z + margin and point.z <= box.end.z - margin


## Flat from rail to rail, and at least 8.6 m of free floor across every slice, props subtracted.
func _check_floors(label: String) -> void:
	for group: String in _layout.areas:
		var box: AABB = _layout.areas[group]
		var y: float = box.position.y
		var narrowest := INF
		var uneven := 0
		var z: float = box.position.z + 0.5
		while z < box.end.z - 0.4:
			var free := 0
			var x: float = box.position.x + 0.05
			while x < box.end.x:
				var at := Vector3(x, y, z)
				var hit: Dictionary = _ray(at + Vector3.UP * 0.3, at - Vector3.UP * 0.3)
				if hit.is_empty() or absf((hit.position as Vector3).y - y) > 0.01 or (hit.normal as Vector3).y < 0.999:
					uneven += 1
				elif not _solid(at + Vector3.UP * 0.5):
					free += 1
				x += 0.1
			narrowest = minf(narrowest, free * 0.1)
			z += 0.5
		_check(uneven == 0, "%s %s fight floor is flat (%d bad samples)" % [label, group, uneven])
		_check(narrowest >= MIN_WIDTH - 0.001, "%s %s is at least 8.6 m wide (%.1f)" % [label, group, narrowest])
	for deck: Dictionary in _layout.decks:
		_check(minf(deck.y0, deck.y1) >= -2.0, label + " " + deck.name + " is not below -2 m")


## Head and chest are visible to the fixed gameplay camera from everywhere on the floors and paths.
func _check_sight(label: String, paths: Array) -> void:
	var yaw := deg_to_rad(AshCombatCamera.BASE_YAW_DEG)
	var pitch := deg_to_rad(AshCombatCamera.PITCH_DEG)
	var to_camera := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * AshCombatCamera.NOMINAL_BOOM
	var spots := PackedVector3Array()
	for box: AABB in _layout.areas.values():
		var z: float = box.position.z + 0.5
		while z <= box.end.z - 0.5:
			var x: float = box.position.x + 0.5
			while x <= box.end.x - 0.5:
				spots.append(Vector3(x, box.position.y, z))
				x += 0.5
			z += 0.5
	for id: String in paths:
		var route: PackedVector3Array = _layout.path(id)
		var floating := 0
		for index: int in range(1, route.size()):
			var count: int = ceili(route[index - 1].distance_to(route[index]))
			for part: int in count + 1:
				var at: Vector3 = route[index - 1].lerp(route[index], float(part) / maxf(count, 1))
				# A path is a ground path: a waypoint at every change of slope.
				var floor_hit: Dictionary = _ray(at + Vector3.UP * 0.35, at - Vector3.UP * 0.35)
				if floor_hit.is_empty() or (floor_hit.position as Vector3).distance_to(at) > 0.05:
					floating += 1
				spots.append(at)
		_check(floating == 0, "%s path %s leaves the ground at %d samples" % [label, id, floating])
	var hidden: Array[Vector3] = []
	for spot: Vector3 in spots:
		if _blocked(spot):
			continue
		for height: float in [0.9, 1.6]:
			var from: Vector3 = spot + Vector3.UP * height
			if not _ray(from, from + to_camera).is_empty():
				hidden.append(spot)
				break
	_check(hidden.is_empty(), "%s hides Kane at %d of %d spots, first %s" % [label, hidden.size(), spots.size(),
		str(hidden.slice(0, 4))])


func _walk_route(label: String, id: String) -> void:
	var points: PackedVector3Array = _layout.path(id)
	_check(points.size() > 1 and points[0].is_finite(), label + " has path " + id)
	for reverse: bool in [false, true]:
		if reverse:
			points.reverse()
		await _place(points[0])
		var faults := {"falls": 0, "warps": 0, "air": 0}
		var clear := true
		for index: int in range(1, points.size()):
			if not await _walk_to(points[index], faults):
				_check(false, "%s %s reverse=%s waypoint %s stopped at %s" % [label, id, reverse, points[index],
					_motor.position])
				clear = false
				break
		_check(clear and faults.falls == 0 and faults.warps == 0, "%s %s reverse=%s walked with %d falls, %d warps" % [
			label, id, reverse, faults.falls, faults.warps])


func _walk_to(target: Vector3, faults: Dictionary) -> bool:
	for frame: int in range(1500):
		var delta: Vector3 = target - _motor.position
		var planar := Vector2(delta.x, delta.z)
		if planar.length() < 0.24 and absf(delta.y + CENTER) < 0.37 and _motor.is_on_floor():
			return true
		var direction: Vector2 = (planar * 2.5).limit_length()
		_motor.air_drift = Vector3(direction.x, 0, direction.y) * _motor.locomotion_speed
		var before: Vector3 = _motor.position
		await _step(direction)
		var moved: Vector3 = _motor.position - before
		if Vector2(moved.x, moved.z).length() > _motor.locomotion_speed * STEP * 1.5 or absf(moved.y) > 0.2:
			faults.warps += 1
		faults.air = 0 if _motor.is_on_floor() else faults.air + 1
		# Six ticks off the floor, or the arena's own fall line.
		if faults.air == 6 or _motor.position.y < -3.0:
			faults.falls += 1
	return false


## Samples every deck edge with nothing walkable beyond it, then jumps and dodges eight ways from each.
func _check_edges(label: String, least: int) -> void:
	var spots: Array[Vector3] = _edge_spots()
	if label == "map 4":
		spots.append_array(FORMER_SLOPE_EDGES)
	_check(spots.size() > least, "%s has edge samples (%d)" % [label, spots.size()])
	var escapes: Array[String] = []
	var moves := 0
	for spot: Vector3 in spots:
		for octant: int in 8:
			var direction: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, octant * TAU / 8)
			for jump: bool in [false, true]:
				await _place(spot)
				if jump:
					_motor.velocity = direction * RUN_START
					_motor.air_drift = direction * _motor.locomotion_speed
					_motor.launch(JUMP_SPEED)
					for frame: int in range(90):
						await _step(Vector2.ZERO)
						if frame > 8 and _motor.is_on_floor():
							break
				else:
					for frame: int in range(DODGE_TICKS):
						await _step(Vector2.ZERO, {"velocity": direction * DODGE_SPEED, "facing": direction, "dodge": true})
					for frame: int in range(4):
						await _step(Vector2.ZERO)
				moves += 1
				if not _motor.is_on_floor() or not _on_deck(_motor.position):
					escapes.append("%s %s octant %d -> %s" % ["jump" if jump else "dodge", spot, octant, _motor.position])
	print(label, " edge samples=", spots.size(), " moves=", moves)
	_check(escapes.is_empty(), "%s: %d of %d jumps and dodges left the deck, first %s" % [label, escapes.size(), moves,
		str(escapes.slice(0, 3))])
	_check_props_low(label)
	await _control(label)


## Proves the test can see a fall: without the player wall the same jump leaves the deck.
func _control(label: String) -> void:
	var deck: Dictionary = _layout.decks[0]
	var z: float = (deck.z0 + deck.z1) * 0.5
	var sec := Vector3(deck.x0, deck.x1, deck.y0)
	if _layout.has_method("section"):
		sec = (_layout as Garden).section(deck.name, z)
	var spot := Vector3(sec.y - 0.6, sec.z, z)
	_motor.collision_mask &= ~Layout.PLAYER_FENCE_LAYER
	await _place(spot)
	_motor.velocity = Vector3.RIGHT * RUN_START
	_motor.air_drift = Vector3.RIGHT * _motor.locomotion_speed
	_motor.launch(JUMP_SPEED)
	for frame: int in range(60):
		await _step(Vector2.ZERO)
	_check(not _on_deck(_motor.position), label + " control: a jump without the wall leaves the deck")
	_motor.collision_mask |= Layout.PLAYER_FENCE_LAYER


func _edge_spots() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for deck: Dictionary in _layout.decks:
		# Sample the real ruled polygon, rather than the box around a concave route.
		var sw := Vector2(deck.s.y, deck.z0)
		var se := Vector2(deck.s.z, deck.z0)
		var nw := Vector2(deck.n.y, deck.z1)
		var ne := Vector2(deck.n.z, deck.z1)
		for pair: Array in [[sw, se], [se, ne], [ne, nw], [nw, sw]]:
			var a: Vector2 = pair[0]
			var b: Vector2 = pair[1]
			var axis: Vector2 = (b - a).normalized()
			var outward := Vector2(-axis.y, axis.x)
			var side: Array = [a + axis * 0.6 - outward * 0.56, b - axis * 0.6 - outward * 0.56, outward]
			var count: int = ceili((side[0] as Vector2).distance_to(side[1]) / 2.0)
			for part: int in count + 1:
				var at: Vector2 = (side[0] as Vector2).lerp(side[1], float(part) / maxf(count, 1))
				var y: float = _deck_height(deck, at.y)
				var beyond: Vector2 = at + (side[2] as Vector2) * 1.0
				var past := Vector3(beyond.x, y, beyond.y)
				if not _ray(past + Vector3.UP * 0.6, past - Vector3.UP * 0.6).is_empty():
					continue
				var spot := Vector3(at.x, y, at.y)
				if not _ray(spot + Vector3.UP * 0.3, spot - Vector3.UP * 0.3).is_empty() and not _blocked(spot):
					spots.append(spot)
	return spots


## Anything on a south or east edge stands under 1.2 m.
func _check_props_low(label: String) -> void:
	var tall: Array[Vector3] = []
	for deck: Dictionary in _layout.decks:
		for south: bool in [true, false]:
			var a: Vector2 = Vector2(deck.s.y, deck.z0) if south else Vector2(deck.s.z, deck.z0)
			var b: Vector2 = Vector2(deck.s.z, deck.z0) if south else Vector2(deck.n.z, deck.z1)
			var inward: Vector2 = Vector2(0, -1) if south else Vector2(-1, 0)
			for part: int in ceili(a.distance_to(b) * 2.0) + 1:
				var edge: Vector2 = a.lerp(b, float(part) / maxf(ceilf(a.distance_to(b) * 2.0), 1.0))
				var outside: Vector2 = edge - inward * 0.45
				var edge_y := _deck_height(deck, edge.y)
				if not _ray(Vector3(outside.x, edge_y + 0.25, outside.y), Vector3(outside.x, edge_y - 0.25, outside.y)).is_empty():
					continue  # adjoining strip, not a cliff
				for inset: float in [0.0, 0.6]:
					var at: Vector2 = edge + inward * inset
					var y: float = _deck_height(deck, at.y)
					var hit: Dictionary = _ray(Vector3(at.x, y + 7.0, at.y), Vector3(at.x, y - 0.3, at.y))
					# A higher deck overhead is terrain, not a prop; no Garden deck overlaps another.
					if not hit.is_empty() and (hit.position as Vector3).y - y >= 1.2:
						tall.append(hit.position)
	_check(tall.is_empty(), "%s: tall things on south or east edges at %s" % [label, str(tall.slice(0, 4))])


func _deck_height(deck: Dictionary, z: float) -> float:
	return lerpf(deck.y0, deck.y1, clampf((deck.z0 - z) / (deck.z0 - deck.z1), 0.0, 1.0))


func _on_deck(body: Vector3) -> bool:
	for deck: Dictionary in _layout.decks:
		var sec: Vector3 = (_layout as Garden).section(deck.name, body.z)
		if body.x >= sec.x and body.x <= sec.y and body.z <= deck.z0 and body.z >= deck.z1 \
				and absf(body.y - CENTER - _deck_height(deck, body.z)) < 0.2:
			return true
	return false


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return _motor.get_world_3d().direct_space_state.intersect_ray(query)


func _solid(at: Vector3) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = at
	query.collision_mask = 1
	return not _motor.get_world_3d().direct_space_state.intersect_point(query, 1).is_empty()


## True when a standing body at this floor point would overlap a prop or rail.
func _blocked(at: Vector3) -> bool:
	for offset: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		if _solid(at + offset * RADIUS + Vector3.UP * 0.5):
			return true
	return false


func _place(point: Vector3) -> void:
	_motor.reset_position = point + Vector3.UP * (CENTER + 0.04)
	_motor.reset_motion()
	for frame: int in range(6):
		await _step(Vector2.ZERO)
		if _motor.is_on_floor():
			return
	_check(false, "grounded at " + str(point))


## The motor moves against static geometry only, so many motor ticks share one physics frame.
func _step(intent: Vector2, motion_request: Dictionary = {}) -> void:
	_since_frame += 1
	if _since_frame >= 600:
		_since_frame = 0
		await physics_frame
	_tick += 1
	_motor.step_motor(STEP, _tick, intent, Vector3.RIGHT, Vector3.BACK, motion_request)
