extends SmokeBase
## Garden low arc with the real Kane: one shape for the hit and the picture, the answers that work (inside, outside,
## jump, dodge, guard), the ones that do not (standing, stepping back, stepping aside), and the delta x 60 clock.

const ROOM := preload("res://game/campaign/garden/boss/test_room.tscn")
const BOSS_ARC := preload("res://game/campaign/garden/rules/low_arc_boss.tres")
const CHAIN_ARC := preload("res://game/campaign/garden/rules/low_arc_chainbearer.tres")
## The sweep points at where Kane starts, along the screen's down axis, so W walks into it and S away.
const TOWARD := Vector3(0.7071068, 0.0, 0.7071068)

var _room: Node3D
var _player: Node3D


func _run() -> void:
	_room = ROOM.instantiate() as Node3D
	_room.with_boss = false
	root.add_child(_room)
	current_scene = _room
	_player = _room.player
	input_target = _player
	await _frames(20)
	_numbers()
	await _shape()
	await _answers()
	await _out_of_reach()
	await _clock()
	_check(Engine.time_scale == 1.0, "nothing here leaves time_scale changed")
	_finish("GARDEN_ARC")


func _numbers() -> void:
	_check([BOSS_ARC.inner_radius_m, BOSS_ARC.outer_radius_m, BOSS_ARC.angle_degrees, BOSS_ARC.damage, BOSS_ARC.warn_ticks]
		== [1.4, 4.8, 150.0, 16.0, 48.0], "boss sweep: 150 deg, 1.4-4.8 m, 16, 48 ticks")
	_check([CHAIN_ARC.inner_radius_m, CHAIN_ARC.outer_radius_m] == [1.8, 3.8], "Chainbearer sweep: 1.8-3.8 m")


func _spawn(def: AshGardenLowArcDef = BOSS_ARC, facing := TOWARD, warn := -1.0) -> AshGardenLowArc:
	return AshGardenLowArc.spawn(_room, def, Vector3.ZERO, facing, _player, null, warn)


## The drawn fan (mesh triangles) and contains() must agree all over the floor.
func _shape() -> void:
	for def: AshGardenLowArcDef in [BOSS_ARC, CHAIN_ARC]:
		var arc := _spawn(def, Vector3(-0.3, 0.0, 1.0))
		arc.auto_step = false
		var fill := arc.get_node("Fill") as MeshInstance3D
		var faces := fill.mesh.get_faces()
		var wrong := 0
		var inside := 0
		for ix in range(-56, 57):
			for iz in range(-56, 57):
				# off the lattice of the 3 degree triangle edges, where a point belongs to neither side
				var point := Vector3(ix * 0.097 + 0.0031, 0.0, iz * 0.097 + 0.0017)
				var local := fill.to_local(point)
				if _near_border(local, def):
					continue
				var drawn := _in_faces(faces, Vector2(local.x, local.z))
				inside += int(drawn)
				wrong += int(drawn != arc.contains(point))
		_check(inside > 500 and wrong == 0, "drawn fan and hit fan agree (%d points inside, %d differ)" % [inside, wrong])
		_rim(arc, def)
		arc.cancel()
		await _frames(1)
	# The point-blank burst is the same node as a full disc.
	var disc := (preload("res://game/campaign/garden/boss/kagari_tuning.tres").burst as AshGardenLowArcDef)
	var burst := _spawn(disc)
	burst.auto_step = false
	_rim(burst, disc)
	burst.cancel()
	await _frames(1)


## The bright hairline lies on the hit edge: it reaches both radii and no vertex leaves the fan.
func _rim(arc: AshGardenLowArc, def: AshGardenLowArcDef) -> void:
	var rim := arc.get_node_or_null("Rim") as MeshInstance3D
	_check(rim != null, "the sweep has a bright rim")
	if rim == null:
		return
	var near := INF
	var far := 0.0
	var wide := 0.0
	for v: Vector3 in rim.mesh.get_faces():
		var r := Vector2(v.x, v.z).length()
		near = minf(near, r)
		far = maxf(far, r)
		wide = maxf(wide, rad_to_deg(absf(atan2(v.x, -v.z))))
	var inner := def.inner_radius_m if def.inner_radius_m > 0.0 else def.outer_radius_m - AshGardenShape.LOOK.hazard_rim_width_m
	_check(absf(far - def.outer_radius_m) < 0.001 and absf(near - inner) < 0.001 and wide <= def.angle_degrees * 0.5 + 0.01,
		"the rim sits on the hit edge (%.3f-%.3f m, %.1f deg)" % [near, far, wide])


