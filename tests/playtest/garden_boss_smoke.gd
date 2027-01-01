extends SmokeBase
## Demon Kagari with the real Kane in the fountain court. Her look leaves the playable Kagari's materials alone; every
## attack has a walk, a dodge and a guard answer (Perfect Guard into Deflect for arrows, True Issen for the arc); every
## damage route stops at both gates; a gate or the end during any attack leaves nothing behind; pause and time_scale
## 0.25 keep the timing; left alone she rolls her turns from the phase's attacks, the same way for the same seed. Timing numbers are checked against the real
## Resources; the answer cases use copies with a shorter hang and zone so the run stays short.

const ROOM := preload("res://game/campaign/garden/boss/test_room.tscn")
const PLAYABLE := preload("res://game/characters/models/kagari_r34.tscn")
const BOSS_ZONE := preload("res://game/campaign/garden/rules/still_zone_boss.tres")
const BOW := preload("res://game/weapons/bow/bow_tuning.tres")
const State := AshGardenKagari.State

var _room: Node3D
var _player: Node3D
var _boss: AshGardenKagari
var _tuning: AshGardenKagariTuning
var _quick: AshGardenKagariTuning
## The burst switched off: the hop on its own.
var _calm: AshGardenKagariTuning
var _started: Array[StringName] = []
var _finished: Array[StringName] = []
var _fallen: Array = []
var _original: Dictionary = {}


func _run() -> void:
	PlaytestSession.fixed_seed = 27 # the turns she takes on her own run on one fixed set of rolls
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
	_boss.subdued.connect(func(who: AshGardenKagari) -> void: _fallen.append(who))
	input_target = _player
	# The exact timings below are read with her dice held still; _rhythm_checks rolls them.
	_tuning = _boss.tuning.duplicate()
	_tuning.gap_jitter_ticks = 0
	_tuning.windup_jitter_ticks = 0
	_tuning.delay_chance = 0.0
	_tuning.return_chance = 1.0
	_tuning.shuffle_release = false
	var real: AshGardenKagariTuning = _boss.tuning
	_boss.tuning = _tuning
	_quick = _tuning.duplicate()
	_quick.arrow = _tuning.arrow.duplicate()
	_quick.arrow.hang_ticks = 12.0
	_quick.zone = _tuning.zone.duplicate()
	_quick.zone.active_ticks = 45.0
	_calm = _tuning.duplicate()
	_calm.burst_enabled = false
	await _frames(12)
	await _look()
	_numbers()
	await _sweep()
	await _sweep_answers()
	await _true_issen()
	await _return_sweep()
	await _hop()
	await _hop_room()
	await _hop_cut_short()
	await _burst()
	await _burst_answers()
	await _burst_cut_short()
	await _volley()
	await _volley_answers()
	await _deflect()
	await _still_zone()
	await _zone_answers()
	await _way_out()
	await _routes()
	await _gate_during_attacks()
	await _gate_timing()
	await _choosing()
	await _entry()
	await _freed_mid_attack()
	await _defeat()
	await _rhythm_checks(real)
	_check(Engine.time_scale == 1.0, "nothing here leaves time_scale changed")
	_finish("GARDEN_BOSS")


## Albedo of every surface material in the shared R34 model, read before any boss exists.
func _source_colours() -> Dictionary:
	var out := {}
	KagariR34Model.preload_assets()
	var model := KagariR34Model._scene.instantiate()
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
	await _frames(2)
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


## The plan's table, as the Resources hold it.
func _numbers() -> void:
	var arc := _tuning.low_arc
	_check([arc.warn_ticks, arc.inner_radius_m, arc.outer_radius_m, arc.angle_degrees, arc.damage] == [48.0, 1.4, 4.8, 150.0, 16.0],
		"arc: 48 ticks, 1.4-4.8 m, 150 degrees, 16")
	_check([_tuning.arc_recovery_ticks, _tuning.return_warn_ticks, _tuning.return_recovery_ticks] == [45.0, 30.0, 56.0], "arc openings 45 / return 30 then 56")
	_check([_tuning.volley_draw_ticks, _tuning.arrow.hang_ticks, _tuning.volley_release_interval_ticks, _tuning.volley_recovery_ticks,
		_tuning.arrow.range_m, _tuning.arrow.damage] == [54.0, 60.0, 18.0, 50.0, 12.0, 12.0], "arrows: draw 54, hang 60, every 18, open 50, 12 m, 12")
	_check([_tuning.zone.warn_ticks, _tuning.zone_recovery_ticks, _tuning.zone_lane_offsets_m.size()] == [48.0, 68.0, 5], "zone: 48, open 68, five arrows")
	_check(_tuning.max_health == 750.0 and Array(_tuning.gate_health) == [500.0, 250.0] and _tuning.gate_ticks == 75.0, "750 health, gates 500 and 250, 75 ticks")


# ---- the dice ----------------------------------------------------------------

## Fourteen turns of one seeded last phase: what she chose, how long it hung, whether it came back, its gap.
func _boss_script(seed_value: int, real: AshGardenKagariTuning) -> Array:
	await _stage(6.0, real)
	PlaytestSession.fixed_seed = seed_value
	_boss.auto_attack = false
	_open_phase(3)
	var rolls: Array = []
	for i in 14:
		var chosen := _boss._roll_next()
		_boss._planned = &""
		_boss.perform(chosen)
		var hang := 0.0
		if chosen == &"low_arc":
			hang = _boss.arc.warn_ticks
		elif chosen == &"held_arrows":
			hang = _boss._draw_ticks
		rolls.append([chosen, hang, chosen == &"low_arc" and _boss._returning, _boss._gap_roll, _boss._release_order() if chosen == &"held_arrows" else []])
		_boss.cancel_attack()
		await _frames(2)
	PlaytestSession.fixed_seed = -1
	return rolls


func _rhythm_checks(real: AshGardenKagariTuning) -> void:
	var first := await _boss_script(27, real)
	_check(first == await _boss_script(27, real), "the same seed replays her choices and timing")
	_check(first != await _boss_script(28, real), "another seed fights differently")
	var chosen := {}
	var hung := {}
	var returns := {}
	var orders := {}
	var shortest := INF
	for seed_value in 6:
		var rolls := await _boss_script(seed_value, real)
		for i in rolls.size():
			var roll: Array = rolls[i]
			chosen[roll[0]] = true
			if roll[0] == &"low_arc":
				hung[roll[1] >= real.low_arc.warn_ticks + real.delay_min_ticks] = true
				shortest = minf(shortest, roll[1])
				if rolls.slice(0, i).any(func(r: Array) -> bool: return r[0] == &"low_arc"):
					returns[roll[2]] = true
			elif roll[0] == &"held_arrows":
				orders[str(roll[4])] = true
	_check(chosen.size() == 3, "the last phase draws on all three attacks")
	_check(hung.size() == 2, "some sweeps hang before they fall, some do not")
	_check(returns.size() == 2, "the return sweep only sometimes comes")
	_check(orders.size() > 1, "the hung arrows do not always leave left to right")
	_check(shortest >= 21.0 and real.return_warn_ticks >= 21.0 and real.burst.warn_ticks >= 21.0, "no warning under 0.35 s")
	_check(real.damage_multiplier == 1.15, "she hits 15% harder")


