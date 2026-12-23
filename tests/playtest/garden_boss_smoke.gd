extends SmokeBase
## Demon Kagari with the real Kane in the fountain court: her look leaves the playable Kagari's materials alone, each of her three attacks
## works in the room, True Issen and Deflect Issen answer them, and hitstop, death, delta x 60 and pause hold.

const ROOM := preload("res://game/campaign/garden/boss/test_room.tscn")
const PLAYABLE := preload("res://game/characters/models/kagari_r34.tscn")
const BOSS_ZONE := preload("res://game/campaign/garden/rules/still_zone_boss.tres")

var _room: Node3D
var _player: Node3D
var _boss: AshGardenKagari
var _started: Array[StringName] = []
var _finished: Array[StringName] = []
var _original: Dictionary = {}


func _run() -> void:
	_original = _source_colours()
	_room = ROOM.instantiate() as Node3D
	_room.court = true
	root.add_child(_room)
	current_scene = _room
	_player = _room.player
	_boss = _room.boss
	_boss.auto_attack = false
	_boss.attack_started.connect(func(attack: StringName) -> void: _started.append(attack))
	_boss.attack_finished.connect(func(attack: StringName) -> void: _finished.append(attack))
	input_target = _player
	await _frames(20)
	await _look()
	await _sweep()
	await _true_issen()
	await _volley()
	await _deflect()
	await _still_zone()
	await _clock()
	await _choosing()
	await _way_out()
	await _freed_mid_attack()
	await _death_reentry()
	await _death()
	_check(Engine.time_scale == 1.0, "nothing here leaves time_scale changed")
	_finish("GARDEN_BOSS")


## Albedo of every surface material in the shared R34 model, read before any boss exists.
func _source_colours() -> Dictionary:
	var out := {}
	var model := (load(KagariR34Model.MODEL_PATH) as PackedScene).instantiate()
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface in mesh.mesh.get_surface_count():
			var mat := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
			if mat != null:
				out["%s/%d" % [mesh.name, surface]] = [mat, mat.albedo_color, mat.next_pass, mat.emission_enabled]
	model.free()
	return out


func _overrides(model: SkeletalCharacterModel) -> int:
	var count := 0
	for node in model.visual.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			if mesh.get_surface_override_material(surface) != null:
				count += 1
	return count


func _look() -> void:
	var body := _boss.body
	_check(body.get("_player") == null, "her model adopts no player, though she has get_state_label")
	_check(body.demon and is_equal_approx(body.model_scale, 1.25) and _overrides(body) > 5, "demon: 1.25, own surface materials")
	_check((body.find_child("Horns", true, false) as Node3D).visible, "demon: horns")
	var playable := PLAYABLE.instantiate() as KagariR34Model
	root.add_child(playable)
	await _frames(3)
	_check(_overrides(playable) == 0, "the playable Kagari gets no override")
	var changed: Array[String] = []
	for key: String in _original:
		var entry: Array = _original[key]
		var mat := entry[0] as BaseMaterial3D
		if mat.albedo_color != entry[1] or mat.next_pass != entry[2] or mat.emission_enabled != entry[3]:
			changed.append(key)
	_check(not _original.is_empty() and changed.is_empty(), "shared materials are untouched %s" % str(changed))
	playable.queue_free()
	_boss.set_demon(false)
	_check(_overrides(body) == 0 and is_equal_approx(body.model_scale, 1.0) and not (body.find_child("Horns", true, false) as Node3D).visible,
		"human form: no overrides, 1.0, no horns")
	_boss.set_demon(true)


## Kane `distance` in front of her, both reset, nothing of hers left out.
func _stage(distance: float) -> void:
	for code: int in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_L]:
		_key(code, false)
	_boss.cancel_attack()
	_boss.global_position = _at(-5.0, 0.0)
	_boss.rotation.y = AshGardenShape.yaw_of(Vector3.RIGHT)
	_boss.receiver.reset_health()
	_player.reset_player()
	_room.place_player(_at(-5.0 + distance, 0.0), Vector3.LEFT)
	await _frames(40)
	_room.place_player(_at(-5.0 + distance, 0.0), Vector3.LEFT)
	await _frames(2)
	_started.clear()
	_finished.clear()


## A spot on the court floor, measured from its middle.
func _at(x: float, z: float) -> Vector3:
	return _room.center + Vector3(x, 0.0, z)


func _until(condition: Callable, limit := 600) -> int:
	var frames := 0
	while not condition.call() and frames < limit:
		await physics_frame
		frames += 1
	return frames


