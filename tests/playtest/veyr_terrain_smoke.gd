extends SmokeBase

const Layout := preload("res://game/campaign/veyr/terrain/layout.gd")
const PLAYER_SCENE := preload("res://game/player/player.tscn")
const PLAN := "res://docs/campaign/veyr-r03/encounters.json"
const MAP_ONE_GROUPS: Array[String] = ["01a", "01b", "02a", "02b", "A1", "A2", "A3", "A4", "B1", "B2", "B3", "B4", "04a", "04b", "04c"]
const MAP_ONE_LANDMARKS: Array[String] = ["CP0", "CPR", "CP1", "T01", "T02", "T04"]
const STEP := 1.0 / 60.0

var _layout: Layout
var _motor: AshPlayerMotor
var _tick: int = 0


func _run() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	var player: Node3D = PLAYER_SCENE.instantiate()
	_motor = player.get_node("Motor")
	player.remove_child(_motor)
	player.free()
	root.add_child(_motor)
	_layout = Layout.new()
	root.add_child(_layout)
	_layout.build(1)
	await _place("CP0")
	_check_anchors(plan, true)
	_check_void(Vector3(4.8, 0.1, -5), "slumped field shoulder")
	_check_void(Vector3(-13.0, -1.5, -51), "missing east aqueduct bank")
	_check_void(Vector3(13.3, 9.25, -51), "weir below the raised switchback")
	_check_ledge(Vector3(-18.6, -1.5, -51), Vector3.RIGHT, 4.0, "curved canal retaining wall")
	_check_ledge(Vector3(19.0, 9.25, -51), Vector3.LEFT, 4.35, "raised weir wall")
	for group: String in ["A1", "A2", "A3", "A4", "B1", "B2", "B3", "B4"]:
		for actor: Dictionary in plan.groups[group].actors:
			var z: float = _layout.point(group).z + _layout.point(group + "_reverse").z - _layout.point(actor.id).z
			var mirrored: Vector3 = _layout.encounter_spawn(actor.id, z)
			_check(not _ray(mirrored + Vector3.UP * 0.2, mirrored - Vector3.UP * 0.2).is_empty(), actor.id + " reflected spawn is on deck")
	_check_cover(_layout.point("Veyr.A1.01"), "pillar_a", _layout.locate(Vector3(-18, -0.8, -46)))
	_check_cover(Vector3(-18, -2, -80), "pillar_a_reverse", Vector3(-18, -0.8, -87))
	for id: String in ["bridge_gate", "bridge_winch", "bridge_winch_forward", "court_a", "court_b",
			"court_winch", "wheel", "shortcut_gate", "shortcut_gate_court", "shortcut_winch", "map_exit"]:
		_check_floor(id)
	for id: String in ["approach", "A", "B", "shortcut", "wheel_access"]:
		await _walk_route(id)
	await _jump_at("A1", Vector3.FORWARD)
	await _jump_at("bridge_gate", Vector3.FORWARD)
	await _dodge_at("A4")
	await _dodge_at("B4")
	_layout.build(2)
	await _place("map_entry")
	_check_anchors(plan, false)
	_check_void(Vector3(6.4, 9.3, -15), "recessed forge apron")
	_check_void(Vector3(-11, 12, -104), "cut-away boss court corner")
	await _dodge_at("Veyr.06.01")
	_check_cover(_layout.point("Veyr.05a.01"), "pillar_forge", _layout.locate(Vector3(-2, 9.2, 3)))
	for id: String in ["map_entry", "map_return", "machine_stop", "vault_gate", "vault_winch", "red_door", "boss_entry", "banner"]:
		_check_floor(id)
	for id: String in ["forge", "vault", "boss"]:
		await _walk_route(id)
	_finish("veyr_terrain_smoke")


func _check_anchors(plan: Dictionary, first_map: bool) -> void:
	for group: String in plan.groups:
		if MAP_ONE_GROUPS.has(group) == first_map:
			_check(_layout.points.has(group + "_reverse"), group + " reverse trigger")
			_check_floor(group)
			for actor: Dictionary in plan.groups[group].actors:
				_check_floor(actor.id)
		else:
			_check(not _layout.point(group).is_finite(), group + " belongs only to its own map")
	for landmark: String in plan.landmarks:
		if MAP_ONE_LANDMARKS.has(landmark) == first_map:
			_check_floor(landmark)
	for id: String in _layout.points:
		var marker: Marker3D = _layout.get_node_or_null("Anchors/" + id.replace(".", "_"))
		_check(marker != null and marker.position == _layout.point(id)
			and marker.get_meta("veyr_id") == id, id + " Marker3D matches the runtime point")