# ---- staging -----------------------------------------------------------------

## A spot on the court floor, measured from its middle.
func _at(x: float, z: float) -> Vector3:
	return _room.center + Vector3(x, 0.0, z)


func _hurt() -> AshGardenKagariReceiver:
	return _boss.receiver as AshGardenKagariReceiver


## Her fight reset, Kane `distance` in front of her, nothing of hers left out.
func _stage(distance: float, tuning: AshGardenKagariTuning = null, facing := Vector3.LEFT) -> void:
	_release()
	_boss.reset_fight()
	_boss.tuning = tuning if tuning != null else _tuning
	_boss.global_position = _at(-5.0, 0.0)
	_boss.rotation.y = AshGardenShape.yaw_of(Vector3.RIGHT)
	_player.reset_player()
	_room.place_player(_at(-5.0 + distance, 0.0), facing)
	_room.camera_rig.reset_pose()
	await _frames(8)
	_room.place_player(_at(-5.0 + distance, 0.0), facing)
	await _frames(1)
	_started.clear()
	_finished.clear()


func _release() -> void:
	for code: int in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_L]:
		_key(code, false)


## Holds WASD toward a world direction, as the camera reads it; ZERO lets go.
func _steer(world: Vector3) -> void:
	var dir := world.normalized()
	var x := dir.dot(_player.camera_right)
	var y := dir.dot(_player.camera_back)
	_key(KEY_D, x > 0.38)
	_key(KEY_A, x < -0.38)
	_key(KEY_S, y > 0.38)
	_key(KEY_W, y < -0.38)


## Walks with the player's own controls until `done` or `limit` frames.
func _walk(direction: Vector3, done: Callable, limit := 90) -> void:
	for i in limit:
		if done.call():
			break
		_steer(direction)
		await physics_frame
	_steer(Vector3.ZERO)


func _from_boss() -> float:
	var at: Vector3 = _player.motor.global_position - _boss.global_position
	return Vector2(at.x, at.z).length()


func _until(condition: Callable, limit := 600) -> int:
	var frames := 0
	while not condition.call() and frames < limit:
		await physics_frame
		frames += 1
	return frames


func _struck(arc: AshGardenLowArc, limit := 90) -> void:
	await _until(func() -> bool: return not is_instance_valid(arc) or arc.phase != AshGardenLowArc.Phase.WARN, limit)


## Frames until the sweep is this close to striking.
func _near_strike(arc: AshGardenLowArc, ticks: float) -> void:
	await _until(func() -> bool: return arc.warn_ticks - arc.age_ticks <= ticks, 90)


## The arrow is flying and about to reach Kane.
func _close_in(arrow: AshGardenArrow) -> bool:
	return arrow.state == AshGardenArrow.State.FLYING and AshGardenShape.flat(arrow.global_position - _player.motor.global_position).length() < 1.5


## Arrows, zones and sweeps still pending or expiring.
func _leftovers() -> int:
	var count := get_nodes_in_group(AshGardenArrow.GROUP).size() + get_nodes_in_group(AshGardenStillZone.GROUP).size()
	for child in _room.get_children():
		if child is AshGardenLowArc and not child.is_queued_for_deletion() and child.phase != AshGardenLowArc.Phase.DONE:
			count += 1
	return count


# ---- the low arc -------------------------------------------------------------

func _sweep() -> void:
	await _stage(3.0)
	var health: float = _player.health
	_check(_boss.perform(&"low_arc") and not _boss.perform(&"held_arrows"), "she takes one order at a time")
	var arc := _boss.arc
	var facing := arc.facing
	_check(arc.warn_ticks == 48.0 and arc.def == _tuning.low_arc, "her sweep warns 48 ticks")
	await _frames(10)
	_check(_boss.get_node_or_null("Telegraph") == null and bool(_boss.get_threat().threatening) and not bool(_boss.get_threat().in_cue), "warned, not yet in the cue")
	var wake: SwordTrail = _boss.body.get_node("WhipWake")
	_check(wake._tip == _boss.body.get_node("Whip/TrailTip") and not wake.is_trail_visible(),
		"the wake follows the solved whip tip and stays off during the windup")
	_room.place_player(_at(-2.0, 1.5))
	await _frames(2)
	_check(arc.facing == facing and AshGardenShape.flat_dir(-_boss.global_basis.z).dot(facing) > 0.999, "the swing does not follow Kane")
	_room.place_player(_at(-2.0, 0.0), Vector3.LEFT)
	await _struck(arc)
	_check(arc.outcome == "hit" and is_equal_approx(health - _player.health, 18.4), "standing in it costs 18.4 (%s)" % arc.outcome)
	var release_seen: Array[bool] = [false]
	var recovery: int = await _until(func() -> bool:
		release_seen[0] = release_seen[0] or wake.is_trail_visible() and wake.mesh.get_surface_count() > 0
		return _boss.state == State.IDLE, 200)
	_check(absi(recovery - 45) <= 2 and _finished == [&"low_arc"] and _leftovers() == 0, "one sweep the first time, open 45 ticks (%d)" % recovery)
	_check(release_seen[0] and not wake.is_trail_visible(), "the release draws a ribbon and it clears before the next attack")


func _sweep_answers() -> void:
	# Walk out past the rim, then walk in under the whip.
	for spec: Array in [["out", 3.0, Vector3.RIGHT], ["in", 2.6, Vector3.LEFT]]:
		await _stage(spec[1])
		var health: float = _player.health
		_boss.perform(&"low_arc")
		var arc := _boss.arc
		await _frames(18)  # reaction
		var far: bool = spec[0] == "out"
		await _walk(spec[2], func() -> bool: return _from_boss() > 5.1 if far else _from_boss() < 1.1, 30)
		await _struck(arc)
		_check(arc.outcome == "miss" and _player.health == health, "walking %s answers the sweep (%s, %.1f m)" % [spec[0], arc.outcome, _from_boss()])
	# A dodge from outside Issen reach, and a guard.
	await _stage(4.2)
	var health: float = _player.health
	_boss.perform(&"low_arc")
	var arc := _boss.arc
	await _near_strike(arc, 7.0)
	_steer(Vector3.LEFT)
	_tap(KEY_F)
	await _struck(arc)
	_steer(Vector3.ZERO)
	_check(arc.outcome == "dodge" and _player.health == health, "a dodge passes through it (%s)" % arc.outcome)
	await _stage(3.0)
	health = _player.health
	_boss.perform(&"low_arc")
	arc = _boss.arc
	await _frames(20)
	_key(KEY_L, true)
	await _struck(arc)
	_key(KEY_L, false)
	_check(arc.outcome == "guard" and _player.health >= health - 18.4 * 0.5, "guard blocks it (%s)" % arc.outcome)


func _true_issen() -> void:
	await _stage(2.8)
	var health: float = _player.health
	_boss.perform(&"low_arc")
	var arc := _boss.arc
	await _until(func() -> bool: return bool(_boss.get_threat().in_cue), 80)
	await _frames(2)
	_tap(KEY_F)
	await _frames(30)
	_check(_boss.receiver.health < _tuning.max_health, "True Issen within 3.5 m reaches her")
	_check(_player.health == health and (not is_instance_valid(arc) or arc.outcome != "hit"), "and the sweep never lands")


