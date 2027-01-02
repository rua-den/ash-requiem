extends SmokeBase
## Morthis with the real Kane: every attack is answered by walking, dodging and guarding; the strings protect him; the
## gate holds against any blow; plate 0730 survives a cut; the last knot always resolves; he is subdued exactly once;
## and nothing can leave the fight stuck.

const ROOM := preload("res://game/campaign/morthis/boss/test_room.tscn")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const State := AshMorthis.State

var _room: Node3D
var _player: Node3D
var _boss: AshMorthis
var _bot: RefCounted
var _outcomes: Array[String] = []

func _run() -> void:
	PlaytestSession.fixed_seed = 27 # the answers below run against one fixed set of rolls
	_room = ROOM.instantiate() as Node3D
	_room.with_boss = false
	root.add_child(_room)
	current_scene = _room
	_player = _room.player
	input_target = _player
	_player.damaged.connect(func(r: Dictionary) -> void: _outcomes.append(String(r.outcome)))
	_bot = Bot.new(_room, _key)
	await _frames(5)
	for attack: StringName in [AshMorthis.FINGER, AshMorthis.TOLL, AshMorthis.TUG]:
		await _answers(attack)
	await _tug_issen()
	await _tug_launched()
	_lanes_stay_on_the_floor()
	await _finger_lash()
	await _strings_protect()
	await _fight_through()
	await _bounds()
	await _turns()
	await _rhythm()
	var route: Resource = load("res://game/campaign/morthis/route/morthis_route_tuning.tres")
	_check(AshMorthisTuning.new().knot_timeout_ticks > route.knot_auto_mark_ticks + route.knot_hesitate_ticks
		+ route.knot_shot_ticks + route.knot_arrow_ticks, "he never cuts the last knot before her arrow can")
	for sound: String in ["morthis_tell", "morthis_toll", "thread_rise"]:
		_check(int(root.get_node("AudioDirector").play_counts.get(sound, 0)) > 0, sound + " is heard")
	_check(Engine.time_scale == 1.0, "nothing here leaves time_scale changed")
	_finish("MORTHIS_BOSS")

# ---- staging -----------------------------------------------------------------

## A fresh fight with his strings up; the strung bodies stand aside and never start a swing.
func _stage(extra := 0, quiet := true) -> void:
	_bot.release()
	_room.remove_boss()
	_room.clear()
	await _frames(2)
	_boss = _room.add_boss(extra)
	_boss.auto_attack = false
	_room.place_player(Vector3(0, 0, -1))
	_boss.begin()
	await _frames(3)
	if quiet:
		var i := 0
		for held: Node3D in _boss.strung_bodies():
			held.practice_dummy = true
			held.global_position = Vector3(-8.0 + 16.0 * (i % 2), 0, -6.0 + 4.0 * floorf(i / 2.0))
			i += 1
	await _frames(20)
	_outcomes.clear()

func _until(condition: Callable, limit := 600) -> int:
	var frames := 0
	while not condition.call() and frames < limit:
		await physics_frame
		frames += 1
	return frames

func _cut_all() -> void:
	for held: Node in _boss.strung_bodies():
		held.receiver.apply_damage({"damage": 999.0, "style_event": "heavy_neutral_hit"})

func _blow(damage: float) -> void:
	_boss.receiver.apply_damage({"damage": damage, "style_event": "heavy_neutral_hit"})
	await _frames(2)

# ---- answers -----------------------------------------------------------------

## The frames left before `attack` lands, as far as the test can tell.
func _left(attack: StringName, puppet: Node3D) -> float:
	if attack == AshMorthis.TUG:
		var seconds: float = puppet._strings.fling_seconds_to_strike()
		return seconds * 60.0 if seconds >= 0.0 else INF
	return _boss._tell_length() - _boss._ticks

