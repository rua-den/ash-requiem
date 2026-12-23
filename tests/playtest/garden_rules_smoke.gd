extends SmokeBase
## The three Garden rules (held arrow, low arc, still zone) in one process: one engine start instead of three.

func _run() -> void:
	await _arrow_run()
	await _arc_run()
	await _zone_run()
	_finish("GARDEN_RULES")


## Garden held arrow with the real Kane: harmless while it hangs, same heading and remaining flight afterwards, the blink, the drawn lane matching the hit test, the answers, a very fast shot, the delta x 60 clock and pause.
func _arrow_run() -> void:
	_room = ROOM.instantiate() as Node3D
	_room.with_boss = false
	root.add_child(_room)
	current_scene = _room
	_player = _room.player
	input_target = _player
	await _frames(20)
	_check([DEF.damage, DEF.hang_ticks, DEF.blink_ticks] == [12.0, 60.0, 45.0], "12 damage, hangs 60, blinks 45")
	await _arrow_hanging()
	await _arrow_lane()
	await _arrow_answers()
	await _arrow_fast()
	await _arrow_clock()
	_check(Engine.time_scale == 1.0, "nothing here leaves time_scale changed")
	await _close_room()


## Garden low arc with the real Kane: one shape for the hit and the picture, the answers that work (inside, outside, jump, dodge, guard), the ones that do not (standing, stepping back, stepping aside), and the delta x 60 clock.
func _arc_run() -> void:
	_room = ROOM.instantiate() as Node3D
	_room.with_boss = false
	root.add_child(_room)
	current_scene = _room
	_player = _room.player
	input_target = _player
	await _frames(20)
	_arc_numbers()
	await _arc_shape()
	await _arc_answers()
	await _arc_out_of_reach()
	await _arc_clock()
	_check(Engine.time_scale == 1.0, "nothing here leaves time_scale changed")
	await _close_room()


## Garden still zone with the real Kane, grunt and caster bolt: its timeline, projectiles held on the rim (swept, so no speed skips it), the blink before they fly, ordinary enemies at half speed, Kane untouched, delta x 60 and pause.
func _zone_run() -> void:
	_room = ROOM.instantiate() as Node3D
	_room.with_boss = false
	root.add_child(_room)
	current_scene = _room
	_player = _room.player
	input_target = _player
	await _frames(20)
	_zone_numbers()
	await _zone_timeline()
	await _zone_arrows()
	await _zone_bolts()
	await _zone_enemies()
	await _zone_clock()
	_check(Engine.time_scale == 1.0, "nothing here leaves time_scale changed")
	await _close_room()


## Each section builds its own room; drop it, its keys and its hazards before the next.
func _close_room() -> void:
	for code: int in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_L]:
		_key(code, false)
	paused = false
	current_scene = null
	input_target = null
	_room.queue_free()
	await _frames(3)


# ==== arrow =================================================================

const ROOM := preload("res://game/campaign/garden/boss/test_room.tscn")
const DEF := preload("res://game/campaign/garden/rules/held_arrow.tres")
const FROM := Vector3(-6.0, 1.1, 0.0)

var _room: Node3D
var _player: Node3D


func _arrow_place(at: Vector3, facing := Vector3.LEFT) -> void:
	for code: int in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_L]:
		_key(code, false)
	_player.reset_player()
	_room.place_player(at, facing)
	await _frames(30)
	_room.place_player(at, facing)
	await _frames(2)


func _arrow_shoot(def: AshGardenArrowDef = DEF, from := FROM, dir := Vector3.RIGHT) -> AshGardenArrow:
	return AshGardenArrow.spawn(_room, def, from, dir, _player)


## Watches an arrow to its end; returns the reason, "" if it was still there after `limit` frames.
func _arrow_end_of(arrow: AshGardenArrow, limit := 300) -> String:
	var seen: Array = []
	arrow.resolved.connect(func(reason: String) -> void: seen.append(reason))
	for i in limit:
		if not seen.is_empty():
			break
		await physics_frame
	return seen[0] if not seen.is_empty() else ""