func _return_sweep() -> void:
	# The second sweep comes back, aimed afresh, after 30 ticks, and she is then open for 75.
	await _stage(2.8)
	_boss.perform(&"low_arc")
	await _until(func() -> bool: return _boss.state == State.IDLE, 200)
	_player.reset_player()
	_room.place_player(_at(-2.2, 0.0), Vector3.LEFT)
	await _frames(2)
	_boss.perform(&"low_arc")
	var first := _boss.arc
	await _near_strike(first, 3.0)
	_room.place_player(_at(-5.0, 3.0), Vector3.FORWARD)
	await _struck(first)
	var second := _boss.arc
	var mark := second.get_node_or_null("ReturnMark") as Node3D
	_check(first.get_node_or_null("ReturnMark") == null and mark == null, "neither sweep renders direction markers")
	_check(second != first and second.warn_ticks == 30.0 and second.facing.dot(Vector3.BACK) > 0.95 and _boss.state == State.WINDUP,
		"the second sweep returns at Kane with 30 ticks (%.0f, %s)" % [second.warn_ticks, str(second.facing)])
	await _struck(second)
	var opening: int = await _until(func() -> bool: return _boss.state == State.IDLE, 200)
	_check(absi(opening - 56) <= 2, "open 56 ticks after the return (%d)" % opening)
	# Walk: under the whip, both miss. Dodge: each one. Guard: each one.
	await _stage(2.6)
	_boss._arcs = 1
	var health: float = _player.health
	_boss.perform(&"low_arc")
	first = _boss.arc
	await _frames(18)
	await _walk(Vector3.LEFT, func() -> bool: return _from_boss() < 1.0, 30)
	await _struck(first)
	var opened := first.outcome
	await _frames(1)
	second = _boss.arc
	await _struck(second)
	_check(opened == "miss" and second.outcome == "miss" and _player.health == health, "staying inside answers both (%s, %s)" % [opened, second.outcome])
	await _stage(4.4)
	_boss._arcs = 1
	health = _player.health
	_boss.perform(&"low_arc")
	var outcomes: Array[String] = []
	for i in 2:
		var arc := _boss.arc
		# The second is pressed just before the True Issen cue opens, so it stays a plain dodge.
		await _near_strike(arc, 7.0 if i == 0 else 13.5)
		_steer(Vector3.LEFT if i == 0 else Vector3.RIGHT)
		_tap(KEY_F)
		await _struck(arc)
		_steer(Vector3.ZERO)
		outcomes.append(arc.outcome)
		await _frames(1)
	_check(outcomes == ["dodge", "dodge"] and _player.health == health, "each sweep can be dodged %s" % str(outcomes))
	await _stage(3.0)
	_boss._arcs = 1
	health = _player.health
	_boss.perform(&"low_arc")
	_key(KEY_L, true)
	first = _boss.arc
	await _struck(first)
	opened = first.outcome
	await _frames(1)
	second = _boss.arc
	await _struck(second)
	_key(KEY_L, false)
	_check(opened.ends_with("guard") and second.outcome.ends_with("guard") and _player.health > health - 18.4, "each can be guarded (%s, %s)" % [opened, second.outcome])


# ---- the hop out of point blank ----------------------------------------------

func _lift() -> float:
	return (_boss.get_node("Body") as Node3D).position.y


func _flat_gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _hop() -> void:
	await _stage(1.6)
	_boss.perform(&"low_arc")
	_check(_boss.state == State.WINDUP, "with Kane outside the inner radius she does not hop")
	await _stage(0.8, _calm)
	var kane: Vector3 = _player.motor.global_position
	var health: float = _player.health
	var accepted := _boss.perform(&"low_arc")
	_check(accepted and _boss.get_state_label() == "hop:low_arc" and _boss.arc == null, "with the burst switched off she only hops (%s)" % _boss.get_state_label())
	await _frames(8)
	var held := _boss.global_position
	var up := _lift()
	paused = true
	await _frames(20)
	paused = false
	_check(up > 0.4 and _boss.global_position == held and _lift() == up, "pause holds the hop in the air (%.2f m up)" % up)
	_boss.receiver.apply_damage({"damage": 20.0})
	await _frames(1)
	_check(_boss.receiver.health == _tuning.max_health - 20.0 and _boss.state == State.HOP, "she can be hit on the way and does not stop")
	var rest: int = await _until(func() -> bool: return _boss.state != State.HOP, 60)
	var away := _flat_gap(_boss.global_position, kane)
	_check(absi(9 + rest - 20) <= 2 and _boss.state == State.WINDUP and is_instance_valid(_boss.arc) and _lift() == 0.0 and away > 2.7 and away < 3.3,
		"20 ticks later she is %.1f m off and winding up (%d)" % [away, 9 + rest])
	_check(_player.health == health, "the hop harms nobody")
	# The warning's answer is still there: a late reaction, then in.
	var arc := _boss.arc
	await _frames(21)
	await _walk(AshGardenShape.flat_dir(_boss.global_position - _player.motor.global_position), func() -> bool: return _from_boss() < 1.1, 30)
	await _struck(arc)
	_check(arc.outcome == "miss" and _player.health == health, "stepping inside after the warning still answers it (%s, %.1f m)" % [arc.outcome, _from_boss()])
	# Followed to point blank mid-hop, she attacks anyway: one hop for each attack. Slow motion stretches it.
	await _stage(0.8, _calm)
	Engine.time_scale = 0.25
	_boss.perform(&"held_arrows")
	await _frames(20)
	_room.place_player(_boss._hop_to + Vector3(0.6, 0.0, 0.0), Vector3.LEFT)
	rest = await _until(func() -> bool: return _boss.state != State.HOP, 200)
	Engine.time_scale = 1.0
	_check(absi(20 + rest - 80) <= 4, "at time_scale 0.25 the hop takes four times the frames (%d)" % (20 + rest))
	_check(_boss.state == State.WINDUP and _boss._lanes.size() == 3 and _started == [&"held_arrows"],
		"and then draws where it landed, without hopping again (%s)" % _boss.get_state_label())


## Check an independent physical floor and the actual body-sized occupancy; a slot over the petal void or in a
## prop is not a legal crowding start. Kane and Kagari have different radii; test both, rather than the old square.
func _court_clear(space: PhysicsDirectSpaceState3D, at: Vector3, radius: float) -> bool:
	var excludes: Array[RID] = [_player.motor.get_rid()]
	for offset: Vector3 in [Vector3.ZERO, Vector3.LEFT * radius, Vector3.RIGHT * radius,
		Vector3.FORWARD * radius, Vector3.BACK * radius]:
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + offset + Vector3.UP * 0.45,
			at + offset + Vector3.DOWN * 0.5, 1, excludes))
		if floor_hit.is_empty() or absf(floor_hit.position.y - _room.center.y) > 0.03 or floor_hit.normal.y < 0.99:
			return false
	var body := CylinderShape3D.new()
	body.radius = radius
	body.height = 1.75
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	# Just off the flat floor; do not mistake the floor itself for an obstacle.
	query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.92)
	query.collision_mask = _player.motor.collision_mask
	query.exclude = excludes
	return space.intersect_shape(query, 1).is_empty()