func _answers(attack: StringName) -> void:
	for answer: String in ["none", "walk", "dodge", "guard"]:
		await _stage()
		_boss.phase = 2 if attack == AshMorthis.TUG else 1
		var puppet: Node3D = _boss.strung_bodies()[0]
		if attack == AshMorthis.TUG:
			puppet.global_position = Vector3(0, 0, -4)
			for other: Node3D in _boss.strung_bodies().slice(1):
				other.drop(9999.0)
			_room.place_player(Vector3(0, 0, 1))
		else:
			# Toll: as close as a swing leaves him. Lines: square in the middle one.
			_room.place_player(Vector3(0, 0, -3.2) if attack == AshMorthis.TOLL else Vector3(0, 0, 0))
		await _frames(2)
		var health: float = _player.health
		_check(_boss.perform(attack), "%s starts (%s)" % [attack, _boss.get_state_label()])
		_check(_boss.get_node_or_null("Tells") == null and _boss.get_node_or_null("Telegraph") == null,
			"the attack has no warning meshes or overhead marker")
		if answer == "walk":
			var away := Vector3(1, 0, 0) if attack != AshMorthis.TOLL else Vector3(0.3, 0, 1)
			await _frames(12) # time to read it
			while _boss.state == State.TELL:
				var safe: bool = not _boss.tells.contains(_player.motor.global_position + away * -0.15) if attack != AshMorthis.TUG \
					else puppet._strings.fling_seconds_to_strike() < 0.0
				if safe:
					_bot.release()
				else:
					_bot.steer(away)
				await physics_frame
			_bot.release()
		elif answer == "dodge":
			await _until(func() -> bool: return _left(attack, puppet) <= 9.0, 200)
			_tap(KEY_F)
		elif answer == "guard":
			await _until(func() -> bool: return _left(attack, puppet) <= 30.0, 200)
			var at: Vector3 = puppet.global_position if attack == AshMorthis.TUG else _boss.global_position
			_player.motor.facing = AshGardenShape.flat_dir(at - _player.motor.global_position)
			_key(KEY_L, true)
		await _until(func() -> bool: return _boss.state != State.TELL, 300)
		await _frames(4)
		await _frames(16)
		_key(KEY_L, false)
		if answer == "none":
			var damage: float = {AshMorthis.FINGER: 16.1, AshMorthis.TOLL: 20.7, AshMorthis.TUG: 18.4}[attack]
			_check(is_equal_approx(health - _player.health, damage), "%s unanswered deals %.1f (%.1f)" % [attack, damage, health - _player.health])
		elif answer == "guard":
			_check(_outcomes.any(func(o: String) -> bool: return o == "guard" or o == "perfect_guard") and not _outcomes.has("hit"),
				"%s is answered by guarding %s" % [attack, _outcomes])
		else:
			_check(_player.health == health, "%s is answered by %s %s" % [attack, answer, _outcomes])

func _tug_issen() -> void:
	await _stage()
	var puppet: Node3D = _boss.strung_bodies()[0]
	puppet.global_position = Vector3(0, 0, -4)
	_room.place_player(Vector3(0, 0, 1))
	_boss.strung_bodies()[1].drop(9999.0)
	_boss.phase = 2
	await _frames(2)
	_check(_boss.perform(AshMorthis.TUG) and not _boss.perform(AshMorthis.FINGER), "one order at a time")
	_check(not bool(_boss.get_threat().threatening), "the threat is the flung body's")
	await _until(func() -> bool: return bool(puppet.get_threat().in_cue), 120)
	_player.motor.facing = Vector3.FORWARD
	_tap(KEY_F)
	await _frames(45)
	_check(puppet.is_dead() and not puppet.has_meta(AshBurster.SELF_BURST), "a True Issen on the tug cuts it")