func _arrow_hanging() -> void:
	await _arrow_place(Vector3(0.0, 0.0, 6.0))
	var health: float = _player.health
	var arrow := _arrow_shoot()
	await _frames(12)  # about 2.8 m out
	arrow.hold(DEF.hang_ticks)
	var at := arrow.global_position
	var flown := arrow.travelled_m
	var heading := arrow.direction
	# Kane walks into the hanging arrow and stands where it is.
	_room.place_player(Vector3(at.x, 0.0, at.z))
	var blink_from := -1
	var frames := 0
	while arrow.is_held() and frames < 200:
		if arrow.is_blinking() and blink_from < 0:
			blink_from = frames
		if frames == 30:
			_check(arrow.global_position == at and arrow.travelled_m == flown and _player.health == health,
				"a hanging arrow does not move, age or hurt, even with Kane inside it")
			_room.place_player(Vector3(5.0, 0.0, 4.0))  # well off the line
		await physics_frame
		frames += 1
	_check(absi(frames - 60) <= 1, "hangs 60 ticks (%d)" % frames)
	_check(blink_from >= 14 and blink_from <= 16, "blinks for its last 45 (from frame %d)" % blink_from)
	await _frames(10)
	_check(arrow.direction == heading and absf(arrow.global_position.z - at.z) < 0.001 and arrow.global_position.x > at.x + 1.0,
		"flies on along the same line: never re-aimed at Kane")
	var total: Array = [0.0]
	arrow.resolved.connect(func(_r: String) -> void: total[0] = arrow.travelled_m)
	var ended: String = await _arrow_end_of(arrow)
	_check(ended == "expired" and absf(total[0] - DEF.range_m) < 0.01, "and ends after %.2f m of flight, the hang not counted" % total[0])


func _arrow_lane() -> void:
	for spec: Array in [[0.40, "hit"], [-0.40, "hit"], [0.52, "expired"], [-0.52, "expired"]]:
		await _arrow_place(Vector3(0.0, 0.0, spec[0]))
		var arrow := _arrow_shoot()
		var lane := arrow.get_node("Lane") as Node3D
		var width: float = (lane.get_node("Body") as MeshInstance3D).mesh.get_aabb().size.x
		_check(absf(width - DEF.hit_radius_m * 2.0) < 0.001, "lane is drawn %.2f m wide" % width)
		for part: String in ["Body", "Near", "Far"]:
			var rim := lane.get_node_or_null(part + "/Rim") as MeshInstance3D
			# The sides span the full width; each cap reaches the hit radius from its end of the path.
			var reach := 0.0
			if rim != null:
				for v: Vector3 in rim.mesh.get_faces():
					reach = maxf(reach, absf(v.x) if part == "Body" else Vector2(v.x, v.z).length())
			_check(absf(reach - DEF.hit_radius_m) < 0.001, "bright rim on the lane's %s edge (%.3f m)" % [part, reach])
		var result: String = await _arrow_end_of(arrow)
		_check(result == spec[1], "Kane %.2f m off the line: %s" % [spec[0], result])


func _arrow_answers() -> void:
	await _arrow_place(Vector3(0.0, 0.0, 0.0))
	var health: float = _player.health
	var hit: String = await _arrow_end_of(_arrow_shoot())
	_check(hit == "hit" and health - _player.health == 12.0, "standing in the lane takes 12 (%s)" % hit)
	await _arrow_place(Vector3(0.0, 0.0, 0.0))
	health = _player.health
	var stepped := _arrow_shoot()
	_key(KEY_W, true)  # screen-up is half across this lane
	var aside: String = await _arrow_end_of(stepped)
	_key(KEY_W, false)
	_check(aside == "expired" and _player.health == health, "a sidestep clears it (%s)" % aside)
	await _arrow_place(Vector3(0.0, 0.0, 0.0))
	health = _player.health
	var through := _arrow_shoot()
	for i in 200:
		if through.global_position.x > -1.0:
			break
		await physics_frame
	_tap(KEY_F)  # no direction held: he dodges back along the lane, so only the i-frames can save him
	var slipped := false
	var passed := ""
	for i in 60:
		if not is_instance_valid(through):
			break
		slipped = slipped or through.slipped
		passed = through.outcome
		await physics_frame
	_check(_player.health == health and slipped, "a dodge's i-frames let it through (slipped=%s %s)" % [slipped, passed])
	await _arrow_place(Vector3(0.0, 0.0, 0.0))
	health = _player.health
	_key(KEY_L, true)
	await _frames(20)
	var guarded: String = await _arrow_end_of(_arrow_shoot())
	_key(KEY_L, false)
	_check(guarded == "guard" and health - _player.health < 12.0, "guard blocks it (%s)" % guarded)
	await _arrow_place(Vector3(0.0, 0.0, 0.0))
	var last := _arrow_shoot()
	for i in 200:
		if last.global_position.x > -1.6:
			break
		await physics_frame
	_key(KEY_L, true)
	var perfect: String = await _arrow_end_of(last)
	_key(KEY_L, false)
	_check(perfect == "perfect_guard", "a late guard is a Perfect Guard (%s)" % perfect)