## From anywhere on the actual court, whichever side Kane crowds her: her 3 m landing and the whole hop must be
## supported and unobstructed. The dense rim rows include the pinches and widest petals, not just the flat core.
func _hop_room() -> void:
	_release()
	_boss.reset_fight()
	var space := _boss.get_world_3d().direct_space_state
	var tried := 0
	var edge_pairs := 0
	var heading_counts: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
	var rim_examples: Dictionary[int, Vector2] = {}
	var wrong: Array[String] = []
	var spots: Array[Vector2] = []
	var rows: Array[float] = [-11.3, 11.3]
	for i: int in range(-11, 12):
		rows.append(float(i))
	for z: float in rows:
		var sec: Vector3 = _room.layout.section("FountainCourt", _room.center.z + z)
		for x: float in [-8.0, -4.0, 0.0, 4.0, 8.0, sec.x + 0.65, sec.x + 1.2, sec.y - 1.2, sec.y - 0.65]:
			spots.append(Vector2(x, z))
	# These radii come from Kane's capsule, and the boss's collision-clear hop width respectively.
	var kane_radius: float = (_player.motor.get_node("CollisionShape3D").shape as CapsuleShape3D).radius
	var hop_radius: float = AshGardenKagari.HOP_HALF_WIDTH_M
	for spot: Vector2 in spots:
		var her := _at(spot.x, spot.y)
		if not _court_clear(space, her, hop_radius):
			continue
		var sec: Vector3 = _room.layout.section("FountainCourt", her.z)
		for turn: int in 8:
			var kane := her + Vector3.RIGHT.rotated(Vector3.UP, TAU * turn / 8.0) * 0.9
			if not _court_clear(space, kane, kane_radius):
				continue
			_boss.global_position = her
			var land := _boss._hop_spot(kane)
			tried += 1
			heading_counts[turn] += 1
			if minf(her.x - sec.x, sec.y - her.x) <= 0.7:
				edge_pairs += 1
			var reach := _tuning.arena_half_m - _tuning.hop_wall_margin_m
			var good := land.is_finite() and absf(_flat_gap(land, kane) - 3.0) < 0.05 and _flat_gap(land, her) > 1.0 \
				and absf(land.x - _room.center.x) <= reach + 0.01 and absf(land.z - _room.center.z) <= reach + 0.01
			if good:
				for step: int in range(1, 1 + ceili(_flat_gap(her, land) / 0.2)):
					var share := minf(1.0, step * 0.2 / _flat_gap(her, land))
					if not _court_clear(space, her.lerp(land, share), hop_radius):
						good = false
						break
			if not good:
				wrong.append("%s/%d -> %s" % [str(spot), turn * 45, str(land - _room.center)])
			elif minf(her.x - sec.x, sec.y - her.x) <= 0.7 and not rim_examples.has(turn):
				rim_examples[turn] = spot
	var coverage := "%d physical crowded pairs, headings %s, rim %d" % [tried, str(heading_counts), edge_pairs]
	print("GARDEN_HOP ", coverage)
	_check(tried > 250 and heading_counts.min() >= 20 and edge_pairs >= 40 and rim_examples.size() == 8, coverage)
	_check(wrong.is_empty(), "%d crowded starts, all land on floor with a clear hop (%d failures: %s)" %
		[tried, wrong.size(), str(wrong.slice(0, 8))])
	# A wall right behind her: she goes another way.
	_boss.global_position = _at(0.0, 0.0)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.3, 3.0, 3.0)
	shape.shape = box
	wall.add_child(shape)
	_room.add_child(wall)
	wall.global_position = _at(-1.2, 0.0) + Vector3.UP * 1.5
	wall.force_update_transform()
	PhysicsServer3D.body_set_state(wall.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, wall.global_transform)
	var round := _boss._hop_spot(_at(0.9, 0.0))
	_check(round.is_finite() and round.x - _room.center.x > -0.7, "a wall behind her turns the hop aside (%s)" % str(round - _room.center))
	wall.free()

	# The real actor hops, rather than only asking its planner. One tight rim case for each heading.
	for turn: int in rim_examples:
		var spot: Vector2 = rim_examples[turn]
		var her := _at(spot.x, spot.y)
		var kane := her + Vector3.RIGHT.rotated(Vector3.UP, TAU * turn / 8.0) * 0.9
		_boss.reset_fight()
		_boss.tuning = _calm
		_boss.global_position = her
		_player.reset_player()
		_room.place_player(kane)
		await _frames(6)
		var feet: Vector3 = _player.motor.global_position - Vector3.UP * AshPlayerAerial.STAND_HEIGHT
		_check(_player.motor.is_on_floor() and feet.distance_to(kane) < 0.08 and _court_clear(space, feet, kane_radius),
			"real rim stance is grounded and clear (%d degrees)" % (turn * 45))
		var health: float = _player.health
		var expected := _boss._hop_spot(feet)
		var accepted := _boss.perform(&"low_arc")
		var clear := true
		var ticks := 0
		while _boss.state == State.HOP and ticks < 30:
			clear = clear and _court_clear(space, _boss.global_position, hop_radius) and _player.motor.is_on_floor()
			await physics_frame
			ticks += 1
		_check(accepted and absi(ticks - 20) <= 2 and clear and expected.is_finite() and _boss.state == State.WINDUP
			and _boss.global_position.distance_to(expected) < 0.03 and _court_clear(space, _boss.global_position, hop_radius)
			and _player.health == health, "real rim hop completes clear and grounded (%d degrees, %d ticks)" % [turn * 45, ticks])
	_boss.reset_fight()


## A gate, the end and a retry in mid-air: down on the floor, nothing started, nothing left.
func _hop_cut_short() -> void:
	for spec: Array in [["gate", 1], ["defeat", 3], ["retry", 1]]:
		await _stage(0.8, _calm)
		if spec[1] == 3:
			_open_phase(3)
		_boss.perform(&"low_arc")
		await _frames(8)
		var mid := _boss.state == State.HOP and _lift() > 0.4
		if spec[0] == "retry":
			_boss.reset_fight()
		else:
			_boss.receiver.apply_damage({"damage": 9999.0})
		await _frames(1)
		var at := _boss.global_position
		var want: int = {"gate": State.GATE, "defeat": State.SUBDUED, "retry": State.IDLE}[spec[0]]
		var down := _lift() == 0.0
		await _frames(30)
		_check(mid and down and _boss.state == want and _boss.arc == null and _leftovers() == 0 and (spec[0] == "gate" or _boss.global_position == at),
			"%s mid-hop: on the floor, no sweep follows (%s)" % [spec[0], _boss.get_state_label()])
	_check(_boss.presence._puffs.is_empty(), "the hop's dust does not stay")


# ---- the point-blank burst ---------------------------------------------------

## Kane 0.8 m from her and an attack just picked.
func _crowd(attack: StringName = &"low_arc") -> AshGardenLowArc:
	await _stage(0.8)
	_boss.perform(attack)
	return _boss.burst