## A launcher on the flung body lifts it off its lane, and Morthis goes on to his next blow.
func _tug_launched() -> void:
	await _stage()
	var puppet: Node3D = _boss.strung_bodies()[0]
	puppet.global_position = Vector3(0, 0, -4)
	_room.place_player(Vector3(0, 0, 1))
	_boss.strung_bodies()[1].drop(9999.0)
	_boss.phase = 2
	await _frames(2)
	_check(_boss.perform(AshMorthis.TUG) and puppet.is_flung(), "the tug takes hold")
	await _frames(5)
	puppet.receiver.apply_damage({"damage": 5.0, "style_event": "launcher_hit", "launch_velocity_mps": Vector3(0, 9, 0)})
	var peak := 0.0
	for i in 40:
		await _frames(1)
		peak = maxf(peak, puppet.air_height())
	_check(peak > 0.5 and not puppet.is_flung(), "a launcher lifts it off its lane (%.1f m)" % peak)
	await _until(func() -> bool: return not puppet.air.airborne, 240)
	_check(not puppet.air.airborne and _boss.state != State.TELL, "it lands, and the tug is over")
	_player.health = _player.max_health

## The hit regions end at the floor edge.
func _lanes_stay_on_the_floor() -> void:
	var tells: AshMorthis.Tells = _boss.tells
	tells.lock_lanes(Vector3.ZERO, Vector3.BACK, 2.0, 0.6, 16.0, Rect2(-10, -10, 20, 20))
	_check(tells.contains(Vector3(0, 0, 9.8)) and not tells.contains(Vector3(0, 0, 11.0)), "a lane ends at the floor's edge")
	# A hexagonal bay extends beyond the old square at its centre, not at its shoulders.
	var rim := PackedVector2Array([Vector2(-8,-8),Vector2(8,-8),Vector2(14,0),Vector2(8,8),Vector2(-8,8)])
	tells.lock_lanes(Vector3.ZERO,Vector3.RIGHT,2.0,0.4,16.0,Rect2(-8,-8,16,16),rim)
	_check(tells.contains(Vector3(12,0,0)) and not tells.contains(Vector3(14,0,2)),
		"finger lines reach the bay while the offset lanes end at the chamfer")
	var ends: PackedVector3Array = tells.lane_endpoints()
	_check(ends.size() == 6 and is_equal_approx(ends[1].x, 12.2) and is_equal_approx(ends[3].x, 13.7)
		and is_equal_approx(ends[5].x, 12.2), "the strand ends share the three clipped lane centres")
	tells.clear()

func _finger_lash() -> void:
	await _stage()
	var at: Vector3 = _boss.global_position
	_room.place_player(at + Vector3.RIGHT * 5.0)
	var health: float = _player.health
	_check(_boss.perform(AshMorthis.FINGER), "the lash test starts a finger tell")
	var locked: PackedVector3Array = _boss.tells.lane_endpoints()
	var drawing: Node3D = _boss.body.get_node("FingerLinesDraw") as Node3D
	await _until(func() -> bool: return _left(AshMorthis.FINGER, null) <= 1.0, 200)
	_check(_boss.state == State.TELL and drawing.visible and not _boss.has_node("FingerLash"),
		"Morthis draws the hand cords before contact")
	_room.place_player(at - Vector3.RIGHT * 3.0)
	await _until(func() -> bool: return _boss.state != State.TELL, 10)
	var lash: MeshInstance3D = _boss.get_node_or_null("FingerLash") as MeshInstance3D
	_check(lash != null and not drawing.visible and _player.health == health,
		"a missed strike still releases the drawn cords into a physical lash")
	if lash == null:
		return
	var mesh: ImmediateMesh = lash.mesh as ImmediateMesh
	var material: StandardMaterial3D = lash.material_override as StandardMaterial3D
	var ink: Color = material.albedo_color
	_check(mesh.get_surface_count() == 1 and not material.no_depth_test
		and ink.r > 0.9 and ink.g > 0.85 and ink.b > 0.7 and ink.a > 0.9,
		"the released geometry is depth-tested ivory at the strike beat")
	_check(lash.get("_endpoints") == locked and is_equal_approx(lash.global_position.x + mesh.get_aabb().end.x, locked[3].x),
		"the solid strands end at the locked reach even after Kane moves")
	_boss.tells.clear()
	await _frames(7)
	_check(is_instance_valid(lash) and material.albedo_color.a < ink.a and material.albedo_color.a > 0.0
		and lash.global_position.x + mesh.get_aabb().end.x < locked[3].x,
		"the strands recoil and fade after release even when the tell is cleared")
	await _frames(10)
	_check(not is_instance_valid(lash) and not _boss.has_node("FingerLash"), "the lash is gone within a short recovery beat")
	await _stage()
	_boss.perform(AshMorthis.FINGER)
	await _frames(5)
	_boss.receive_issen("true", {"damage": 60.0})
	await _frames(2)
	drawing = _boss.body.get_node("FingerLinesDraw") as Node3D
	_check(_boss.state == State.RECOVERY and not drawing.visible and not _boss.has_node("FingerLash"),
		"an interrupted tell drops the drawn cords without releasing a lash")