## 600 m/s is 10 m in one tick: a point test would jump straight over Kane.
func _arrow_fast() -> void:
	await _arrow_place(Vector3(0.0, 0.0, 0.0))
	var def := DEF.duplicate() as AshGardenArrowDef
	def.speed_mps = 600.0
	def.range_m = 40.0
	var arrow := _arrow_shoot(def)
	var result: String = await _arrow_end_of(arrow, 3)
	_check(result == "hit", "a very fast shot is swept onto Kane (%s)" % result)
	await _arrow_place(Vector3(0.0, 0.0, 6.0))
	var walled: String = await _arrow_end_of(_arrow_shoot(def), 3)
	_check(walled == "wall", "and stops at a wall (%s)" % walled)


func _arrow_clock() -> void:
	await _arrow_place(Vector3(0.0, 0.0, 6.0))
	Engine.time_scale = 0.25
	await _frames(2)
	var arrow := _arrow_shoot()
	arrow.hold(DEF.hang_ticks)
	var frames := 0
	while arrow.is_held() and frames < 400:
		if frames == 40:
			var left := arrow.hold_left
			paused = true
			await _frames(30)
			_check(arrow.hold_left == left and arrow.is_held(), "pause holds the hang")
			paused = false
		await physics_frame
		frames += 1
	_check(absi(frames - 240) <= 2, "at time_scale 0.25 it hangs four times the frames (%d)" % frames)
	var x := arrow.global_position.x
	await _frames(20)
	var moved := arrow.global_position.x - x
	_check(absf(moved - DEF.speed_mps * 20.0 * 0.25 / 60.0) < 0.1, "and flies at a quarter of the pace (%.2f m)" % moved)
	arrow.clear()
	Engine.time_scale = 1.0
	await _frames(3)


# ==== arc ===================================================================

const BOSS_ARC := preload("res://game/campaign/garden/rules/low_arc_boss.tres")
const CHAIN_ARC := preload("res://game/campaign/garden/rules/low_arc_chainbearer.tres")
## The sweep points at where Kane starts, along the screen's down axis, so W walks into it and S away.
const TOWARD := Vector3(0.7071068, 0.0, 0.7071068)


func _arc_numbers() -> void:
	_check([BOSS_ARC.inner_radius_m, BOSS_ARC.outer_radius_m, BOSS_ARC.angle_degrees, BOSS_ARC.damage, BOSS_ARC.warn_ticks]
		== [1.4, 4.8, 150.0, 16.0, 48.0], "boss sweep: 150 deg, 1.4-4.8 m, 16, 48 ticks")
	_check([CHAIN_ARC.inner_radius_m, CHAIN_ARC.outer_radius_m] == [1.8, 3.8], "Chainbearer sweep: 1.8-3.8 m")


func _arc_spawn(def: AshGardenLowArcDef = BOSS_ARC, facing := TOWARD, warn := -1.0) -> AshGardenLowArc:
	return AshGardenLowArc.spawn(_room, def, Vector3.ZERO, facing, _player, null, warn)


## The drawn fan (mesh triangles) and contains() must agree all over the floor.
func _arc_shape() -> void:
	for def: AshGardenLowArcDef in [BOSS_ARC, CHAIN_ARC]:
		var arc := _arc_spawn(def, Vector3(-0.3, 0.0, 1.0))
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
				if _arc_near_border(local, def):
					continue
				var drawn := _arc_in_faces(faces, Vector2(local.x, local.z))
				inside += int(drawn)
				wrong += int(drawn != arc.contains(point))
		_check(inside > 500 and wrong == 0, "drawn fan and hit fan agree (%d points inside, %d differ)" % [inside, wrong])
		_arc_rim(arc, def)
		arc.cancel()
		await _frames(1)
	# The point-blank burst is the same node as a full disc.
	var disc := (preload("res://game/campaign/garden/boss/kagari_tuning.tres").burst as AshGardenLowArcDef)
	var burst := _arc_spawn(disc)
	burst.auto_step = false
	_arc_rim(burst, disc)
	burst.cancel()
	await _frames(1)