func _burst() -> void:
	var def := _tuning.burst
	_check(_tuning.burst_enabled and [def.inner_radius_m, def.outer_radius_m, def.angle_degrees, def.damage, def.warn_ticks, def.clear_height_m]
		== [0.0, 2.0, 360.0, 16.0, 48.0, _tuning.low_arc.clear_height_m], "burst: a 2 m disc, 16 damage, 48 ticks, the arc's jump height")
	var disc: AshGardenLowArc = await _crowd(&"held_arrows")
	var health: float = _player.health
	_check(_boss.get_state_label() == "burst:held_arrows" and disc != null and _boss.arc == null and disc.contains(_boss.global_position - _boss.global_basis.z * -1.8),
		"at point blank she bursts first, all round (%s)" % _boss.get_state_label())
	await _frames(12)
	var age := disc.age_ticks
	paused = true
	await _frames(20)
	paused = false
	_boss.receiver.request_feedback(0.5)
	await _frames(10)
	_check(disc.age_ticks <= age + 1.0 and _player.health == health, "pause and her hitstop hold the warning (%.0f, %.0f)" % [age, disc.age_ticks])
	await _struck(disc, 120)
	_check(disc.outcome == "hit" and is_equal_approx(_player.health, health - 18.4), "standing still is hit for 18.4 (%s)" % disc.outcome)
	await _until(func() -> bool: return _boss.state != State.BURST, 5)
	_check(_boss.state == State.HOP, "then she hops (%s)" % _boss.get_state_label())
	_room.place_player(_boss._hop_to + Vector3(0.6, 0.0, 0.0), Vector3.LEFT)
	await _until(func() -> bool: return _boss.state != State.HOP, 60)
	_check(_boss.state == State.WINDUP and _started == [&"held_arrows"],
		"followed, she attacks without a second burst (%s)" % _boss.get_state_label())
	# The whole detour, and the same in slow motion.
	await _crowd()
	var frames: int = await _until(func() -> bool: return _boss.state == State.WINDUP, 120)
	_check(frames >= 66 and frames <= 70, "burst and hop cost %d ticks" % frames)
	await _stage(0.8)
	Engine.time_scale = 0.25
	_boss.perform(&"low_arc")
	disc = _boss.burst
	frames = await _until(func() -> bool: return not is_instance_valid(disc) or disc.phase != AshGardenLowArc.Phase.WARN, 250)
	Engine.time_scale = 1.0
	_check(absi(frames - 192) <= 4, "at time_scale 0.25 the warning takes four times the frames (%d)" % frames)


## Picks the burst, does `act` after `after` frames and returns [its outcome, the health Kane lost].
func _against_burst(after: int, act: Callable) -> Array:
	var disc: AshGardenLowArc = await _crowd()
	var health: float = _player.health
	await _frames(after)
	act.call()
	await _struck(disc)
	_release()
	return [disc.outcome, health - _player.health]


func _burst_answers() -> void:
	# A late reaction (350 ms) walks out, dodges out or raises the guard.
	var out: Array = await _against_burst(21, func() -> void: _steer(Vector3.RIGHT))
	_check(out == ["miss", 0.0], "walking out at 350 ms answers it %s, %.1f m" % [str(out), _from_boss()])
	out = await _against_burst(21, func() -> void:
		_steer(Vector3.RIGHT)
		_tap(KEY_F))
	_check(out[0] != "hit" and out[1] == 0.0, "a dodge answers it %s" % str(out))
	out = await _against_burst(15, func() -> void: _key(KEY_L, true))
	_check(out[0] == "guard" and out[1] < 18.4, "a held guard blocks it %s" % str(out))
	out = await _against_burst(42, func() -> void: _key(KEY_L, true))
	_check(out == ["perfect_guard", 0.0], "a late guard is a Perfect Guard %s" % str(out))
	out = await _against_burst(36, func() -> void: _tap(KEY_SPACE))
	_check(out == ["jump", 0.0], "a jump clears it as it clears the arc %s" % str(out))
	# True Issen: the burst and the attack behind it are cut, and she is open.
	var disc: AshGardenLowArc = await _crowd()
	var health: float = _player.health
	await _until(func() -> bool: return bool(_boss.get_threat().in_cue), 60)
	await _frames(2)
	_tap(KEY_F)
	await _until(func() -> bool: return _boss.state == State.RECOVERY, 300)
	_check(_boss.receiver.health < _tuning.max_health and _player.health == health and _boss.state == State.RECOVERY
		and _boss.arc == null and _lift() == 0.0, "True Issen reaches her and leaves her open (%s)" % _boss.get_state_label())
	await _until(func() -> bool: return _boss.state == State.IDLE, 300)
	await _frames(14)  # the spent disc fades
	_check(_boss.state == State.IDLE and _leftovers() == 0 and _player.health == health, "and the attack behind it never comes")


func _burst_cut_short() -> void:
	# A Deflect Issen earned on an arrow still in the air can land during the burst: the volley goes, as at any time.
	await _stage(6.0)
	_boss.perform(&"held_arrows")
	await _until(func() -> bool: return _boss.state == State.RECOVERY, 120)
	await _until(func() -> bool: return _boss.state == State.IDLE, 120)
	_room.place_player(_boss.global_position + Vector3(0.8, 0.0, 0.0), Vector3.LEFT)
	_boss.perform(&"low_arc")
	await _frames(2)
	var out := not _boss.arrows.is_empty()
	_boss.receive_issen("deflect", {"damage": 1.0})
	await _frames(2)
	_check(out and _boss.arrows.is_empty() and _boss.state == State.RECOVERY, "a Deflect mid-burst still clears the volley (%s, %d)" % [_boss.get_state_label(), _boss.arrows.size()])
	for spec: Array in [["gate", State.GATE], ["defeat", State.SUBDUED], ["retry", State.IDLE], ["removal", State.IDLE]]:
		await _stage(0.8)
		if spec[0] == "defeat":
			_open_phase(3)
		var health: float = _player.health
		_boss.perform(&"low_arc")
		await _frames(20)
		var mid := _boss.state == State.BURST
		if spec[0] == "retry":
			_boss.reset_fight()
		elif spec[0] == "removal":
			_retarget(false)
			_room.remove_child(_boss)
		else:
			_boss.receiver.apply_damage({"damage": 9999.0})
		await _frames(40)
		_check(mid and _boss.state == spec[1] and _leftovers() == 0 and _player.health == health,
			"%s mid-burst: nothing strikes, nothing left (%s, %d)" % [spec[0], _boss.get_state_label(), _leftovers()])
		if spec[0] == "removal":
			_room.add_child(_boss)
			_retarget(true)


# ---- the held arrows ---------------------------------------------------------

func _volley() -> void:
	await _stage(6.0)
	var health: float = _player.health
	_boss.perform(&"held_arrows")
	await _frames(2)
	var lanes: Array = _boss._lanes.duplicate(true)
	_check(lanes.size() == 3 and _boss.arrows.is_empty() and get_nodes_in_group(&"garden_lane_previews").is_empty(),
		"the bow locks three headings without projecting them onto the floor")
	var draw: int = await _until(func() -> bool: return _boss.arrows.size() == 3, 120)
	_check(absi(draw + 2 - 54) <= 2, "she draws for 54 ticks (%d)" % (draw + 2))
	var shots := _boss.arrows.duplicate()
	var matching := 0
	for i in shots.size():
		if (shots[i] as AshGardenArrow).direction.dot(lanes[i][1]) > 0.9999:
			matching += 1
	_check(matching == 3 and shots.all(func(a: AshGardenArrow) -> bool: return a.is_held()), "they hang along the locked headings")
	var apart := INF
	for i in 2:
		apart = minf(apart, (shots[i] as AshGardenArrow).global_position.distance_to((shots[i + 1] as AshGardenArrow).global_position))
	_check(apart > 0.9, "the hung arrows are clearly apart (%.2f m)" % apart)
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
	_check(outcomes[1] == "hit" and is_equal_approx(health - _player.health, 13.8), "standing on the middle lane costs 13.8 %s" % str(outcomes))