func _near_border(local: Vector3, def: AshGardenLowArcDef) -> bool:
	var r := Vector2(local.x, local.z).length()
	var angle := rad_to_deg(absf(atan2(local.x, -local.z)))
	return absf(r - def.inner_radius_m) < 0.03 or absf(r - def.outer_radius_m) < 0.03 \
		or absf(angle - def.angle_degrees * 0.5) < 1.0


func _in_faces(faces: PackedVector3Array, point: Vector2) -> bool:
	for i in range(0, faces.size(), 3):
		if Geometry2D.point_is_inside_triangle(point, Vector2(faces[i].x, faces[i].z),
				Vector2(faces[i + 1].x, faces[i + 1].z), Vector2(faces[i + 2].x, faces[i + 2].z)):
			return true
	return false


## Starts Kane `distance` out on the sweep's middle, facing the attacker, runs `during` at `at_tick` and returns
## [outcome, health lost].
func _trial(distance: float, during: Callable = Callable(), at_tick := 0, def: AshGardenLowArcDef = BOSS_ARC) -> Array:
	for code: int in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_L]:
		_key(code, false)
	_player.reset_player()
	_room.place_player(TOWARD * distance, -TOWARD)
	await _frames(40)  # dodge charges, i-frames and the last jump are over
	_room.place_player(TOWARD * distance, -TOWARD)
	await _frames(2)
	var health: float = _player.health
	var arc := _spawn(def)
	var seen: Array = []
	arc.struck.connect(func(result: String) -> void: seen.append(result))
	for tick in int(def.warn_ticks) + 2:
		if tick == at_tick and during.is_valid():
			during.call()
		await physics_frame
		if not seen.is_empty():
			break
	for code: int in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_L]:
		_key(code, false)
	await _frames(2)
	return [seen[0] if not seen.is_empty() else "none", health - _player.health]


## Holds a movement key for `ticks`, then lets go.
func _walk(code: int, ticks: int) -> Callable:
	return func() -> void:
		_key(code, true)
		for i in ticks:
			await physics_frame
		_key(code, false)


func _answers() -> void:
	var stand: Array = await _trial(3.0)
	_check(stand == ["hit", 16.0], "standing in the fan is hit for 16 (%s)" % str(stand))
	var inward: Array = await _trial(3.0, _walk(KEY_W, 26), 4)
	_check(inward[0] == "miss" and _flat() < BOSS_ARC.inner_radius_m, "stepping inside escapes (%s at %.2f m)" % [inward[0], _flat()])
	var back: Array = await _trial(3.0, _walk(KEY_S, 12), 20)
	_check(back[0] == "hit" and _flat() > 3.4, "a step back is still hit (%s at %.2f m)" % [back[0], _flat()])
	for code: int in [KEY_A, KEY_D]:
		var aside: Array = await _trial(3.0, _walk(code, 16), 20)
		var off := rad_to_deg(Vector2(TOWARD.x, TOWARD.z).angle_to(Vector2(_player.motor.global_position.x, _player.motor.global_position.z)))
		_check(aside[0] == "hit" and absf(off) > 12.0, "a sidestep is still hit (%s, %.0f deg off)" % [aside[0], off])
	var far: Array = await _trial(5.1)
	_check(far == ["miss", 0.0], "out past 4.8 m is safe (%s)" % str(far))
	var close: Array = await _trial(1.2)
	_check(close == ["miss", 0.0], "inside 1.4 m is safe (%s)" % str(close))
	var jumped: Array = await _trial(3.0, func() -> void: _tap(KEY_SPACE), 36)
	_check(jumped == ["jump", 0.0], "a jump clears it (%s)" % str(jumped))
	var dodged: Array = await _trial(3.0, func() -> void: _tap(KEY_F), 45)
	_check(dodged == ["dodge", 0.0], "dodge i-frames pass through it (%s)" % str(dodged))
	var guarded: Array = await _trial(3.0, func() -> void: _key(KEY_L, true), 4)
	_check(guarded[0] == "guard" and guarded[1] < 16.0, "a held guard blocks it (%s)" % str(guarded))
	var perfect: Array = await _trial(3.0, func() -> void: _key(KEY_L, true), 42)
	_check(perfect == ["perfect_guard", 0.0], "a late guard is a Perfect Guard (%s)" % str(perfect))
	var chain_in: Array = await _trial(1.6, Callable(), 0, CHAIN_ARC)
	var chain_hit: Array = await _trial(2.6, Callable(), 0, CHAIN_ARC)
	_check(chain_in[0] == "miss" and chain_hit[0] == "hit", "Chainbearer radii use the same rule (%s %s)" % [chain_in[0], chain_hit[0]])


