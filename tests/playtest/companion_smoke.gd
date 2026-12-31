extends SmokeBase
## Kagari the companion (Morthis plan 2.2) in the real arena with waves off: STILL, PULL and their refusals, held and
## slowed bodies, held shots, pause, death, reuse, True Issen, no credit for her, determinism, following and the arrow.
##   godot --headless --fixed-fps 60 --path . --script res://tests/playtest/companion_smoke.gd

const Room := preload("res://game/campaign/morthis/companion/test_room.gd")
const KEY_F := 70
const KEY_Q := 81
const KEY_U := 85

var _room: Node
var _she: AshCompanionKagari
var _arena: Node3D
var _player: Node3D
var _zone_def: AshGardenZoneDef = AshCompanionKagari.TUNING.zone

func _run() -> void:
	_room = Room.new()
	root.add_child(_room)
	await _room.ready_room
	_she = _room.companion
	_arena = _room.arena
	_player = _room.player
	input_target = _player
	await _frames(10)
	var scenario: Array = await _hold_and_credit()
	var again: Array = await _hold_and_credit()
	_check(scenario == again, "same input holds the same bodies in the same places (%s / %s)" % [str(scenario), str(again)])
	await _pulls()
	await _shots_and_elite()
	await _pause_death_reuse()
	await _true_issen()
	await _follow_motion()
	await _follow_and_arrow()
	_check(Engine.time_scale == 1.0, "nothing here leaves time_scale changed")
	_finish("COMPANION")

func _zone() -> AshGardenStillZone:
	return _she._zone

func _reset(kane: Vector3 = Vector3.ZERO, facing := Vector3.FORWARD) -> void:
	_key(KEY_Q, false)
	_room.sweep()
	_player.reset_player()
	_player.health = _player.max_health
	_arena.director.reset()
	_room.place(kane, facing)
	_she.clear()
	await _frames(3)

func _press() -> String:
	_room.last_outcome = ""
	_tap(KEY_U)
	await _frames(2)
	return _room.last_outcome

func _until_phase(phase: AshGardenStillZone.Phase, limit := 300) -> void:
	for i in limit:
		if not is_instance_valid(_zone()) or _zone().phase == phase:
			return
		await physics_frame

func _spot(body: Node3D) -> Vector3:
	return body.global_position.snappedf(0.01)