## The bright hairline lies on the hit edge: it reaches both radii and no vertex leaves the fan.
func _arc_rim(arc: AshGardenLowArc, def: AshGardenLowArcDef) -> void:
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


func _arc_near_border(local: Vector3, def: AshGardenLowArcDef) -> bool:
	var r := Vector2(local.x, local.z).length()
	var angle := rad_to_deg(absf(atan2(local.x, -local.z)))
	return absf(r - def.inner_radius_m) < 0.03 or absf(r - def.outer_radius_m) < 0.03 \
		or absf(angle - def.angle_degrees * 0.5) < 1.0


func _arc_in_faces(faces: PackedVector3Array, point: Vector2) -> bool:
	for i in range(0, faces.size(), 3):
		if Geometry2D.point_is_inside_triangle(point, Vector2(faces[i].x, faces[i].z),
				Vector2(faces[i + 1].x, faces[i + 1].z), Vector2(faces[i + 2].x, faces[i + 2].z)):
			return true
	return false


## Starts Kane `distance` out on the sweep's middle, facing the attacker, runs `during` at `at_tick` and returns
## [outcome, health lost].
func _arc_trial(distance: float, during: Callable = Callable(), at_tick := 0, def: AshGardenLowArcDef = BOSS_ARC) -> Array:
	for code: int in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_L]:
		_key(code, false)
	_player.reset_player()
	_room.place_player(TOWARD * distance, -TOWARD)
	await _frames(40)  # dodge charges, i-frames and the last jump are over
	_room.place_player(TOWARD * distance, -TOWARD)
	await _frames(2)
	var health: float = _player.health
	var arc := _arc_spawn(def)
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
func _arc_walk(code: int, ticks: int) -> Callable:
	return func() -> void:
		_key(code, true)
		for i in ticks:
			await physics_frame
		_key(code, false)


func _arc_answers() -> void:
	var stand: Array = await _arc_trial(3.0)
	_check(stand == ["hit", 16.0], "standing in the fan is hit for 16 (%s)" % str(stand))
	var inward: Array = await _arc_trial(3.0, _arc_walk(KEY_W, 26), 4)
	_check(inward[0] == "miss" and _arc_flat() < BOSS_ARC.inner_radius_m, "stepping inside escapes (%s at %.2f m)" % [inward[0], _arc_flat()])
	var back: Array = await _arc_trial(3.0, _arc_walk(KEY_S, 12), 20)
	_check(back[0] == "hit" and _arc_flat() > 3.4, "a step back is still hit (%s at %.2f m)" % [back[0], _arc_flat()])
	for code: int in [KEY_A, KEY_D]:
		var aside: Array = await _arc_trial(3.0, _arc_walk(code, 16), 20)
		var off := rad_to_deg(Vector2(TOWARD.x, TOWARD.z).angle_to(Vector2(_player.motor.global_position.x, _player.motor.global_position.z)))
		_check(aside[0] == "hit" and absf(off) > 12.0, "a sidestep is still hit (%s, %.0f deg off)" % [aside[0], off])
	var far: Array = await _arc_trial(5.1)
	_check(far == ["miss", 0.0], "out past 4.8 m is safe (%s)" % str(far))
	var close: Array = await _arc_trial(1.2)
	_check(close == ["miss", 0.0], "inside 1.4 m is safe (%s)" % str(close))
	var jumped: Array = await _arc_trial(3.0, func() -> void: _tap(KEY_SPACE), 36)
	_check(jumped == ["jump", 0.0], "a jump clears it (%s)" % str(jumped))
	var dodged: Array = await _arc_trial(3.0, func() -> void: _tap(KEY_F), 45)
	_check(dodged == ["dodge", 0.0], "dodge i-frames pass through it (%s)" % str(dodged))
	var guarded: Array = await _arc_trial(3.0, func() -> void: _key(KEY_L, true), 4)
	_check(guarded[0] == "guard" and guarded[1] < 16.0, "a held guard blocks it (%s)" % str(guarded))
	var perfect: Array = await _arc_trial(3.0, func() -> void: _key(KEY_L, true), 42)
	_check(perfect == ["perfect_guard", 0.0], "a late guard is a Perfect Guard (%s)" % str(perfect))
	var chain_in: Array = await _arc_trial(1.6, Callable(), 0, CHAIN_ARC)
	var chain_hit: Array = await _arc_trial(2.6, Callable(), 0, CHAIN_ARC)
	_check(chain_in[0] == "miss" and chain_hit[0] == "hit", "Chainbearer radii use the same rule (%s %s)" % [chain_in[0], chain_hit[0]])