func _previews() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in get_nodes_in_group(AshGardenKagari.PREVIEW_GROUP):
		if not node.is_queued_for_deletion():
			out.append(node as Node3D)
	return out


func _sweep() -> void:
	await _stage(3.0)
	var health: float = _player.health
	_check(_boss.perform(&"low_arc") and not _boss.perform(&"held_arrows"), "she takes one order at a time")
	var arc := _boss.arc
	var facing := arc.facing
	_check(arc.warn_ticks == 48.0 and arc.def == _boss.tuning.low_arc, "her sweep warns 48 ticks")
	await _frames(10)
	_check(_boss.telegraph.visible and bool(_boss.get_threat().threatening) and not bool(_boss.get_threat().in_cue), "warned, not yet in the cue")
	_room.place_player(_at(-2.0, 1.5))
	await _frames(2)
	_check(arc.facing == facing and AshGardenShape.flat_dir(-_boss.global_basis.z).dot(facing) > 0.999, "the swing does not follow Kane")
	_room.place_player(_at(-2.0, 0.0), Vector3.LEFT)
	await _until(func() -> bool: return arc.phase != AshGardenLowArc.Phase.WARN, 80)
	_check(arc.outcome == "hit" and is_equal_approx(health - _player.health, 16.0), "standing in it costs 16 (%s)" % arc.outcome)
	var recovery: int = await _until(func() -> bool: return _boss.state == AshGardenKagari.State.IDLE, 200)
	_check(absi(recovery - 60) <= 2 and _finished == [&"low_arc"], "open for 60 ticks after it (%d)" % recovery)


func _true_issen() -> void:
	await _stage(2.8)
	var health: float = _player.health
	_boss.perform(&"low_arc")
	var arc := _boss.arc
	await _until(func() -> bool: return bool(_boss.get_threat().in_cue), 80)
	await _frames(2)
	_tap(KEY_F)
	await _frames(40)
	_check(_boss.receiver.health < _boss.tuning.max_health, "True Issen reaches her")
	_check(_player.health == health and (not is_instance_valid(arc) or arc.outcome != "hit"), "and the sweep never lands")


func _volley() -> void:
	await _stage(6.0)
	var health: float = _player.health
	_boss.perform(&"held_arrows")
	await _frames(2)
	var lanes := _previews()
	_check(lanes.size() == 3 and _boss.arrows.is_empty(), "three lanes are drawn before she looses")
	var drawn: Array[Vector3] = []
	for lane in lanes:
		drawn.append(AshGardenShape.flat_dir(-lane.global_basis.z))
	var draw: int = await _until(func() -> bool: return _boss.arrows.size() == 3, 120)
	_check(absi(draw + 2 - 54) <= 2 and _previews().is_empty(), "she draws 54 ticks, then the arrows carry the lanes (%d)" % (draw + 2))
	var shots := _boss.arrows.duplicate()
	var matching := 0
	for i in shots.size():
		if (shots[i] as AshGardenArrow).direction.dot(drawn[i]) > 0.9999:
			matching += 1
	_check(matching == 3 and shots.all(func(a: AshGardenArrow) -> bool: return a.is_held()), "they hang along exactly the drawn lanes")
	var released: Array[int] = [-1, -1, -1]
	var outcomes: Array[String] = ["", "", ""]
	for i in 3:
		(shots[i] as AshGardenArrow).resolved.connect(func(outcome: String) -> void: outcomes[i] = outcome)
	for frame in range(1, 200):
		await physics_frame
		for i in 3:
			if released[i] < 0 and is_instance_valid(shots[i]) and (shots[i] as AshGardenArrow).state == AshGardenArrow.State.FLYING:
				released[i] = frame
		if not released.has(-1):
			break
	_check(absi(released[0] - 60) <= 2 and released[1] - released[0] == 18 and released[2] - released[1] == 18,
		"released at 60 and then every 18 ticks %s" % str(released))
	await _until(func() -> bool: return _boss.is_free(), 200)
	_check(outcomes[1] == "hit" and is_equal_approx(health - _player.health, 12.0), "standing on the middle lane costs 12 %s" % str(outcomes))


