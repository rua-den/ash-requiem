extends "res://tests/playtest/support/r2_training_harness.gd"
## Explicit Training RAM selection through the real player/catalog. Manual seam hooks until T13.
## Geometry fixtures freeze actors but still use the real input, overlap, receiver and reaction.
## Live witnesses do not refill vitality, force state, trigger synthetic hits or claim human balance.

const SEED := 61
const EPITAPH_PATH := "res://game/weapons/katana/skills/r2_alternate.tres"
const SEAM_PATH := "res://game/weapons/katana/skills/r2_epitaph_seam.gd"
const TUNING_PATH := "res://game/weapons/katana/skills/r2_epitaph_tuning.tres"
const ANVIL_PATH := "res://game/weapons/gauntlets/skills/r2_alternate.tres"
const EPITAPH := &"katana_epitaph_cut"
const ANVIL := &"gauntlets_anvil_gate"
const SHIELD := preload("res://game/campaign/veyr/logic/shield.tscn")
const VARKHAN := preload("res://game/campaign/maps/map_two_boss.tscn")

var _seam: Variant
var _hits: Array[Dictionary] = []
var _hit_observations: Array[Dictionary] = []
var _casts: Array[StringName] = []
var _held: Dictionary = {}

func _run() -> void:
	IsolatedUserConfig.begin("r2_precision_alternates")
	InputSettings.reset_to_defaults()
	_check(CharacterRegistry.select(&"ronin"), "isolated Kane")
	var progression_before := _progression()
	var ready := true
	for path: String in [EPITAPH_PATH, SEAM_PATH, TUNING_PATH, ANVIL_PATH]:
		var found := ResourceLoader.exists(path)
		_check(found, "authored alternate asset exists: " + path)
		ready = ready and found
	if not ready:
		IsolatedUserConfig.end()
		_finish("R2_PRECISION_ALTERNATES_SMOKE")
		return
	_resources()
	await _flank_control()
	await _flank_consume()
	await _single_mark()
	await _zero_receipt()
	for scenario: String in ["front", "reverse", "other_target", "wall", "broken", "airborne", "getup", "expiry", "recycled", "death", "disabled", "arena_exit", "swap", "whiff"]:
		await _negative(scenario)
	await _no_mark()
	await _reach_comparator()
	await _anvil_geometry(false)
	await _anvil_geometry(true)
	await _anvil_blocked()
	await _anvil_break()
	await _shield(false)
	await _shield(true)
	await _live_epitaph()
	_check(_progression() == progression_before, "no economy, records or Mastery file changes across prototype cases")
	IsolatedUserConfig.end()
	_finish("R2_PRECISION_ALTERNATES_SMOKE")

func _progression() -> Dictionary:
	var found := {}
	for path: String in [SkillProfile.config_path, AshWeaponMastery.save_path, RunRecords.config_path]:
		found[path] = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
	return found

func _resources() -> void:
	for row: Array in [[&"katana", EPITAPH, EPITAPH_PATH], [&"gauntlets", ANVIL, ANVIL_PATH]]:
		var def := WeaponRegistry.get_def(row[0])
		var skill := AshR2SkillCatalog.load_alternate(def)
		_check(skill != null and skill.id == row[1] and skill.resource_path == row[2], "catalog validates exact resource " + String(row[1]))
		if skill == null:
			continue
		var action := skill.action
		_check(action.payload.size() == 7 and action.requires_world_clear and action.movement_distance_m == 0.0
			and action.source_constraint == CombatAction.SourceConstraint.GROUND and action.destination_constraint == CombatAction.DestinationConstraint.GROUND
			and skill.radius_m == 0.0 and not action.whiff_cancelable and is_equal_approx(action.hit_cancel_delay, 0.1),
			"real grounded stationary lane, no early whiff escape or extra authored payload")
		_check(AshR2SkillCatalog.resolve(def, 0, row[1]).id == AshSkillSet.for_weapon(def).a.id
			and AshR2SkillCatalog.resolve(def, 1, row[1]).id == row[1], "exclusive B; original A")
	_check(AshR2SkillCatalog.load_alternate(WeaponRegistry.get_def(&"katana")).cooldown_ticks == 120
		and AshR2SkillCatalog.load_alternate(WeaponRegistry.get_def(&"gauntlets")).cooldown_ticks == 120, "both alternates have a two-second base cooldown")