## Inside the fan on the floor plan, but a level below it or behind a wall: not hit.
func _arc_out_of_reach() -> void:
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


func _arc_flat() -> float:
	return Vector2(_player.motor.global_position.x, _player.motor.global_position.z).length()


## Frames until the arc strikes, holding `scale` and pausing for 30 frames after the 20th.
func _arc_strike_frames(scale: float, pause := false, warn := -1.0) -> int:
	_player.reset_player()
	_room.place_player(TOWARD * 6.0, -TOWARD)
	await _frames(2)
	Engine.time_scale = scale
	await _frames(2)  # the engine applies a new scale from the next frame
	var arc := _arc_spawn(BOSS_ARC, TOWARD, warn)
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


func _arc_clock() -> void:
	var normal: int = await _arc_strike_frames(1.0)
	var slowed: int = await _arc_strike_frames(0.25)
	var held: int = await _arc_strike_frames(1.0, true)
	var back: int = await _arc_strike_frames(1.0, false, 30.0)
	_check(absi(normal - 48) <= 1, "warns 48 ticks (%d frames)" % normal)
	_check(absi(slowed - 192) <= 2, "at time_scale 0.25 the same warning takes four times the frames (%d)" % slowed)
	_check(absi(held - normal) <= 1, "paused frames do not count (%d)" % held)
	_check(absi(back - 30) <= 1, "the returning sweep can warn 30 (%d)" % back)


# ==== zone ==================================================================

const ZONE := preload("res://game/campaign/garden/rules/still_zone.tres")
const BOSS_ZONE := preload("res://game/campaign/garden/rules/still_zone_boss.tres")
const ARROW := preload("res://game/campaign/garden/rules/held_arrow.tres")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const CASTER := preload("res://game/enemy/caster/caster.tscn")


func _zone_numbers() -> void:
	_check([ZONE.radius_m, ZONE.warn_ticks, ZONE.active_ticks, ZONE.crack_ticks, ZONE.enemy_speed_scale] == [5.0, 48.0, 180.0, 45.0, 0.5],
		"5 m, rim 48, holds 180, cracks 45, half speed")
	_check(ZONE.max_held == 2 and BOSS_ZONE.max_held == 5 and BOSS_ZONE.gap_degrees > 0.0, "two shots back in ordinary fights; five and a way out for the boss")


func _zone_place(at: Vector3, facing := Vector3.LEFT) -> void:
	for code: int in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_L]:
		_key(code, false)
	_player.reset_player()
	_room.place_player(at, facing)
	await _frames(30)
	_room.place_player(at, facing)
	await _frames(2)


func _zone_zone(def: AshGardenZoneDef = ZONE) -> AshGardenStillZone:
	return AshGardenStillZone.spawn(_room, def, Vector3.ZERO)


func _zone_shoot(def: AshGardenArrowDef = ARROW, from := Vector3(-9.0, 1.1, 0.0), dir := Vector3.RIGHT) -> AshGardenArrow:
	return AshGardenArrow.spawn(_room, def, from, dir, _player)


func _zone_until_phase(zone: AshGardenStillZone, phase: AshGardenStillZone.Phase, limit := 400) -> int:
	var frames := 0
	while is_instance_valid(zone) and zone.phase != phase and frames < limit:
		await physics_frame
		frames += 1
	return frames


func _zone_from_centre(node: Node3D) -> float:
	return Vector2(node.global_position.x, node.global_position.z).length()