func _volley_answers() -> void:
	# Walk between the lanes while they hang.
	await _stage(6.0, _quick)
	var health: float = _player.health
	_boss.perform(&"held_arrows")
	await _frames(18)  # reaction
	await _walk(Vector3.FORWARD, func() -> bool: return absf(_player.motor.global_position.z - _room.center.z) > 1.05, 40)
	await _until(func() -> bool: return _boss.arrows.size() == 3, 80)
	await _until(func() -> bool: return _boss.is_free(), 200)
	_check(_player.health == health, "a step between the lanes answers the volley")
	# Dodge along the middle lane, through its arrow.
	await _stage(6.0, _quick)
	health = _player.health
	_boss.perform(&"held_arrows")
	await _until(func() -> bool: return _boss.arrows.size() == 3, 120)
	var middle := _boss.arrows[1]
	await _until(_close_in.bind(middle), 90)
	_steer(Vector3.LEFT)
	_tap(KEY_F)
	await _frames(8)
	_steer(Vector3.ZERO)
	_check(is_instance_valid(middle) and middle.slipped and _player.health == health, "a dodge lets the arrow through")


func _deflect() -> void:
	await _stage(5.0, _quick)
	var health: float = _player.health
	_boss.perform(&"held_arrows")
	await _until(func() -> bool: return _boss.arrows.size() == 3, 120)
	var middle := _boss.arrows[1]
	var last := _boss.arrows[2]
	var result: Array[String] = [""]
	middle.resolved.connect(func(outcome: String) -> void: result[0] = outcome)
	await _until(func() -> bool: return middle.state == AshGardenArrow.State.FLYING and middle.travelled_m > 2.0, 200)
	_key(KEY_L, true)
	await _until(func() -> bool: return result[0] != "", 30)
	_check(result[0] == "perfect_guard" and is_instance_valid(last) and last.is_held(), "a late guard is perfect, one arrow still hanging (%s)" % result[0])
	_key(KEY_L, false)
	await _frames(2)
	_tap(KEY_J)
	await _frames(30)
	_check(_boss.receiver.health < _tuning.max_health, "Deflect Issen reaches her")
	_check(_boss.arrows.is_empty() and get_nodes_in_group(AshGardenArrow.GROUP).is_empty(), "one Deflect clears the whole volley")
	_check(_player.health == health, "and costs Kane nothing")
	# A held guard (not perfect) also answers it.
	await _stage(6.0, _quick)
	health = _player.health
	_boss.perform(&"held_arrows")
	await _until(func() -> bool: return _boss.arrows.size() == 3, 120)
	middle = _boss.arrows[1]
	var seen: Array[String] = [""]
	middle.resolved.connect(func(outcome: String) -> void: seen[0] = outcome)
	_key(KEY_L, true)
	await _until(func() -> bool: return seen[0] != "", 90)
	_key(KEY_L, false)
	_check(seen[0] == "guard" and _player.health > health - 6.0, "a held guard blocks the arrow (%s)" % seen[0])


# ---- the still zone ----------------------------------------------------------

func _still_zone() -> void:
	await _stage(6.0)
	var health: float = _player.health
	_boss.perform(&"still_zone")
	await _frames(2)
	var zone := _boss.zone
	var centre := zone.global_position
	var from_boss := Vector2(centre.x - _boss.global_position.x, centre.z - _boss.global_position.z).length()
	_check(zone.def == BOSS_ZONE and zone.contains(_player.motor.global_position), "the circle opens over Kane")
	_check(from_boss >= BOSS_ZONE.radius_m + _tuning.zone_clearance_m - 0.01, "she stays outside it (%.2f m)" % from_boss)
	_check(not _boss.perform(&"still_zone") and get_nodes_in_group(AshGardenStillZone.GROUP).size() == 1, "one still zone at a time")
	_check(_boss._lanes.size() == 5 and zone.get_child_count() == 0, "the zone aims five arrows without drawing a field")
	var segments: Array = []
	for lane: Array in _boss._lanes:
		var start := AshGardenShape.flat(lane[0])
		segments.append([start, start + AshGardenShape.flat(lane[1]).normalized() * _tuning.arrow.range_m])
	var first_gap := zone.gap_direction
	var blocked := 0
	await _until(func() -> bool: return is_instance_valid(zone) and zone.held_count() == 5, 200)
	_check(zone.held_count() == 5 and _boss.arrows.size() == 5 and _player.health == health, "all five hang on the rim, harming nobody")
	_check(not _boss.is_free(), "she does not count as free while they hang")
	while is_instance_valid(zone) and zone.phase != AshGardenStillZone.Phase.CRACK:
		for degrees: float in [-BOSS_ZONE.gap_degrees * 0.5, 0.0, BOSS_ZONE.gap_degrees * 0.5]:
			var exit_point := centre + zone.gap_direction.rotated(Vector3.UP, deg_to_rad(degrees)) * BOSS_ZONE.radius_m
			for segment: Array in segments:
				if AshGardenShape.distance_to_segment(AshGardenShape.flat(exit_point), segment[0], segment[1]) <= _tuning.arrow.hit_radius_m:
					blocked += 1
		await _frames(6)
	var slid := rad_to_deg(first_gap.angle_to(zone.gap_direction))
	_check(absf(slid - absf(BOSS_ZONE.gap_sweep_degrees)) < 3.0 and blocked == 0, "the way out slides %.0f degrees and no lane ever crosses it (%d)" % [slid, blocked])
	await _until(func() -> bool: return _boss.is_free(), 500)
	_check(_boss.is_free() and is_equal_approx(health - _player.health, 13.8), "standing still at the crack costs one arrow")


func _zone_answers() -> void:
	for answer: String in ["walk", "dodge", "guard"]:
		await _stage(6.0, _quick)
		var health: float = _player.health
		_boss.perform(&"still_zone")
		var zone := _boss.zone
		await _until(func() -> bool: return zone.phase == AshGardenStillZone.Phase.CRACK, 200)
		var middle := _boss.arrows[2]
		match answer:
			"walk":
				await _frames(12)
				await _walk(Vector3.FORWARD, func() -> bool: return absf(_player.motor.global_position.z - _room.center.z) > 0.65, 30)
			"dodge":
				await _until(_close_in.bind(middle), 90)
				_steer(Vector3.LEFT)
				_tap(KEY_F)
				await _frames(8)
				_steer(Vector3.ZERO)
			"guard":
				_key(KEY_L, true)
		await _until(func() -> bool: return _boss.is_free(), 200)
		_release()
		_check(health - _player.health < 6.0 and (answer != "walk" or _player.health == health), "the returning arrows: %s (%.0f lost)" % [answer, health - _player.health])