func _open(weapon: StringName, choice: StringName, geometry := true, swap_weapon := false) -> void:
	var ids: Array[StringName] = [weapon]
	if swap_weapon:
		ids.append(&"gauntlets")
	await _open_prototype(ids, {weapon: choice} if choice != &"" else {}, SEED, geometry)
	_place_player(Vector3.ZERO)
	_check(AshR2TrainingSession.active_for_player(_player) and _player.skills.weapon_damage_mult() == 1.0,
		"explicit prototype, no power")
	_hits.clear()
	_hit_observations.clear()
	_casts.clear()
	_held.clear()
	_player.melee_hits_confirmed.connect(func(_action: CombatAction, events: Array[Dictionary]) -> void:
		for event: Dictionary in events:
			_hits.append(event)
			_hit_observations.append({"tick": _player.physics_tick, "mark": _seam.snapshot() if _seam != null else {}, "event": event}))
	_player.skill_used.connect(func(_index: int, skill: AshSkillDef) -> void: _casts.append(skill.id))
	if choice == EPITAPH:
		var script := load(SEAM_PATH) as GDScript
		_seam = script.new()
		_seam.bind(_player)
		_player.melee_hitbox.set_r2_hit_hooks(Callable(_seam, "prepare"), Callable(_seam, "accepted"))

func _close() -> void:
	_steer(Vector3.ZERO)
	_player.melee_hitbox.clear_r2_hit_hooks()
	if _seam != null:
		_seam.clear()
	_seam = null
	await _close_arena()

func _tick_frames(count: int) -> void:
	for _i: int in count:
		await physics_frame
		if _prototype_geometry:
			for foe: Node in _arena.grunts.duplicate():
				if is_instance_valid(foe) and foe.has_method("_on_hit"):
					var receiver: HitReceiver = foe.get("receiver")
					receiver.drain_reactions(Callable(foe, "_on_hit"))
		if _seam != null:
			_seam.advance(_player.physics_tick)

func _settle(limit := 130) -> void:
	await _tick_frames(3)
	for _i: int in limit:
		if _player.is_neutral() or _player.is_dead():
			break
		await _tick_frames(1)

func _enemy(offset := Vector3(0, 0, -1.3), kind := &"elite") -> AshGrunt:
	var foe := _spawn_prototype_enemy(kind, offset) as AshGrunt
	await _tick_frames(3)
	return foe

func _cast_b() -> void:
	_tap(KEY_P)
	await _settle()

func _normal() -> Dictionary:
	var before := _hits.size()
	_tap(KEY_J)
	await _settle()
	return _hits[before] if _hits.size() > before else {}

func _mark(foe: AshGrunt) -> bool:
	return _seam != null and int(_seam.snapshot().get("receiver_id", -1)) == foe.receiver.receiver_id

func _start_mark(foe: AshGrunt) -> void:
	var health: float = foe.receiver.health
	var before: Vector3 = _player.motor.global_position
	await _cast_b()
	_check(_casts == [EPITAPH] and _hits.size() == 1 and health - foe.receiver.health == 25.0 and _mark(foe),
		"Epitaph key: actual 25 HP, one receipt, mark on same eligible elite")
	_check(_player.motor.global_position.distance_to(before) < 0.15 and _hits[0].is_read_only(),
		"Epitaph is planted and pays one immutable hit")

func _steer(world: Vector3) -> void:
	var dir := world.normalized()
	var x := dir.dot(_player.camera_right)
	var y := dir.dot(_player.camera_back)
	for pair: Array in [[KEY_D, x > 0.38], [KEY_A, x < -0.38], [KEY_S, y > 0.38], [KEY_W, y < -0.38]]:
		if _held.get(pair[0], false) != pair[1]:
			_held[pair[0]] = pair[1]
			_key(pair[0], pair[1])