func _deflect() -> void:
	await _stage(5.0)
	var health: float = _player.health
	_boss.perform(&"held_arrows")
	await _until(func() -> bool: return _boss.arrows.size() == 3, 120)
	var middle := _boss.arrows[1]
	var last := _boss.arrows[2]
	var result: Array[String] = [""]
	middle.resolved.connect(func(outcome: String) -> void: result[0] = outcome)
	await _until(func() -> bool: return middle.state == AshGardenArrow.State.FLYING and middle.travelled_m > 2.2, 200)
	_key(KEY_L, true)
	await _until(func() -> bool: return result[0] != "", 30)
	_check(result[0] == "perfect_guard" and is_instance_valid(last) and last.is_held(), "a late guard is perfect, one arrow still hanging (%s)" % result[0])
	_key(KEY_L, false)
	await _frames(2)
	_tap(KEY_J)
	await _frames(30)
	_check(_boss.receiver.health < _boss.tuning.max_health, "Deflect Issen reaches her")
	_check(_boss.arrows.is_empty() and get_nodes_in_group(AshGardenArrow.GROUP).is_empty(), "one Deflect clears the whole volley")
	_check(_player.health == health, "and costs Kane nothing")


func _still_zone() -> void:
	await _stage(6.0)
	var health: float = _player.health
	_boss.perform(&"still_zone")
	await _frames(2)
	var zone := _boss.zone
	var centre := zone.global_position
	var from_boss := Vector2(centre.x - _boss.global_position.x, centre.z - _boss.global_position.z).length()
	_check(zone.def == BOSS_ZONE and zone.contains(_player.motor.global_position), "the circle opens over Kane")
	_check(from_boss >= BOSS_ZONE.radius_m + _boss.tuning.zone_clearance_m - 0.01, "she stays outside it (%.2f m)" % from_boss)
	var lanes := _previews()
	var blocked := 0
	for degrees: float in [-BOSS_ZONE.gap_degrees * 0.5, 0.0, BOSS_ZONE.gap_degrees * 0.5]:
		var exit_point := centre + zone.gap_direction.rotated(Vector3.UP, deg_to_rad(degrees)) * BOSS_ZONE.radius_m
		for lane in lanes:
			var start := AshGardenShape.flat(lane.global_position)
			var end := start + AshGardenShape.flat(-lane.global_basis.z).normalized() * _boss.tuning.arrow.range_m
			if AshGardenShape.distance_to_segment(AshGardenShape.flat(exit_point), start, end) <= _boss.tuning.arrow.hit_radius_m:
				blocked += 1
	_check(lanes.size() == 5 and blocked == 0, "five lanes, none across the way out")
	await _until(func() -> bool: return is_instance_valid(zone) and zone.held_count() == 5, 200)
	_check(zone.held_count() == 5 and _boss.arrows.size() == 5 and _player.health == health, "all five hang on the rim, harming nobody")
	_check(not _boss.is_free(), "she does not count as free while they hang")
	await _until(func() -> bool: return _boss.is_free(), 500)
	_check(_boss.is_free() and is_equal_approx(health - _player.health, 12.0), "standing still at the crack costs one arrow")


func _clock() -> void:
	await _stage(6.0)
	_boss.perform(&"held_arrows")
	await _frames(10)
	paused = true
	await _frames(90)
	_check(_boss.arrows.is_empty() and _boss.state == AshGardenKagari.State.WINDUP, "paused: she does not draw on")
	paused = false
	_boss.receiver.request_feedback(1.0)
	await _frames(50)
	_check(_boss.arrows.is_empty(), "her hitstop holds the draw")
	var rest: int = await _until(func() -> bool: return _boss.arrows.size() == 3, 120)
	_check(rest >= 44, "and it resumes from where it was (%d)" % rest)
	await _stage(6.0)
	Engine.time_scale = 0.25
	await _frames(2)
	_boss.perform(&"held_arrows")
	var slow: int = await _until(func() -> bool: return _boss.arrows.size() == 3, 400)
	Engine.time_scale = 1.0
	_check(absi(slow - 216) <= 8, "time_scale 0.25: the 54 tick draw takes four times the frames (%d)" % slow)
	await _frames(2)


## Left to herself she walks into range and gets through all three.
func _choosing() -> void:
	await _stage(6.0)
	_boss.auto_attack = true
	var start := _boss.global_position
	var walked := 0.0
	for frame in 1500:
		await physics_frame
		walked = maxf(walked, _boss.global_position.distance_to(start))
		if frame % 60 == 0:
			_player.reset_player()
			_room.place_player(_at(1.0, 0.0), Vector3.LEFT)
		if _started.size() >= 3:
			break
	_boss.auto_attack = false
	_check(_started == [&"low_arc", &"held_arrows", &"still_zone"] and walked > 1.0, "on her own: sweep, volley, still zone %s" % str(_started))