func _zone_timeline() -> void:
	await _zone_place(Vector3(0.0, 0.0, 9.0))
	var zone := _zone_zone()
	var warned: int = await _zone_until_phase(zone, AshGardenStillZone.Phase.ACTIVE)
	var held: int = await _zone_until_phase(zone, AshGardenStillZone.Phase.CRACK)
	var cracked := 0
	while is_instance_valid(zone) and cracked < 100:
		await physics_frame
		cracked += 1
	_check(absi(warned - 48) <= 1 and absi(held - 180) <= 1 and absi(cracked - 45) <= 2, "timeline %d/%d/%d" % [warned, held, cracked])


func _zone_arrows() -> void:
	await _zone_place(Vector3(0.0, 0.0, 0.0))
	var zone := _zone_zone()
	var health: float = _player.health
	var early := _zone_shoot()
	await _frames(30)  # still only the rim
	_check(is_instance_valid(early) and not early.is_held() and _zone_from_centre(early) < 4.0, "the warning rim holds nothing")
	early.clear()
	await _zone_until_phase(zone, AshGardenStillZone.Phase.ACTIVE)
	var nocked := _zone_shoot(ARROW, Vector3(-5.0, 1.1, 0.0))
	await _frames(20)
	_check(is_instance_valid(nocked) and nocked.is_held() and _zone_from_centre(nocked) > 4.99, "a shot nocked on the rim is held there")
	if is_instance_valid(nocked):
		nocked.clear()
	var arrow := _zone_shoot()
	await _frames(40)
	_check(arrow.is_held() and absf(_zone_from_centre(arrow) - 5.0) < 0.001, "stops on the rim (%.3f m)" % _zone_from_centre(arrow))
	_check(AshGardenStillZone.is_held(arrow) and zone.held_count() == 1, "and says it is held")
	var heading := arrow.direction
	var flown := arrow.travelled_m
	await _frames(60)
	_check(arrow.travelled_m == flown and _player.health == health and not arrow.is_blinking(), "hangs without ageing or hurting")
	var fast := ARROW.duplicate() as AshGardenArrowDef
	fast.speed_mps = 3000.0  # 50 m a tick: both sides of the circle in one step
	var quick := _zone_shoot(fast, Vector3(-9.0, 1.1, 0.4))
	await _frames(3)
	_check(is_instance_valid(quick) and quick.is_held() and absf(_zone_from_centre(quick) - 5.0) < 0.001 and quick.global_position.x < 0.0,
		"a very fast shot is caught at the near rim")
	var third := _zone_shoot(ARROW, Vector3(-9.0, 1.1, -0.8))
	await _frames(40)
	_check(not is_instance_valid(third) and zone.held_count() == 2, "an ordinary zone holds two; the next is snuffed")
	quick.clear()  # 3000 m/s would reach Kane first and leave him untouchable for the slow one
	await _zone_until_phase(zone, AshGardenStillZone.Phase.CRACK)
	var blink := 0
	while arrow.is_held() and blink < 100:
		if not arrow.is_blinking():
			_check(false, "blinking through the whole crack")
			break
		await physics_frame
		blink += 1
	_check(absi(blink - 45) <= 2, "blinks 45 ticks before flying (%d)" % blink)
	var result := ""
	var seen: Array = []
	arrow.resolved.connect(func(reason: String) -> void: seen.append(reason))
	for i in 60:
		if not seen.is_empty():
			result = seen[0]
			break
		await physics_frame
	_check(result == "hit" and _player.health < health and heading == Vector3.RIGHT, "standing on the path at the crack is hit (%s)" % result)
	await _frames(20)