# ---- strings, gate, knot -----------------------------------------------------

func _strings_protect() -> void:
	await _stage()
	_check(_boss.strung_bodies().size() == 2 and _boss.is_protected(), "two strings protect him")
	_room.place_player(_boss.global_position + Vector3(0, 0, 1.6))
	await _frames(2)
	_player.motor.facing = Vector3.FORWARD
	_tap(KEY_K)
	await _frames(60)
	await _blow(9999.0)
	_check(_boss.receiver.health == 900.0 and _boss._refused_instance != -1, "no hit lands, and it is said (%.0f)" % _boss.receiver.health)
	_check(not _boss.receive_issen("true", {"damage": 60.0}).killed and _boss.receiver.health == 900.0, "nor an Issen")
	var puppets := _boss.strung_bodies()
	puppets[0].receiver.apply_damage({"damage": 999.0, "style_event": "light_finish_hit"})
	puppets[1].receiver.apply_damage({"damage": 999.0, "style_event": "heavy_neutral_hit"})
	await _frames(3)
	_check(_boss.is_protected(), "a fallen one still holds him up")
	puppets[0].receiver.apply_damage({"damage": 1.0, "style_event": "slam_hit"})
	await _frames(4)
	_check(_boss.state == State.KNEEL and not _boss.is_protected(), "the last string cut, he kneels")
	await _blow(20.0)
	_check(_boss.receiver.health == 880.0, "and can be hurt")
	var knelt: int = await _until(func() -> bool: return _boss.state != State.KNEEL, 400)
	await _frames(40)
	_check(knelt > 225 and knelt <= 242 and _boss.strung_bodies().size() == 2, "240 ticks, then two more strings (%d)" % knelt)
	await _stage(2)
	_check(_boss.strung_bodies().size() == 4, "four first strings when the two at the well were left")
	_cut_all()
	await _until(func() -> bool: return _boss.state == State.KNEEL, 30)
	await _until(func() -> bool: return _boss.state != State.KNEEL, 400)
	await _frames(40)
	_check(_boss.strung_bodies().size() == 2, "only the first time")