func _hold_and_credit() -> Array:
	await _reset()
	_check(_she.command_state() == {"phase": "still", "seconds_left": 0.0, "ratio": 0.0, "reason": ""},
		"reset restores an immediately available STILL")
	var a: Node3D = _room.spawn(Room.GRUNT, Vector3(0.5, 0.0, -3.0), true)
	var b: Node3D = _room.spawn(Room.GRUNT, Vector3(-1.5, 0.0, -4.0), true)
	var up: Node3D = _room.spawn(Room.GRUNT, Vector3(2.5, 0.0, -3.0), true)
	var far: Node3D = _room.spawn(Room.GRUNT, Vector3(-9.0, 0.0, 9.0), true)
	await _frames(20)
	up.receiver.apply_damage({"damage": 1.0, "style_event": "launcher", "launch_velocity_mps": Vector3(0, 12.0, 0)})
	await _frames(4)
	var before := [_arena.style_meter.points, _arena.kills, _arena.souls.rules.souls.size(), _player.health,
		a.receiver.health, b.receiver.health]
	_check(await _press() == "still", "first press is STILL")
	_check(_she.recharge_ratio() == 0.0 and _she.command() == "not_ready", "during the warning a second press waits")
	var zone: AshGardenStillZone = _zone()
	var warning: Dictionary = _she.command_state()
	var warning_left: float = zone.def.warn_ticks - zone.age_ticks
	_check(warning.phase == "warn" and warning.reason == "STILL FORMING"
		and is_equal_approx(warning.seconds_left, warning_left / AshGardenClock.PER_SECOND)
		and is_equal_approx(warning.ratio, warning_left / zone.def.warn_ticks), "WARN reports the actual zone countdown")
	_check(zone._forming.visible and not zone._solid.visible and not zone._tint.visible,
		"the warning uses the forming dashes")
	await _until_phase(AshGardenStillZone.Phase.ACTIVE)
	await _frames(2)
	var active: Dictionary = _she.command_state()
	var active_left: float = zone.def.warn_ticks + zone.def.active_ticks - zone.age_ticks
	_check(active.phase == "pull" and is_equal_approx(active.seconds_left, active_left / AshGardenClock.PER_SECOND)
		and is_equal_approx(active.ratio, active_left / zone.def.active_ticks), "PULL reports the active time left")
	var outer_edge: MeshInstance3D = zone._solid.get_child(1) as MeshInstance3D
	_check(zone._solid.visible and not zone._forming.visible and is_equal_approx(outer_edge.get_aabb().end.x, zone.def.radius_m),
		"the active ring ends at the gameplay radius")
	_check(_held_edge(a) and _held_edge(b) and not _held_edge(up) and not _held_edge(far),
		"only the actual held bodies get an edge")
	var air_state: String = up.get_state_label()
	_check(a.get_state_label() == "stagger" and b.get_state_label() == "stagger", "ordinary bodies inside are held (%s %s)" % [a.get_state_label(), b.get_state_label()])
	_check(air_state == "airborne" and up.air.airborne, "an airborne body is left in the air (%s)" % air_state)
	_check(far.get_state_label() != "stagger", "a body outside is not touched")
	_check(_she.holds(a.global_position) and not _she.holds(far.global_position), "holds() is the zone")
	await _frames(30)
	_check(_arena.director.attacker_count() == 0, "attack tokens are all returned (%d)" % _arena.director.attacker_count())
	var out := [_spot(a), _spot(b)]
	a.stagger(0.0)
	await _frames(3)
	_check(a.get_state_label() == "stagger", "one that stirs inside is held again")
	await _until_phase(AshGardenStillZone.Phase.CRACK)
	await _frames(2)
	_check(zone._shards.visible and not zone._solid.visible and not zone._tint.visible and not _held_edge(a) and not _held_edge(b),
		"the broken edge appears as both held body edges clear")
	_check(a.get_state_label() != "stagger" and b.get_state_label() != "stagger", "the crack lets them go (%s)" % a.get_state_label())
	_check(before == [_arena.style_meter.points, _arena.kills, _arena.souls.rules.souls.size(), _player.health,
		a.receiver.health, b.receiver.health], "no damage, style, soul or kill comes of it")
	await _frames(40)
	_check(not is_instance_valid(zone), "the zone's phase meshes are freed after the crack")
	var ratio: float = _she.recharge_ratio()
	_check(ratio > 0.0 and ratio < 0.1 and _she.command() == "not_ready", "recharging from the crack (%.3f)" % ratio)
	var recharge: Dictionary = _she.command_state()
	_check(recharge.phase == "recharge" and is_equal_approx(recharge.ratio, 1.0 - ratio),
		"RECHARGE reports the fraction left from the same timer")
	return out

func _held_edge(body: Node) -> bool:
	var look: AshEnemyBodyPresenter = body.get("_look")
	return look._held_edge_on