func _zone_bolts() -> void:
	await _zone_place(Vector3(0.0, 0.0, 0.0))
	var caster := CASTER.instantiate() as Node3D
	_room.add_child(caster)
	caster.position = Vector3(-9.0, 0.0, -9.0)
	caster.set_physics_process(false)
	caster.set("stable_id", 31)
	for speed: float in [8.5, 900.0]:
		await _zone_place(Vector3(0.0, 0.0, 0.0))
		var zone := _zone_zone()
		await _zone_until_phase(zone, AshGardenStillZone.Phase.ACTIVE)
		var health: float = _player.health
		var bolt := AshCasterBolt.spawn(_room, caster, _player, Vector3(-8.0, 0.0, 0.0), Vector3.RIGHT, caster.get("tuning"), 0.0)
		bolt.velocity = Vector3.RIGHT * speed
		await _frames(30)
		_check(is_instance_valid(bolt) and AshGardenStillZone.is_held(bolt) and absf(_zone_from_centre(bolt) - 5.0) < 0.001,
			"a caster bolt at %.0f m/s waits on the rim" % speed)
		var life := bolt.life
		await _frames(30)
		_check(bolt.life == life and _player.health == health and bolt.velocity == Vector3.RIGHT * speed, "keeping its life and heading, harmless")
		await _zone_until_phase(zone, AshGardenStillZone.Phase.CRACK)
		var frames := 0
		while is_instance_valid(bolt) and AshGardenStillZone.is_held(bolt) and frames < 100:
			await physics_frame
			frames += 1
		_check(absi(frames - 45) <= 2, "flies when the crack ends (%d)" % frames)
		if speed < 100.0:
			await _frames(60)
			_check(_player.health < health, "and hits Kane on its path")
		elif is_instance_valid(bolt):
			bolt.queue_free()
		await _frames(30)
	caster.queue_free()


## Walks a grunt for 30 frames from `at` toward Kane and returns how far it got.
func _zone_grunt_walk(grunt: Node3D, at: Vector3) -> float:
	grunt.global_position = at
	grunt.set("state", AshGrunt.State.APPROACH)
	await _frames(30)
	return grunt.global_position.distance_to(at)


func _zone_enemies() -> void:
	await _zone_place(Vector3(0.0, 0.0, 10.0))
	var grunt := GRUNT.instantiate() as Node3D
	grunt.call("setup", _player, null, 41, 11.0)
	_room.add_child(grunt)
	var free: float = await _zone_grunt_walk(grunt, Vector3(0.0, 0.0, -4.0))
	var zone := _zone_zone()
	zone.enemy_provider = func() -> Array: return [grunt, _player]
	await _zone_until_phase(zone, AshGardenStillZone.Phase.ACTIVE)
	var slow: float = await _zone_grunt_walk(grunt, Vector3(0.0, 0.0, -4.0))
	_check(absf(slow / free - 0.5) < 0.06, "a grunt inside walks at half speed (%.2f of %.2f m)" % [slow, free])
	_check((grunt.get("status") as EnemyStatus).speed_scale() == 0.5, "which also slows its windups")
	grunt.global_position = Vector3(-9.0, 0.0, -9.0)
	await _frames(2)
	_check((grunt.get("status") as EnemyStatus).speed_scale() == 1.0, "leaving restores it")
	grunt.global_position = Vector3(0.0, 0.0, -2.0)
	await _frames(2)
	zone.clear()
	await _frames(2)
	_check((grunt.get("status") as EnemyStatus).speed_scale() == 1.0, "so does the zone going")
	grunt.queue_free()
	var outside: float = await _zone_kane_walk(false)
	var inside: float = await _zone_kane_walk(true)
	_check(outside > 1.5 and absf(inside - outside) < 0.01, "Kane walks the same inside as out (%.3f, %.3f m)" % [inside, outside])


func _zone_kane_walk(zoned: bool) -> float:
	await _zone_place(Vector3(1.0, 0.0, 1.0))
	var zone: AshGardenStillZone = null
	if zoned:
		zone = _zone_zone()
		zone.enemy_provider = func() -> Array: return [_player]
		await _zone_until_phase(zone, AshGardenStillZone.Phase.ACTIVE)
	var from: Vector3 = _player.motor.global_position
	_key(KEY_W, true)
	await _frames(30)
	_key(KEY_W, false)
	var walked: float = _player.motor.global_position.distance_to(from)
	if zone != null:
		zone.clear()
	await _frames(2)
	return walked


func _zone_clock() -> void:
	await _zone_place(Vector3(0.0, 0.0, 9.0))
	Engine.time_scale = 0.25
	await _frames(2)
	var zone := _zone_zone()
	await _frames(100)
	var age := zone.age_ticks
	_check(absf(age - 25.0) < 0.6, "at time_scale 0.25 a hundred frames are 25 ticks (%.2f)" % age)
	paused = true
	await _frames(30)
	_check(zone.age_ticks == age, "pause holds the zone")
	paused = false
	Engine.time_scale = 1.0
	zone.clear()
	await _frames(3)