func _fight_through() -> void:
	for marked: bool in [true, false]:
		await _stage()
		_boss.tuning = _boss.tuning.duplicate()
		_boss.tuning.knot_timeout_ticks = 120.0 if not marked else 900.0
		_cut_all()
		await _until(func() -> bool: return _boss.state == State.KNEEL, 30)
		await _blow(9999.0)
		_check(_boss.receiver.health == 450.0 and _boss.phase == 2 and _boss.state == State.GATE, "the gate holds against 9999")
		await _blow(9999.0)
		_check(_boss.receiver.health == 450.0, "and against the next")
		await _until(func() -> bool: return _boss.strung_bodies().size() == 3, 200)
		var fixed: Node3D = _boss._fixed()
		_check(fixed != null and fixed.uncuttable and _boss.knot_point().y > 3.0, "phase two has plate 0730")
		for held: Node3D in _boss.strung_bodies():
			held.practice_dummy = true
		await _frames(2)
		fixed.receiver.apply_damage({"damage": 999.0, "style_event": "slam_hit"})
		fixed.receive_issen("true", {"damage": 999.0})
		await _frames(3)
		_check(not fixed.is_dead() and fixed.is_slack(), "0730 cannot be cut from below")
		_cut_all()
		await _until(func() -> bool: return _boss.state == State.KNEEL, 30)
		_check(_boss.state == State.KNEEL and not fixed.is_dead() and fixed.is_slack(), "it does not keep him up, and sags with him")
		_boss.knot_cut()
		_check(_boss.state == State.KNEEL, "no knot to cut yet")
		await _blow(9999.0)
		_check(_room.knots == 1 and _boss.state == State.LAST_KNOT and not _boss.is_dead(), "no health: the last knot holds")
		await _blow(9999.0)
		var health: float = _player.health
		if marked:
			await _frames(60)
			_check(_boss.state == State.LAST_KNOT and _player.health == health, "it waits")
			_room.mark_knot()
		var waited: int = await _until(func() -> bool: return _boss.state == State.CLOSING, 1000)
		_check(_boss.state == State.CLOSING and fixed.is_dead() and _player.health == health,
			"the knot resolves %s (%d)" % ["on the mark" if marked else "by itself", waited])
		var thread: Node = fixed.get_node("Thread")
		_check(float(thread.get("_snap")) >= 0.0, "the cut starts the existing thread recoil")
		_check(_room.subdued_count == 0, "not subdued yet")
		_room.place_player(_boss.global_position + Vector3(0, 0, 1.4))
		await _frames(3)
		_player.motor.facing = Vector3.FORWARD
		_tap(KEY_J) # the closing blow: any real hit
		await _until(func() -> bool: return _boss.is_dead(), 90)
		await _blow(50.0)
		_boss.receive_issen("true", {"damage": 60.0})
		_boss.knot_cut()
		await _frames(10)
		_check(_boss.is_dead() and _room.subdued_count == 1, "subdued exactly once (%d)" % _room.subdued_count)
		_room.knots = 0
		_room.subdued_count = 0

# ---- nothing can stick -------------------------------------------------------

func _bounds() -> void:
	await _stage()
	_boss.strung_bodies()[0].set_physics_process(false) # or its own clamp would walk it back
	_boss.strung_bodies()[0].global_position = Vector3(40, 0, 0)
	await _frames(3)
	_check(_boss.strung_bodies().size() == 1, "a string that left the floor is let go")
	_boss.tuning = _boss.tuning.duplicate()
	_boss.tuning.string_timeout_ticks = 60.0
	await _frames(70)
	_check(_boss.strung_bodies().is_empty() and _boss.state == State.KNEEL, "a string nobody cuts is let go in time")
	# A route that never answers: the request is forgotten.
	await _stage()
	_boss.wants_string.disconnect(_room._on_wants_string)
	_cut_all()
	await _until(func() -> bool: return _boss.state == State.KNEEL, 30)
	await _until(func() -> bool: return _boss.state != State.KNEEL, 400)
	_boss.tuning = _boss.tuning.duplicate()
	_boss.tuning.pending_timeout_ticks = 30.0
	await _until(func() -> bool: return _boss.state == State.KNEEL, 200)
	_check(_boss.state == State.KNEEL, "strings that never come do not protect him")
	# Nobody lands the closing blow.
	_boss.tuning.closing_timeout_ticks = 30.0
	_boss.phase = 2
	_boss.receiver.floor_health = 0.0
	await _blow(9999.0)
	_boss.knot_cut()
	await _frames(40)
	_check(_boss.is_dead() and _room.subdued_count == 1, "the fight still ends")