func _walk(at: Vector3) -> void:
	for _i: int in 35:
		var offset: Vector3 = (at - _player.motor.global_position) * Vector3(1, 0, 1)
		if offset.length() < 0.15:
			break
		_steer(offset)
		await _tick_frames(1)
	_steer(Vector3.ZERO)

func _walk_flank(foe: AshGrunt) -> void:
	var target := foe.global_position
	await _walk(Vector3(target.x + 1.3, 0, _player.motor.global_position.z))
	await _walk(target + Vector3(1.3, 0, 0))
	# A short native directional input faces the target before the normal strike.
	_steer(_offset(foe))
	await _tick_frames(7)
	_steer(Vector3.ZERO)
	_check(absf(_offset(foe).normalized().dot(Vector3.FORWARD)) <= 0.5, "walked to actual lateral position")

var _control_loss := 0.0
var _control_gain := 0.0

func _flank_control() -> void:
	await _open(&"katana", EPITAPH)
	var foe := await _enemy() as AshElite
	await _start_mark(foe)
	_seam.clear() # matching no-mark control, same cast, health, posture, walk and subsequent input
	await _walk_flank(foe)
	var hp := foe.receiver.health
	var posture := foe.posture
	var event := await _normal()
	_control_loss = hp - foe.receiver.health
	_control_gain = foe.posture - posture
	_check(not event.is_empty() and _control_loss > 0.0 and _control_gain > 0.0, "matching no-mark flank has ordinary damage/posture")
	print("R2_PRECISION_CONTROL HP=", _control_loss, " posture=", _control_gain)
	await _close()

func _flank_consume() -> void:
	await _open(&"katana", EPITAPH)
	var foe := await _enemy() as AshElite
	await _start_mark(foe)
	await _walk_flank(foe)
	_check(_mark(foe), "mark still alive after native walk")
	var hp := foe.receiver.health
	var posture := foe.posture
	var count: int = foe.receiver.hit_count
	var expires: int = _seam.snapshot().expires_tick
	var event := await _normal()
	var observation: Dictionary = _hit_observations.back()
	_check(int(observation.tick) < expires and observation.mark.is_empty() and event.get("r2_epitaph_consume") != null,
		"seam consumed at receipt before expiry, not merely timed out during recovery")
	print("R2_PRECISION_FLANK_RECEIPT tick=", observation.tick, " expires=", expires, " event=", event, " posture=", foe.posture)
	_check(not event.is_empty() and foe.receiver.hit_count == count + 1 and hp - foe.receiver.health == _control_loss
		and is_equal_approx(foe.posture - posture, _control_gain + 30.0) and not _mark(foe),
		"same normal hit, no extra damage/receipt, +30 posture, consumes once")
	var first_posture := foe.posture
	var second := await _normal()
	_check(not second.is_empty() and not second.has("r2_epitaph_consume") and foe.posture <= first_posture + _control_gain + 0.001,
		"repeat normal hit no extra posture bonus")
	print("R2_PRECISION_FLANK first_HP=", _control_loss, " first_posture_gain=", event.get("posture_gain"), " mark=", _seam.snapshot())
	await _close()

## Two eligible real actors in the same short cut; ordered receipt can select only one seam.
func _single_mark() -> void:
	await _open(&"katana", EPITAPH)
	var first := await _enemy(Vector3(-0.2, 0, -1.3))
	var second := await _enemy(Vector3(0.2, 0, -1.3))
	await _cast_b()
	_check(_hits.size() == 2 and first.receiver.hit_count == 1 and second.receiver.hit_count == 1
		and first.receiver.receiver_id < second.receiver.receiver_id and _mark(first) and not _mark(second),
		"one cast, first sorted eligible receiver only, no second seam")
	await _close()