func _pulls() -> void:
	# Toward an ordinary body outside the zone.
	await _reset()
	var near: Node3D = _room.spawn(Room.GRUNT, Vector3(0.0, 0.0, -3.0), true)
	await _frames(3)
	_check(await _press() == "still", "still for the pull")
	var centre := _zone().global_position
	await _until_phase(AshGardenStillZone.Phase.ACTIVE)
	near.global_position = Vector3(0.0, 0.0, 7.0)
	var victim: Node3D = _room.spawn(Room.GRUNT, Vector3(6.0, 0.0, -3.0), true)
	near.global_position = Vector3(-10.0, 0.0, 10.0)
	_room.place(Vector3(3.5, 0.0, -0.5), Vector3(1.0, 0.0, -1.0))
	_key(KEY_Q, true)
	await _frames(8)
	_she.global_position = victim.global_position + Vector3.RIGHT * (AshCompanionKagari.TUNING.pull_range_m + 1.0)
	var refusal: Dictionary = _she.command_state()
	_check(refusal.phase == "pull" and refusal.reason == "TOO FAR" and _she.command() == "refused",
		"the range refusal agrees with a real press")
	_she.global_position = Vector3(2.0, 0.0, 0.0)
	var before_pull: Array = [victim.global_position, victim.receiver.health, victim.get_state_label(), _she._sign_left]
	var available: Dictionary = _she.command_state()
	_check(available.phase == "pull" and available.reason == "" and available == _she.command_state()
		and before_pull == [victim.global_position, victim.receiver.health, victim.get_state_label(), _she._sign_left],
		"reading a valid PULL neither yanks the body nor shows a refusal sign")
	_check(await _press() == "pull", "second press is PULL")
	var spent: Dictionary = _she.command_state()
	_check(spent.phase == "spent" and spent.reason == "PULL SPENT" and spent.seconds_left > 0.0
		and spent.seconds_left < available.seconds_left, "SPENT counts down what is left of the active zone")
	await _frames(20)
	_check(victim.global_position.distance_to(centre) < 1.0, "the pulled body lands at the centre (%.2f m)" % victim.global_position.distance_to(centre))
	_check(victim.receiver.health == victim.receiver.max_health and _she.command() == "not_ready", "unhurt, and one pull a zone")
	# Refusals spend nothing.
	await _reset()
	var elite: Node3D = _room.spawn(Room.ELITE, Vector3(0.0, 0.0, -3.0), true)
	await _frames(20)
	_key(KEY_Q, true)
	await _press()
	await _until_phase(AshGardenStillZone.Phase.ACTIVE)
	var at := elite.global_position
	_check(_she.command_state().reason == "TOO HEAVY", "the HUD names the elite's refusal")
	_check(await _press() == "refused" and elite.global_position.distance_to(at) < 0.1 and elite.get_state_label() != "broken", "an elite is refused and never staggered")
	_check(absf(elite.status.speed_scale() - _zone_def.enemy_speed_scale) < 0.001, "the elite is slowed instead (%.2f)" % elite.status.speed_scale())
	_check(not _held_edge(elite), "the slowed elite has no held edge")
	elite.status.set_external_slow(&"other", 0.5)
	_check(absf(elite.status.speed_scale() - _zone_def.enemy_speed_scale) < 0.001, "two slows: the stronger wins")
	await _until_phase(AshGardenStillZone.Phase.CRACK)
	await _frames(2)
	_check(elite.status.speed_scale() == 0.5, "hers lifts and the other stays")
	elite.status.clear_external_slow(&"other")
	# A caster pulled on the raised floor stays on it.
	var high := Vector3(6.0, Room.PLATFORM_Y, -5.0)
	await _reset(high, Vector3.FORWARD)
	var anchor: Node3D = _room.spawn(Room.GRUNT, high + Vector3(0, 0, -3.0), true)
	await _frames(3)
	await _press()
	centre = _zone().global_position
	_check(absf(centre.y - Room.PLATFORM_Y) < 0.05, "the zone lies on the raised floor (y %.2f)" % centre.y)
	await _until_phase(AshGardenStillZone.Phase.ACTIVE)
	anchor.global_position = Vector3(-10.0, 0.0, 10.0)
	var caster: Node3D = _room.spawn(Room.CASTER, Vector3(3.0, Room.PLATFORM_Y, -10.0))
	_room.place(high, caster.global_position - high)
	_key(KEY_Q, true)
	await _frames(8)
	var outcome: String = await _press()
	var lowest := caster.global_position.y
	for i in 30:
		lowest = minf(lowest, caster.global_position.y)
		await physics_frame
	_check(outcome == "pull" and absf(lowest - Room.PLATFORM_Y) < 0.05, "a pulled caster keeps its floor (%s, y %.2f)" % [outcome, lowest])

## A very fast bolt across the whole diameter, shots gone at the crack, and True Issen later.
func _shots_and_elite() -> void:
	await _reset(Vector3(0.0, 0.0, 0.0))
	await _press()
	await _until_phase(AshGardenStillZone.Phase.ACTIVE)
	_check(_she.command_state().phase == "pull" and _she.command_state().reason == "AIM AT FOE",
		"an active zone still needs a selected foe")
	var centre := _zone().global_position
	var caster: Node3D = _room.spawn(Room.CASTER, Vector3(-10.0, 0.0, -10.0))
	caster.set_physics_process(false)
	var health: float = _player.health
	var fast := AshCasterBolt.spawn(_arena, caster, _player, centre + Vector3(-9.0, 0.0, 0.0), Vector3.RIGHT, caster.tuning, 0.0)
	fast.velocity = Vector3.RIGHT * 900.0
	var slow := AshCasterBolt.spawn(_arena, caster, _player, centre + Vector3(-8.0, 0.0, 0.5), Vector3.RIGHT, caster.tuning, 0.0)
	await _frames(30)
	_check(is_instance_valid(fast) and AshGardenStillZone.is_held(fast) and absf(fast.global_position.x - centre.x + 5.0) < 0.05, "a 900 m/s bolt stops at the near rim")
	_check(is_instance_valid(slow) and AshGardenStillZone.is_held(slow), "so does an ordinary one")
	await _until_phase(AshGardenStillZone.Phase.CRACK)
	await _frames(3)
	_check(not is_instance_valid(fast) and not is_instance_valid(slow) and _player.health == health, "the crack removes them; none flies on")
	caster.set_physics_process(true)