## Left to himself with swinging puppets: his tell never overlaps theirs.
func _turns() -> void:
	await _stage(2, false)
	_boss.auto_attack = true
	_room.place_player(Vector3(0, 0, 2))
	var overlap := 0
	var tells := 0
	var swings := 0
	for i in 900:
		_player.health = _player.max_health
		var telling := _boss.state == State.TELL
		tells += int(telling)
		for held: Node in _boss.strung_bodies():
			var swinging: bool = held.state == AshGrunt.State.WINDUP
			swings += int(swinging)
			overlap += int(telling and swinging)
		await physics_frame
	_check(tells > 60 and swings > 60 and overlap == 0, "one attack at a time (%d tell, %d swing, %d both)" % [tells, swings, overlap])

# ---- the dice ----------------------------------------------------------------

## Fourteen turns of one seeded second phase: the blow, its tell, its gap and whether a second knock followed.
func _script(seed_value: int) -> Array:
	await _stage()
	PlaytestSession.fixed_seed = seed_value
	_boss._rhythm = null
	_boss._planned = &""
	_boss.phase = 2
	_room.place_player(_boss.global_position + Vector3(0, 0, 3.0))
	await _frames(2)
	var rolls: Array = []
	# No frame passes inside the loop, so his own clock never joins in.
	_boss.auto_attack = true
	for i in 14:
		_player.health = _player.max_health
		var chosen := _boss._choose(_player.motor.global_position)
		_boss._planned = &""
		if not _boss.perform(chosen):
			continue
		var roll: Array = [chosen, _boss._length, _boss._gap_roll, &""]
		if chosen != AshMorthis.TUG:
			_boss._ticks = _boss._length
			_boss._tell()
			roll[3] = _boss._chain
		rolls.append(roll)
		_boss._end_attack()
		_boss._enter(State.IDLE)
	_boss.auto_attack = false
	return rolls

func _rhythm() -> void:
	var first := await _script(27)
	_check(first == await _script(27), "the same seed replays his choices and timing")
	_check(first != await _script(28), "another seed fights differently")
	var tuning := _boss.tuning
	var blows := {}
	var held := {}
	var knocks := {}
	var shortest := INF
	for seed_value in 6:
		for roll: Array in await _script(seed_value):
			blows[roll[0]] = true
			shortest = minf(shortest, roll[1])
			if roll[0] == AshMorthis.FINGER:
				held[roll[1] >= tuning.finger_tell_ticks + tuning.delay_min_ticks] = true
			if roll[0] != AshMorthis.TUG:
				knocks[roll[3] != &""] = true
	_check(blows.size() == 3, "the second phase draws on all three blows")
	_check(held.size() == 2, "some lines hang before they fall, some do not")
	_check(knocks.size() == 2, "a second knock only sometimes follows")
	_check(shortest >= 21.0 and tuning.followup_tell_ticks >= 21.0, "no tell under 0.35 s (shortest %.0f ticks)" % shortest)
	PlaytestSession.fixed_seed = 27
	# Left to fight, the second knock lands with its own whole tell while the turn stays his.
	await _stage()
	_boss.tuning = _boss.tuning.duplicate()
	_boss.tuning.followup_chance = 1.0
	_room.place_player(_boss.global_position + Vector3(0, 0, 3.0))
	await _frames(2)
	_boss.auto_attack = true
	_check(_boss.perform(AshMorthis.FINGER), "lines open the pair")
	await _until(func() -> bool: return _boss.state == State.RECOVERY, 200)
	_check(_boss.holds_turn(), "the turn stays his between the two")
	var waited: int = await _until(func() -> bool: return _boss.state == State.TELL, 60)
	_check(_boss.attack == AshMorthis.TOLL and _boss._length >= 42.0 and waited <= 14,
		"the toll follows after %d ticks with a %.0f tick tell" % [waited, _boss._length])
	await _until(func() -> bool: return _boss.state == State.RECOVERY, 200)
	_check(_boss._chain == &"" and not _boss.holds_turn(), "and nothing follows the follow-up")
	_boss.auto_attack = false
	_player.health = _player.max_health