## The way out stays inside the court, whichever way she faces.
func _way_out() -> void:
	var inside := true
	var said := ""
	for spec: Array in [[Vector2(-6.0, 9.0), Vector2(2.0, 9.0)], [Vector2(6.0, 9.0), Vector2(-2.0, 9.0)],
			[Vector2(-6.0, -9.0), Vector2(2.0, -9.0)], [Vector2(9.0, -4.0), Vector2(9.0, 4.0)], [Vector2(-9.0, 4.0), Vector2(-9.0, -4.0)],
			[Vector2(0.0, 2.0), Vector2(0.0, 10.0)], [Vector2(10.0, 0.0), Vector2(3.0, 0.0)]]:
		_boss.cancel_attack()
		_boss.global_position = _at(spec[0].x, spec[0].y)
		_room.place_player(_at(spec[1].x, spec[1].y))
		_boss.perform(&"still_zone")
		var zone := _boss.zone
		for share: float in [0.0, 1.0]:
			var direction := zone.gap_direction.rotated(Vector3.UP, -deg_to_rad(zone.def.gap_sweep_degrees * zone.sweep_sign * share))
			var exit_point: Vector3 = zone.global_position + direction * zone.def.radius_m - _room.center
			if absf(exit_point.x) > 12.0 or absf(exit_point.z) > 12.0:
				inside = false
				said = "%s for her at %s" % [str(exit_point), str(spec[0])]
	_check(inside, "the way out lies inside the court %s" % said)
	_boss.cancel_attack()


# ---- the gates ---------------------------------------------------------------

## Her fight at the start of `phase`, without walking through the earlier ones.
func _open_phase(phase: int) -> void:
	_boss.reset_fight()
	_boss.phase = phase
	if phase > 1:
		_boss.receiver.health = _tuning.gate_health[phase - 2]
	_hurt().floor_health = _tuning.gate_health[phase - 1] if phase < 3 else 0.0


## One damage route, as it would really be used. Returns when the blow has landed.
func _strike(route: String) -> void:
	var health := _boss.receiver.health
	match route:
		"swing":  # the real melee hitbox, at 500 times the damage
			_player.damage_mult = 500.0
			_room.place_player(_boss.global_position + Vector3.RIGHT * 1.4, Vector3.LEFT)
			_tap(KEY_J)
			await _until(func() -> bool: return _boss.receiver.health < health, 40)
			_player.damage_mult = 1.0
			await _frames(30)
		"true", "deflect":
			_boss.receive_issen(route, {"damage": 9999.0})
		"chain":
			_boss.receive_issen("true", {"damage": 9999.0, "chain": 3, "posture": 9999.0})
		"arrow":  # the player's bow arrow
			var payload := {"damage": 9999.0, "style_event": "bow_hit"}
			var from: Vector3 = _boss.global_position + Vector3(2.5, 1.1, 0.0)
			BowArrow.spawn(_room, from, Vector3.LEFT * 30.0, BOW.shot_for(&"bow_light"), payload, _player.melee_hitbox.attacker_receiver_id,
				_player.melee_hitbox.attacker_team, 7000 + randi() % 1000)
			await _until(func() -> bool: return _boss.receiver.health < health, 30)
		"burn":
			var status := EnemyStatus.attach(_boss)
			status.apply_burn(40000.0, 0.25)
			await _until(func() -> bool: return _boss.receiver.health < health, 40)
			status.queue_free()
		"shatter":
			_boss.receiver.health = _hurt().floor_health + 5.0
			var status := EnemyStatus.attach(_boss)
			status.shatter()
			status.queue_free()
		"same tick":
			for i in 3:
				_boss.receiver.apply_damage({"damage": 9999.0})
		"direct write":  # a break bonus or a crit that takes health itself
			_boss.receiver.apply_damage({"damage": 10.0})
			_boss.receiver.health -= 9999.0
	await _frames(1)


func _routes() -> void:
	await _stage(6.0)
	for route: String in ["swing", "true", "deflect", "chain", "arrow", "burn", "shatter", "same tick", "direct write"]:
		var stopped: Array[float] = []
		for phase in [1, 2]:
			_open_phase(phase)
			await _frames(1)
			var floor_health := _tuning.gate_health[phase - 1]
			await _strike(route)
			var at_gate: bool = _boss.receiver.health == floor_health and _boss.phase == phase + 1 and _boss.state == State.GATE and _boss.is_immune()
			_boss.receiver.apply_damage({"damage": 9999.0})
			_boss.receive_issen("true", {"damage": 9999.0})
			await _frames(1)
			_check(at_gate and _boss.receiver.health == floor_health, "%s stops at %.0f and is refused after (%.0f, phase %d, %s)" % [route,
				floor_health, _boss.receiver.health, _boss.phase, _boss.get_state_label()])
		_open_phase(3)
		if route == "shatter":
			_boss.receiver.health = 10.0
		var before := _fallen.size()
		if route == "shatter":
			var status := EnemyStatus.attach(_boss)
			status.shatter()
			status.queue_free()
		elif route != "swing":
			await _strike(route)
		if route != "swing":
			await _frames(2)
			_check(_boss.receiver.health == 0.0 and _fallen.size() == before + 1 and _boss.is_dead(), "%s in the last phase subdues her once (%.0f, %d)" % [route,
				_boss.receiver.health, _fallen.size() - before])
	# A launcher or a grapple moves nothing: she has no airborne state and answers no pull.
	_boss.reset_fight()
	var y := _boss.global_position.y
	_boss.receiver.apply_damage({"damage": 5.0, "launch_velocity_mps": Vector3(0.0, 9.0, 0.0)})
	await _frames(12)
	_check(is_equal_approx(_boss.global_position.y, y) and not _boss.has_method("grapple_response"), "she cannot be launched or pulled")


func _gate_during_attacks() -> void:
	var cases := [["sweep", &"low_arc", 20], ["return", &"low_arc", 60], ["draw", &"held_arrows", 20], ["hung", &"held_arrows", 62],
		["zone warning", &"still_zone", 20], ["zone volley", &"still_zone", 62], ["zone held", &"still_zone", 100], ["opening", &"low_arc", 70]]
	for spec: Array in cases:
		await _stage(4.0)
		if spec[0] == "return":
			_boss._arcs = 1
		var health: float = _player.health
		_boss.perform(spec[1])
		await _frames(spec[2])
		var out := _leftovers()
		var kept: float = _player.health
		_boss.receiver.apply_damage({"damage": 9999.0})
		var at_once := _leftovers()
		await _frames(40)
		var clean := at_once == 0 and _leftovers() == 0 and _boss.state == State.GATE and _boss.attack == &""
		_check(clean and _player.health == kept and (out > 0 or spec[0] in ["opening", "draw"]), "a gate during %s leaves nothing behind (%d, %d, %.0f)" % [spec[0],
			at_once, _leftovers(), health - _player.health])