func _check_floor(id: String) -> void:
	var point: Vector3 = _layout.point(id)
	if not point.is_finite():
		_check(false, id + " is missing")
		return
	var hit: Dictionary = _ray(point + Vector3.UP * 0.35, point - Vector3.UP * 0.35)
	_check(not hit.is_empty() and (hit.get("position", Vector3.INF) as Vector3).distance_to(point) < 0.05,
		id + " rests on its authored floor")


func _check_cover(actor_feet: Vector3, cover_id: String, target: Vector3) -> void:
	var actor: Vector3 = actor_feet + Vector3.UP * 1.2
	var cover: Vector3 = _layout.point(cover_id)
	var hit: Dictionary = _ray(actor, target)
	_check(not hit.is_empty() and absf((hit.get("position", Vector3.INF) as Vector3).z - cover.z) < 0.8,
		cover_id + " blocks the layer-one projectile line")
	var offset: Vector3 = Vector3.RIGHT * 2.2
	_check(_ray(actor + offset, target + offset).is_empty(), cover_id + " leaves a clear side lane")


func _check_void(at: Vector3, label: String) -> void:
	_check(_ray(at + Vector3.UP * 1.5, at - Vector3.UP * 2.5).is_empty(), label + " is a real gap")


func _check_ledge(at: Vector3, towards: Vector3, half_width: float, label: String) -> void:
	var start: Vector3 = at + Vector3.UP * 0.5
	var wall: Dictionary = _ray(start, start + towards * (half_width + 0.7))
	_check(not wall.is_empty() and absf((wall.get("position", Vector3.INF) as Vector3).distance_to(start) - half_width) < 0.25, label + " matches section width")
	start += Vector3.UP * 2
	var above := PhysicsRayQueryParameters3D.create(start, start + towards * (half_width + 0.7), Layout.PLAYER_FENCE_LAYER)
	_check(not _motor.get_world_3d().direct_space_state.intersect_ray(above).is_empty(), label + " catches jumps")


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return _motor.get_world_3d().direct_space_state.intersect_ray(query)


func _place(datum: Variant) -> void:
	var point: Vector3 = datum if datum is Vector3 else _layout.point(datum)
	_motor.reset_position = point + Vector3.UP * 0.94
	_motor.reset_motion()
	for frame: int in range(12):
		await physics_frame
		_step(Vector2.ZERO)
	_check(_motor.is_on_floor(), "grounded at " + str(datum))


func _walk_route(id: String) -> void:
	var points: PackedVector3Array = _layout.path(id)
	for reverse: bool in [false, true]:
		if reverse:
			points.reverse()
		await _place(points[0])
		var route_clear: bool = true
		for index: int in range(1, points.size()):
			var arrived: bool = await _walk_to(points[index])
			if not arrived:
				_check(false, "%s reverse=%s waypoint %s stopped at %s" % [id, reverse, points[index], _motor.position])
				route_clear = false
				break
		_check(route_clear, "%s reverse=%s uses the production motor without warps" % [id, reverse])


func _walk_to(target: Vector3) -> bool:
	for frame: int in range(1200):
		var delta: Vector3 = target - _motor.position
		var planar := Vector2(delta.x, delta.z)
		if planar.length() < 0.24 and absf(delta.y + 0.9) < 0.37 and _motor.is_on_floor():
			return true
		await physics_frame
		var direction: Vector2 = (planar * 2.5).limit_length()
		_motor.air_drift = Vector3(direction.x, 0, direction.y) * _motor.locomotion_speed
		_step(direction)
	return false


func _jump_at(id: String, direction: Vector3) -> void:
	await _place(id)
	var start: Vector3 = _motor.position
	_motor.air_drift = direction * 4.2
	_motor.launch(7.5)
	var peak: float = start.y
	for frame: int in range(52):
		await physics_frame
		_step(Vector2.ZERO)
		peak = maxf(peak, _motor.position.y)
	_check(_motor.is_on_floor() and peak > start.y + 0.8
		and direction.dot(_motor.position - start) > 1.7, id + " supports a forward jump and landing")


func _dodge_at(id: String) -> void:
	for octant: int in range(8):
		await _place(id)
		var start: Vector3 = _motor.position
		var direction: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, octant * TAU / 8)
		for frame: int in range(18):
			await physics_frame
			_step(Vector2.ZERO, {"velocity": direction * 8.0, "facing": direction})
		_check(_motor.is_on_floor() and direction.dot(_motor.position - start) > 2.1,
			id + " allows the production dodge movement in direction " + str(octant))


func _step(intent: Vector2, motion_request: Dictionary = {}) -> void:
	_tick += 1
	_motor.step_motor(STEP, _tick, intent, Vector3.RIGHT, Vector3.BACK, motion_request)