## A zero-payload negative fixture through the actual Hitbox and receiver, not a fabricated accepted callback.
## The ordinary positive key route above is the payoff witness.
func _zero_receipt() -> void:
	await _open(&"katana", EPITAPH)
	var foe := await _enemy() as AshElite
	await _start_mark(foe)
	await _place_flank(foe)
	var base: CombatAction
	for action: CombatAction in _player.action_runner.actions:
		if action.action_id == &"light_opener":
			base = action.duplicate() as CombatAction
			break
	var zero_payload := base.payload.duplicate(true)
	zero_payload[&"damage"] = 0.0
	base.payload = zero_payload
	var hp := foe.receiver.health
	var events: Array[Dictionary] = _player.melee_hitbox.step_hit(base, {"instance_id": 991, "elapsed_seconds": 0.15},
		_player.motor.global_position, Vector3.LEFT)
	await _tick_frames(1)
	_check(events.size() == 1 and foe.receiver.health == hp and _mark(foe) and not events[0].has("r2_epitaph_consume"),
		"zero-HP real receiver receipt cannot spend or enrich the seam")
	await _close()

func _place_flank(foe: AshGrunt) -> void:
	_place_player(foe.global_position + Vector3(1.3, 0, 0), Vector3.LEFT)
	await _tick_frames(2)