## Inside the fan on the floor plan, but a level below it or behind a wall: not hit.
func _out_of_reach() -> void:
	for spec: Array in [["a level below", 1.5, false, "miss"], ["a small step below", 0.6, false, "hit"], ["behind a wall", 0.0, true, "miss"]]:
		_player.reset_player()
		_room.place_player(TOWARD * 3.0, -TOWARD)
		await _frames(30)
		_room.place_player(TOWARD * 3.0, -TOWARD)
		var wall: StaticBody3D = null
		if spec[2]:
			wall = StaticBody3D.new()
			wall.collision_layer = 1
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(1.4, 1.0, 0.3)
			shape.shape = box
			wall.add_child(shape)
			_room.add_child(wall)
			wall.global_position = TOWARD * 2.0 + Vector3.UP * 0.5
			wall.rotation.y = AshGardenShape.yaw_of(TOWARD)
		await _frames(2)
		var health: float = _player.health
		var arc := AshGardenLowArc.spawn(_room, BOSS_ARC, Vector3(0.0, spec[1], 0.0), TOWARD, _player)
		var seen: Array = []
		arc.struck.connect(func(result: String) -> void: seen.append(result))
		await _frames(int(BOSS_ARC.warn_ticks) + 2)
		var result: String = seen[0] if not seen.is_empty() else "none"
		_check(result == spec[3] and (_player.health == health) == (spec[3] == "miss"), "%s: %s" % [spec[0], result])
		if wall != null:
			wall.free()


func _flat() -> float:
	return Vector2(_player.motor.global_position.x, _player.motor.global_position.z).length()


## Frames until the arc strikes, holding `scale` and pausing for 30 frames after the 20th.
func _strike_frames(scale: float, pause := false, warn := -1.0) -> int:
	_player.reset_player()
	_room.place_player(TOWARD * 6.0, -TOWARD)
	await _frames(2)
	Engine.time_scale = scale
	await _frames(2)  # the engine applies a new scale from the next frame
	var arc := _spawn(BOSS_ARC, TOWARD, warn)
	var seen: Array = []
	arc.struck.connect(func(result: String) -> void: seen.append(result))
	var frames := 0
	while seen.is_empty() and frames < 400:
		if pause and frames == 20:
			var age := arc.age_ticks
			paused = true
			await _frames(30)
			_check(arc.age_ticks == age and seen.is_empty(), "pause holds the warning")
			paused = false
		await physics_frame
		frames += 1
	Engine.time_scale = 1.0
	await _frames(3)
	return frames


func _clock() -> void:
	var normal: int = await _strike_frames(1.0)
	var slowed: int = await _strike_frames(0.25)
	var held: int = await _strike_frames(1.0, true)
	var back: int = await _strike_frames(1.0, false, 30.0)
	_check(absi(normal - 48) <= 1, "warns 48 ticks (%d frames)" % normal)
	_check(absi(slowed - 192) <= 2, "at time_scale 0.25 the same warning takes four times the frames (%d)" % slowed)
	_check(absi(held - normal) <= 1, "paused frames do not count (%d)" % held)
	_check(absi(back - 30) <= 1, "the returning sweep can warn 30 (%d)" % back)