func _pause_death_reuse() -> void:
	await _reset()
	var a: Node3D = _room.spawn(Room.GRUNT, Vector3(0.5, 0.0, -3.0))
	await _frames(3)
	await _press()
	await _until_phase(AshGardenStillZone.Phase.ACTIVE)
	await _frames(20)
	var age := _zone().age_ticks
	paused = true
	await _frames(300)
	_check(_zone().age_ticks == age and a.get_state_label() == "stagger", "300 paused frames spend nothing of the zone")
	paused = false
	# Killed while held, then the pooled body comes back.
	var id: int = a.stable_id
	a.receiver.apply_damage({"damage": 999.0, "style_event": "katana_heavy"})
	await _frames(100)
	var back: Node3D = _room.spawn(Room.GRUNT, Vector3(-9.0, 0.0, 9.0), true)
	await _frames(3)
	_check(back.stable_id != id and back.get_state_label() != "stagger" and back.status.speed_scale() == 1.0, "a reused body comes back clean (%s)" % back.get_state_label())
	_check(not _held_edge(back), "the pooled body has no held edge after reuse")
	# Retry mid-zone.
	var b: Node3D = _room.spawn(Room.GRUNT, Vector3(-0.5, 0.0, -3.0))
	await _frames(3)
	_check(b.get_state_label() == "stagger", "a newcomer is held")
	_she.clear()
	await _frames(2)
	_check(not is_instance_valid(_zone()) and _she.recharge_ratio() == 1.0 and b.get_state_label() != "stagger", "clear() mid-zone: gone, let go, ready")
	_she.hushed = true
	var hushed: Dictionary = _she.command_state()
	_check(hushed.phase == "hushed" and hushed.reason == "MARK THE KNOT" and hushed.seconds_left == 0.0
		and _she.command() == "refused", "the last knot takes priority over a ready STILL")
	_she.hushed = false
	_check(_she.command_state().phase == "still" and _she.command_state().reason == "", "unhushing reveals the same ready state")
	# Recharge does not run while paused.
	await _press()
	await _until_phase(AshGardenStillZone.Phase.CRACK)
	await _frames(40)
	var ratio: float = _she.recharge_ratio()
	paused = true
	await _frames(300)
	_check(_she.recharge_ratio() == ratio, "nor of the recharge")
	paused = false
	# Kane dies mid-pull.
	await _reset()
	b = _room.spawn(Room.GRUNT, Vector3(0.0, 0.0, -3.0), true)
	await _frames(3)
	await _press()
	await _until_phase(AshGardenStillZone.Phase.ACTIVE)
	var victim: Node3D = _room.spawn(Room.GRUNT, Vector3(6.0, 0.0, -3.0), true)
	_room.place(Vector3(3.5, 0.0, -0.5), Vector3(1.0, 0.0, -1.0))
	_key(KEY_Q, true)
	await _frames(8)
	_check(await _press() == "pull", "pulling")
	_player.receive_enemy_attack({"damage": 9999.0, "attacker_position": victim.global_position, "attacker_id": victim.stable_id, "unblockable": true, "attack": "test"})
	await _frames(20)
	_check(_player.is_dead() and not is_instance_valid(_zone()) and victim.get_state_label() != "stagger" and _she.command() == "refused",
		"Kane dying mid-pull ends the zone and her command")
	_check(_she.command_state().phase == "hushed" and _she.command_state().reason == "KANE DOWN",
		"the HUD cannot offer a command after Kane falls")
	_arena.dead = false