func _gate_timing() -> void:
	await _stage(2.0)
	_boss.auto_attack = true
	_boss.receiver.apply_damage({"damage": 9999.0})
	await _frames(1)
	_check(_boss.presence.ring_visible() and _boss.presence.line() == "KAGARI: \"Then read the arrow.\"", "the gate shows its ring and line (%s)" % _boss.presence.line())
	_started.clear()
	var from: Vector3 = _player.motor.global_position
	await _walk(Vector3.BACK, func() -> bool: return false, 20)
	_check(_player.motor.global_position.distance_to(from) > 1.0, "Kane stays free during the gate")
	paused = true
	await _frames(60)
	paused = false
	var rest: int = await _until(func() -> bool: return not _started.is_empty(), 200)
	_check(absi(rest + 21 - 75) <= 2 and _started == [&"held_arrows"] and not _boss.is_immune() and not _boss.presence.ring_visible(),
		"75 ticks immune (pause held them), then the arrows (%d, %s)" % [rest + 21, str(_started)])
	_boss.auto_attack = false
	_boss.cancel_attack()
	await _frames(2)
	_boss.auto_attack = true
	Engine.time_scale = 0.25
	await _frames(1)
	_boss.receiver.apply_damage({"damage": 9999.0})
	_started.clear()
	var slow: int = await _until(func() -> bool: return not _started.is_empty(), 500)
	Engine.time_scale = 1.0
	_check(absi(slow - 300) <= 8 and _started == [&"still_zone"] and _boss.presence.line() == "KAGARI: \"Stay. Nothing falls here.\"",
		"at time_scale 0.25 the gate lasts four times the frames, then the zone (%d, %s)" % [slow, str(_started)])
	# The draw and her hitstop keep the same clock.
	await _stage(6.0)
	_boss.auto_attack = false
	_boss.perform(&"held_arrows")
	await _frames(10)
	_boss.receiver.request_feedback(1.0)
	await _frames(30)
	_check(_boss.arrows.is_empty() and _boss.state == State.WINDUP, "her hitstop holds the draw")


## Left to herself: her turns per phase, each opening with its signature, and arc and arrows 30 ticks apart.
func _choosing() -> void:
	var turns := {1: 2, 2: 3, 3: 3}
	var closest := INF
	for phase: int in turns:
		var kit: Array = AshGardenKagari.KITS[phase - 1]
		var want: int = turns[phase]
		await _stage(6.0, _quick)
		_open_phase(phase)
		_started.clear()
		var start := _boss.global_position
		var walked := 0.0
		var clear_for := 0.0
		var last := 0
		_boss.auto_attack = true
		for frame in 1200:
			await physics_frame
			walked = maxf(walked, _boss.global_position.distance_to(start))
			if _started.size() > last:
				var after: StringName = _started[last - 1] if last > 0 else &""
				if (after == &"low_arc" and _started[last] == &"held_arrows") or (after == &"held_arrows" and _started[last] == &"low_arc"):
					closest = minf(closest, clear_for)
				last = _started.size()
			var clear := _boss.state == State.IDLE and get_nodes_in_group(AshGardenArrow.GROUP).is_empty()
			clear_for = clear_for + 1.0 if clear else 0.0
			_player.health = _player.max_health
			if _started.size() >= want:
				break
		_boss.auto_attack = false
		_check(_started.size() == want and _started.all(func(a: StringName) -> bool: return kit.has(a)),
			"phase %d on her own: %s" % [phase, str(_started)])
		if phase == 1:
			_check(walked > 0.5 and _boss.arc.warn_ticks == 48.0, "she walks in and sweeps")
	_check(closest >= 22.0, "arc and arrows are at least 22 ticks apart (%.0f)" % closest)


func _entry() -> void:
	await _stage(6.0)
	_boss.auto_attack = true
	var health: float = _player.health
	_boss.begin()
	await _frames(40)
	var arrow := _boss.arrows[0] if _boss.arrows.size() == 1 else null
	var gap := AshGardenShape.flat(arrow.global_position - _player.motor.global_position).length() if arrow != null else -1.0
	_check(_boss.presence.line() == "KAGARI: \"You can still move in my time?\"" and arrow != null and arrow.is_held() and gap > 0.8 and gap < 1.8,
		"entry: her line, and an arrow hanging %.1f m from Kane" % gap)
	await _walk(Vector3.LEFT, func() -> bool: return _from_boss() < 3.0, 40)
	_check(_player.health == health and _started.is_empty(), "it harms nobody and she waits")
	var waited: int = await _until(func() -> bool: return not _started.is_empty(), 200)
	_boss.auto_attack = false
	_check(not _started.is_empty() and get_nodes_in_group(AshGardenArrow.GROUP).is_empty() and waited > 40, "then she fights (%d)" % waited)


## Puts her in or takes her out of the player's targets.
func _retarget(present: bool) -> void:
	var targets: Array[Node] = []
	if present:
		targets.append(_boss)
	_player.configure_targeting(_room.selector, _room.camera_rig, targets)


## A retreat or a retry frees her in the middle of anything: nothing of hers stays behind.
func _freed_mid_attack() -> void:
	for spec: Array in [[&"low_arc", 20], [&"held_arrows", 20], [&"held_arrows", 62], [&"still_zone", 90]]:
		await _stage(4.0)
		_boss.perform(spec[0])
		await _frames(spec[1])
		var out := _leftovers()
		var drawing: bool = spec[0] == &"held_arrows" and _boss.state == State.WINDUP
		_check(_boss.attack == spec[0] and (out == 0 if drawing else out > 0),
			"expected pending combat objects for %s at tick %d: %d" % [spec[0], spec[1], out])
		_retarget(false)
		_room.remove_child(_boss)  # what freeing her does first
		await _frames(1)
		_check(_leftovers() == 0, "gone during %s at tick %d: %d left of %d" % [spec[0], spec[1], _leftovers(), out])
		_room.add_child(_boss)
		_retarget(true)
		await _frames(1)
	# A zone removed directly (not through clear()) takes what it holds with it.
	_boss.reset_fight()
	var zone := AshGardenStillZone.spawn(_room, _quick.zone, _at(3.0, 0.0))
	await _frames(int(_quick.zone.warn_ticks) + 2)
	var arrow := AshGardenArrow.spawn(_room, _tuning.arrow, _at(-4.0, 0.0) + Vector3.UP * 1.1, Vector3.RIGHT, _player)
	await _frames(20)
	_check(arrow.is_held(), "the arrow hangs on the rim")
	zone.free()
	await _frames(2)
	_check(_leftovers() == 0, "a zone freed while active leaves no arrow hanging")


func _defeat() -> void:
	# The killing blow with a phase controller chaining from attack_finished: the order is refused.
	await _stage(3.0)
	_open_phase(3)
	var accepted: Array[bool] = []
	var chain := func(_attack: StringName) -> void: accepted.append(_boss.perform(&"low_arc"))
	_boss.attack_finished.connect(chain)
	_boss.perform(&"low_arc")
	await _frames(10)
	_fallen.clear()
	for i in 3:
		_boss.receiver.apply_damage({"damage": 9999.0})
	await _frames(20)
	_boss.attack_finished.disconnect(chain)
	_check(accepted == [false] and _leftovers() == 0, "the killing blow refuses the chained order %s, %d left" % [str(accepted), _leftovers()])
	_check(_fallen.size() == 1 and _boss.is_dead() and _boss.get_state_label() == "subdued", "subdued once (%d)" % _fallen.size())
	_boss.receiver.apply_damage({"damage": 9999.0})
	_boss.receive_issen("true", {"damage": 9999.0})
	await _frames(5)
	_check(_fallen.size() == 1 and not _boss.perform(&"low_arc") and not bool(_boss.get_threat().threatening) and not _boss.hurtbox.enabled,
		"and stays so: no orders, no threat, not to be hit")
	_check(not _boss.presence.line().to_lower().contains("kill") and not _boss.presence.ring_visible(), "no word of killing")