func _wall(at: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	_arena.add_child(wall)
	wall.global_position = at
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	wall.add_child(collision)
	await _tick_frames(3)

func _negative(scenario: String) -> void:
	await _open(&"katana", EPITAPH, true, scenario == "swap")
	var foe := await _enemy() as AshElite
	if scenario == "death":
		foe.receiver.health = 30.0 # clearly labeled frozen near-death fixture; ordinary front attack must finish it
	await _start_mark(foe)
	match scenario:
		"expiry":
			await _tick_frames(121)
			_check(not _mark(foe), "mark expires")
		"recycled":
			var old_id: int = foe.receiver.receiver_id
			_arena.despawn_enemy(foe)
			var replacement := await _enemy()
			_check(replacement.receiver.receiver_id != old_id and _seam.snapshot().is_empty(),
				"recycled life never inherits mark")
		"disabled":
			foe.enabled = false
			await _tick_frames(1)
			_check(_seam.snapshot().is_empty(), "disabled target identity cannot retain a mark")
		"arena_exit":
			_arena.queue_free()
			_check(_seam.snapshot().is_empty(), "queued arena exit cannot expose old seam")
		"swap":
			_tap(KEY_TAB)
			await _tick_frames(30)
			_check(_player.active_weapon().id == &"gauntlets" and _seam.snapshot().is_empty(), "accepted swap clears")
		"other_target":
			var other := await _enemy(Vector3(0, 0, -6.7))
			_place_player(other.global_position + Vector3(1.3, 0, 0), Vector3.LEFT)
			await _tick_frames(2)
			var event := await _normal()
			_check(not event.is_empty() and event.receiver_id == other.receiver.receiver_id and _mark(foe)
				and not event.has("r2_epitaph_consume"), "different real target no consume")
		"death":
			await _normal()
			await _tick_frames(2)
			_check(foe.is_dead() and _seam.snapshot().is_empty(), "ordinary front kill removes mark")
		"whiff":
			_place_player(Vector3(9, 0, 9), Vector3.FORWARD)
			await _tick_frames(2)
			_check((await _normal()).is_empty() and _mark(foe), "harmless whiff preserves unexpired mark")
		_:
			if scenario == "reverse":
				_place_player(foe.global_position + Vector3(0, 0, -1.3), Vector3.BACK)
				await _tick_frames(2)
			elif scenario != "front":
				await _place_flank(foe)
			if scenario == "wall":
				await _wall(Vector3(foe.global_position.x + 0.65, 0.9, foe.global_position.z), Vector3(0.1, 1.6, 3.0))
			if scenario in ["broken", "airborne", "getup"]:
				foe.state = {"broken": AshGrunt.State.STAGGER, "airborne": AshGrunt.State.AIRBORNE, "getup": AshGrunt.State.GETUP}[scenario]
			var hp := foe.receiver.health
			var event := await _normal()
			_check(not event.is_empty() and hp > foe.receiver.health and _mark(foe)
				and not event.has("r2_epitaph_consume"), scenario + ": real ordinary HP hit, no bonus/consume")
			print("R2_PRECISION_NEGATIVE ", scenario, " damage=", hp - foe.receiver.health, " mark=", _seam.snapshot())
	await _close()

func _boss(scene: PackedScene, at: Vector3, live: bool) -> AshElite:
	var foe := _arena._spawn_grunt(scene, at) as AshElite
	foe.rotation.y = PI
	foe.set_physics_process(live)
	await _tick_frames(3)
	return foe

func _no_mark() -> void:
	for role: String in ["wall", "grunt", "boss", "raised_shield", "miss"]:
		await _open(&"katana", EPITAPH)
		var foe: AshGrunt
		match role:
			"grunt": foe = await _enemy(Vector3(0, 0, -1.3), &"grunt")
			"boss": foe = await _boss(VARKHAN, Vector3(0, 0, -1.7), false)
			"raised_shield": foe = await _boss(SHIELD, Vector3(0, 0, -1.4), false)
			"miss": foe = await _enemy(Vector3(0, 0, -4.2))
			_: foe = await _enemy()
		if role == "wall":
			await _wall(Vector3(0, 0.9, -0.6), Vector3(3.0, 1.6, 0.1))
		var hp := foe.receiver.health
		await _cast_b()
		_check(_casts == [EPITAPH] and _seam.snapshot().is_empty(), role + ": no seam")
		if role in ["wall", "miss", "raised_shield"]:
			_check(foe.receiver.health == hp, role + ": zero HP")
		else:
			_check(foe.receiver.health < hp, role + ": ordinary eligible damage, no mark")
		await _close()

func _reach_comparator() -> void:
	await _open(&"katana", &"")
	var foe := await _enemy(Vector3(0, 0, -3.8))
	var hp := foe.receiver.health
	await _cast_b()
	_check(_casts == [&"katana_single_point"] and hp - foe.receiver.health == 50.0
		and -_player.motor.global_position.z > 1.5, "original Single Point wins distant lunge opening")
	await _close()

func _anvil_geometry(quake: bool) -> void:
	await _open(&"gauntlets", &"" if quake else ANVIL)
	var front := await _enemy(Vector3(0, 0, -1.6)) as AshElite
	var flank := await _enemy(Vector3(2.4, 0, 0)) as AshElite
	var rear := await _enemy(Vector3(0, 0, 2.4)) as AshElite
	var hp := front.receiver.health
	await _cast_b()
	_check(_casts == [&"gauntlets_quake" if quake else ANVIL] and hp > front.receiver.health, "native Moon skill front payoff")
	if quake:
		_check(flank.receiver.hit_count == 1 and rear.receiver.hit_count == 1, "original Quake wins surround")
	else:
		_check(flank.receiver.hit_count == 0 and rear.receiver.hit_count == 0 and front.posture == 45.0
			and hp - front.receiver.health == 25.0, "Anvil narrow lane; ordinary elite resistance and explicit 45 posture")
		# A real second ordinary heavy after lawful recovery (no direct posture mutation).
		_check(_player.is_neutral(), "Anvil finishes commitment")
	print("R2_PRECISION_MOON quake=", quake, " front HP=", hp - front.receiver.health, " posture=", front.posture,
		" rear hits=", rear.receiver.hit_count, " flank hits=", flank.receiver.hit_count)
	await _close()

func _anvil_blocked() -> void:
	await _open(&"gauntlets", ANVIL)
	var target := await _enemy(Vector3(0, 0, -1.8)) as AshElite
	await _wall(Vector3(0, 0.9, -0.75), Vector3(3, 1.6, 0.1))
	var hp := target.receiver.health
	await _cast_b()
	_check(target.receiver.health == hp and target.posture == 0.0 and target.receiver.hit_count == 0, "Anvil wall blocks actual damage/posture")
	await _close()

## Actual A then B builds natural posture to the break. A real released heavy follows only after commitment.
func _anvil_break() -> void:
	await _open(&"gauntlets", ANVIL)
	var foe := await _enemy(Vector3(0, 0, -1.6)) as AshElite
	_tap(KEY_SEMICOLON)
	await _settle()
	_check(_casts == [&"gauntlets_armor_break"] and foe.posture == 70.0 and not foe.is_broken(),
		"original Armor Break earns 70 posture, no premature break")
	await _cast_b()
	_check(_casts == [&"gauntlets_armor_break", ANVIL] and foe.posture == 100.0 and foe.is_broken(),
		"Anvil builds a genuine posture break from previous actual A payoff")
	var hp := foe.receiver.health
	var hits: int = foe.receiver.hit_count
	_key(KEY_K, true)
	await _tick_frames(3)
	_key(KEY_K, false)
	await _settle()
	_check(foe.receiver.health < hp and foe.receiver.hit_count == hits + 1, "lawful ordinary heavy after genuine break")
	print("R2_PRECISION_BREAK heavy HP=", hp - foe.receiver.health, " hits=", foe.receiver.hit_count)
	await _close()

func _shield(live: bool) -> void:
	await _open(&"gauntlets", ANVIL, not live)
	var foe := await _boss(SHIELD, Vector3(0, 0, -1.7), live)
	var hp := foe.receiver.health
	if live:
		var ready := false
		for frame: int in 450:
			if _player.is_dead():
				break
			var threat := foe.get_threat()
			if foe.state == AshGrunt.State.RECOVERY and _offset(foe).length() <= 2.5 and _player.is_neutral():
				ready = true
				_steer(Vector3.ZERO)
				break
			if bool(threat.get("threatening", false)) and float(threat.seconds_to_strike) < 0.35 and _player.is_neutral():
				_steer(-_offset(foe))
				_tap(KEY_F)
			else:
				_steer(_offset(foe) if _offset(foe).length() > 1.65 else Vector3.ZERO)
			await _tick_frames(1)
		_steer(Vector3.ZERO)
		_check(ready, "live shield opens naturally")
	await _cast_b()
	if not live:
		_check(foe.receiver.health == hp and foe.posture == 0.0 and foe.receiver.hit_count > 0
			and foe.receiver.last_event.get("shield_blocked", false), "raised front shield actually accepts a zero HP/posture hit")
	else:
		_check(foe.receiver.health < hp and foe.posture > 0.0, "live exposed shield receives legitimate Anvil damage/posture")
	print("R2_PRECISION_SHIELD live=", live, " loss=", hp - foe.receiver.health, " posture=", foe.posture, " Kane HP=", _player.health)
	await _close()

func _live_epitaph() -> void:
	await _open(&"katana", EPITAPH, false)
	var foe := await _enemy(Vector3(0, 0, -1.4)) as AshElite
	var hp := foe.receiver.health
	var saw_threat := false
	var tried := false
	for frame: int in 480:
		if _player.is_dead() or foe.is_dead():
			break
		var threat := foe.get_threat()
		saw_threat = saw_threat or bool(threat.get("threatening", false))
		if not tried and foe.state == AshGrunt.State.RECOVERY and _offset(foe).length() < 1.9 and _player.is_neutral():
			_steer(Vector3.ZERO)
			_tap(KEY_P)
			tried = true
		elif bool(threat.get("threatening", false)) and float(threat.seconds_to_strike) < 0.3 and _player.is_neutral():
			_steer(-_offset(foe))
			_tap(KEY_F)
		elif not _player.skills.running():
			_steer(_offset(foe) if _offset(foe).length() > 1.45 else Vector3.ZERO)
		else:
			_steer(Vector3.ZERO)
		await _tick_frames(1)
		if tried and _mark(foe):
			break
	_steer(Vector3.ZERO)
	_check(saw_threat and tried and _casts.has(EPITAPH) and hp > foe.receiver.health, "bounded native elite: actual telegraph, skill and HP loss")
	print("R2_PRECISION_LIVE_EPI HP=", hp - foe.receiver.health, " mark=", _seam.snapshot(), " Kane HP=", _player.health, " outcome bounded")
	await _close()