## The elite's cue inside the zone: the True Issen still answers it, and the zone still lasts its 180 logical ticks.
func _true_issen() -> void:
	await _reset()
	var elite: Node3D = _room.spawn(Room.ELITE, Vector3(0.0, 0.0, -2.0))
	var seen: Array = []
	_player.issen_performed.connect(func(kind: String, _t: Node) -> void: seen.append(kind))
	for i in 300:
		if elite.get_state_label() in ["windup", "sweep", "lunge"]:
			break
		await physics_frame
	await _press()
	await _until_phase(AshGardenStillZone.Phase.ACTIVE)
	var logical := 0.0
	var frames := 0
	var slowed := false
	var pressed := false
	while is_instance_valid(_zone()) and _zone().phase == AshGardenStillZone.Phase.ACTIVE and frames < 900:
		if not pressed and bool(elite.get_threat().get("in_cue", false)):
			pressed = true
			_tap(KEY_F)
		slowed = slowed or Engine.time_scale < 1.0
		await physics_frame
		logical += root.get_physics_process_delta_time() * 60.0
		frames += 1
	_check(seen.has("true") and slowed, "True Issen answers the slowed elite (%s)" % str(seen))
	_check(absf(logical - 180.0) <= 3.0 and frames > 190, "the zone lasts 180 logical ticks through the slow motion (%.1f in %d frames)" % [logical, frames])
	await _frames(90)

func _follow_motion() -> void:
	var floor_at := Vector3(-2.0, 0.0, 3.0)
	var motor: CharacterBody3D = _player.motor
	var anim: AnimationPlayer = _she._body.get("animation_player")
	for scale: float in [1.0, 0.25]:
		Engine.time_scale = scale
		for clip: String in ["Walk", "Jog_Fwd"]:
			await _reset(floor_at)
			var feet := motor.global_position + Vector3.DOWN * AshPlayerAerial.STAND_HEIGHT
			var goal := _she._stand_spot(motor, feet)
			var outward := AshGardenShape.flat_dir(goal - feet)
			var start := goal + outward * (1.2 if clip == "Walk" else 3.5)
			var heading := AshGardenShape.yaw_of(-outward)
			_she.global_position = start
			_she.rotation.y = heading + PI / 2.0
			await _frames(1)
			var forward_error := absf(wrapf(_she.rotation.y - heading, -PI, PI))
			var step := _she.global_position.distance_to(start)
			var tuning := AshCompanionKagari.TUNING
			var pace: float = tuning.walk_speed_mps if clip == "Walk" else tuning.run_speed_mps
			_check(absf(step - pace * scale / AshGardenClock.PER_SECOND) < 0.001 and forward_error < PI / 2.0 - 0.01,
				"%s turns at %.2fx after a %.4f m step (heading error %.2f degrees)" % [clip, scale, step, rad_to_deg(forward_error)])
			_check(anim.current_animation == clip and _she._body._clip == clip,
				"%s uses the body transition path at %.2fx" % [clip, scale])
	Engine.time_scale = 1.0
	await _reset(Vector3(-6.0, 0.0, 6.0))
	_key(KEY_W, true)
	var switches := 0
	var last_gait := &""
	var measured := 0
	for i in 100:
		await physics_frame
		if i < 25 or _she._pose not in [&"walk", &"run"]:
			continue
		if last_gait != &"" and _she._pose != last_gait:
			switches += 1
		last_gait = _she._pose
		measured += 1
	_key(KEY_W, false)
	_check(measured >= 65 and switches <= 2,
		"steady Kane travel holds Kagari's gait (%d switches over %d moving frames)" % [switches, measured])

func _follow_and_arrow() -> void:
	await _reset(Vector3(-6.0, 0.0, 6.0))
	_check(_she.global_position.distance_to(Vector3(-6.0, 0.0, 6.0)) < 3.5, "she stands beside him")
	_key(KEY_W, true)
	await _frames(70)
	_key(KEY_W, false)
	await _frames(70)
	var kane: Vector3 = _player.motor.global_position + Vector3.DOWN * AshPlayerAerial.STAND_HEIGHT
	var gap := _she.global_position.distance_to(kane)
	_check(gap > 1.2 and gap < 4.0 and absf(_she.global_position.y - kane.y) < 0.1, "and follows at a distance (%.2f m)" % gap)
	var at := kane + Vector3(2.0, 4.0, -5.0)
	_room.arrows_landed.clear()
	_she.shoot_at(at)
	await _frames(45)
	_check(_room.arrows_landed == ([at] as Array[Vector3]), "her arrow lands where it was sent")
