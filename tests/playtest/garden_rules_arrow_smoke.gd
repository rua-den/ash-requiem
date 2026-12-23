extends SmokeBase
## Garden held arrow with the real Kane: harmless while it hangs, same heading and remaining flight afterwards, the
## blink, the drawn lane matching the hit test, the answers, a very fast shot, the delta x 60 clock and pause.

const ROOM := preload("res://game/campaign/garden/boss/test_room.tscn")
const DEF := preload("res://game/campaign/garden/rules/held_arrow.tres")
const FROM := Vector3(-6.0, 1.1, 0.0)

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
	_check([DEF.damage, DEF.hang_ticks, DEF.blink_ticks] == [12.0, 60.0, 45.0], "12 damage, hangs 60, blinks 45")
	await _hanging()
	await _lane()
	await _answers()
	await _fast()
	await _clock()
	_check(Engine.time_scale == 1.0, "nothing here leaves time_scale changed")
	_finish("GARDEN_ARROW")


func _place(at: Vector3, facing := Vector3.LEFT) -> void:
	for code: int in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_L]:
		_key(code, false)
	_player.reset_player()
	_room.place_player(at, facing)
	await _frames(30)
	_room.place_player(at, facing)
	await _frames(2)


func _shoot(def: AshGardenArrowDef = DEF, from := FROM, dir := Vector3.RIGHT) -> AshGardenArrow:
	return AshGardenArrow.spawn(_room, def, from, dir, _player)


## Watches an arrow to its end; returns the reason, "" if it was still there after `limit` frames.
func _end_of(arrow: AshGardenArrow, limit := 300) -> String:
	var seen: Array = []
	arrow.resolved.connect(func(reason: String) -> void: seen.append(reason))
	for i in limit:
		if not seen.is_empty():
			break
		await physics_frame
	return seen[0] if not seen.is_empty() else ""


func _hanging() -> void:
	await _place(Vector3(0.0, 0.0, 6.0))
	var health: float = _player.health
	var arrow := _shoot()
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
	var ended: String = await _end_of(arrow)
	_check(ended == "expired" and absf(total[0] - DEF.range_m) < 0.01, "and ends after %.2f m of flight, the hang not counted" % total[0])


func _lane() -> void:
	for spec: Array in [[0.40, "hit"], [-0.40, "hit"], [0.52, "expired"], [-0.52, "expired"]]:
		await _place(Vector3(0.0, 0.0, spec[0]))
		var arrow := _shoot()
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
		var result: String = await _end_of(arrow)
		_check(result == spec[1], "Kane %.2f m off the line: %s" % [spec[0], result])


func _answers() -> void:
	await _place(Vector3(0.0, 0.0, 0.0))
	var health: float = _player.health
	var hit: String = await _end_of(_shoot())
	_check(hit == "hit" and health - _player.health == 12.0, "standing in the lane takes 12 (%s)" % hit)
	await _place(Vector3(0.0, 0.0, 0.0))
	health = _player.health
	var stepped := _shoot()
	_key(KEY_W, true)  # screen-up is half across this lane
	var aside: String = await _end_of(stepped)
	_key(KEY_W, false)
	_check(aside == "expired" and _player.health == health, "a sidestep clears it (%s)" % aside)
	await _place(Vector3(0.0, 0.0, 0.0))
	health = _player.health
	var through := _shoot()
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
	await _place(Vector3(0.0, 0.0, 0.0))
	health = _player.health
	_key(KEY_L, true)
	await _frames(20)
	var guarded: String = await _end_of(_shoot())
	_key(KEY_L, false)
	_check(guarded == "guard" and health - _player.health < 12.0, "guard blocks it (%s)" % guarded)
	await _place(Vector3(0.0, 0.0, 0.0))
	var last := _shoot()
	for i in 200:
		if last.global_position.x > -1.6:
			break
		await physics_frame
	_key(KEY_L, true)
	var perfect: String = await _end_of(last)
	_key(KEY_L, false)
	_check(perfect == "perfect_guard", "a late guard is a Perfect Guard (%s)" % perfect)


## 600 m/s is 10 m in one tick: a point test would jump straight over Kane.
func _fast() -> void:
	await _place(Vector3(0.0, 0.0, 0.0))
	var def := DEF.duplicate() as AshGardenArrowDef
	def.speed_mps = 600.0
	def.range_m = 40.0
	var arrow := _shoot(def)
	var result: String = await _end_of(arrow, 3)
	_check(result == "hit", "a very fast shot is swept onto Kane (%s)" % result)
	await _place(Vector3(0.0, 0.0, 6.0))
	var walled: String = await _end_of(_shoot(def), 3)
	_check(walled == "wall", "and stops at a wall (%s)" % walled)


func _clock() -> void:
	await _place(Vector3(0.0, 0.0, 6.0))
	Engine.time_scale = 0.25
	await _frames(2)
	var arrow := _shoot()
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