func _death() -> void:
	await _stage(6.0)
	_boss.perform(&"still_zone")
	await _until(func() -> bool: return _boss.arrows.size() >= 2, 200)
	var died: Array[int] = [0]
	_boss.died.connect(func(_who: AshGardenKagari) -> void: died[0] += 1)
	_boss.receiver.apply_damage({"damage": _boss.tuning.max_health})
	await _frames(20)
	_check(_boss.is_dead() and died[0] == 1 and _boss.get_state_label() == "dead", "she dies once")
	_check(get_nodes_in_group(AshGardenArrow.GROUP).is_empty() and get_nodes_in_group(AshGardenStillZone.GROUP).is_empty() and _previews().is_empty(),
		"and takes her arrows, zone and lanes with her")
	_check(not _boss.perform(&"low_arc") and not bool(_boss.get_threat().threatening), "the dead order nothing")


## The still zone's way out stays inside the court, whichever way she faces.
func _way_out() -> void:
	var inside := true
	var said := ""
	for spec: Array in [[Vector2(-6.0, 9.0), Vector2(2.0, 9.0)], [Vector2(6.0, 9.0), Vector2(-2.0, 9.0)],
			[Vector2(-6.0, -9.0), Vector2(2.0, -9.0)], [Vector2(9.0, -4.0), Vector2(9.0, 4.0)], [Vector2(-9.0, 4.0), Vector2(-9.0, -4.0)]]:
		await _stage(6.0)
		_boss.global_position = _at(spec[0].x, spec[0].y)
		_room.place_player(_at(spec[1].x, spec[1].y))
		_boss.perform(&"still_zone")
		var zone := _boss.zone
		var exit_point: Vector3 = zone.global_position + zone.gap_direction * zone.def.radius_m - _room.center
		if absf(exit_point.x) > 12.0 or absf(exit_point.z) > 12.0:
			inside = false
			said = "%s for her at %s" % [str(exit_point), str(spec[0])]
	_check(inside, "the way out lies inside the court %s" % said)
	_boss.cancel_attack()


func _leftovers() -> int:
	var count := get_nodes_in_group(AshGardenArrow.GROUP).size() + get_nodes_in_group(AshGardenStillZone.GROUP).size() + _previews().size()
	for child in _room.get_children():
		if child is AshGardenLowArc and not child.is_queued_for_deletion():
			count += 1
	return count


## A retreat or a retry frees her in the middle of anything: nothing of hers stays behind.
func _freed_mid_attack() -> void:
	await _stage(6.0)
	for spec: Array in [[&"low_arc", 20], [&"held_arrows", 20], [&"held_arrows", 70], [&"still_zone", 90]]:
		var other: AshGardenKagari = _room.add_boss()
		other.auto_attack = false
		other.global_position = _at(-5.0, 4.0)
		other.perform(spec[0])
		await _frames(spec[1])
		var out := _leftovers()
		_room.enemies.erase(other)
		other.free()
		await _frames(1)
		_check(out > 0 and _leftovers() == 0, "freed during %s at tick %d: %d left of %d" % [spec[0], spec[1], _leftovers(), out])
	_room.boss = _boss
	# A zone removed directly (not through clear()) takes what it holds with it.
	var zone := AshGardenStillZone.spawn(_room, BOSS_ZONE, _at(3.0, 0.0))
	await _frames(int(BOSS_ZONE.warn_ticks) + 2)
	var arrow := AshGardenArrow.spawn(_room, _boss.tuning.arrow, _at(-4.0, 0.0) + Vector3.UP * 1.1, Vector3.RIGHT, _player)
	await _frames(20)
	_check(arrow.is_held(), "the arrow hangs on the rim")
	zone.free()
	await _frames(2)
	_check(_leftovers() == 0, "a zone freed while active leaves no arrow hanging")


## A phase controller chaining attacks from attack_finished cannot start one on the killing blow.
func _death_reentry() -> void:
	await _stage(3.0)
	var accepted: Array[bool] = []
	var chain := func(_attack: StringName) -> void: accepted.append(_boss.perform(&"low_arc"))
	_boss.attack_finished.connect(chain)
	_boss.perform(&"low_arc")
	await _frames(10)
	_boss.receiver.apply_damage({"damage": 9999.0})
	await _frames(20)
	_boss.attack_finished.disconnect(chain)
	_check(_boss.is_dead() and accepted == [false] and _leftovers() == 0 and not _boss.telegraph.visible,
		"the killing blow refuses the chained order %s, %d left" % [str(accepted), _leftovers()])
