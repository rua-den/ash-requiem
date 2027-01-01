extends "res://tests/playtest/support/r2_training_harness.gd"
## Manual T8 hook installation only until T13 integration. All damage comes from
## actual player input and native hitbox/receiver. Geometry fixtures freeze brains
## before a cast, then ordinary actor reaction/motion runs in the physics world.

const SEED := 61
const EFFECT_PATH := "res://game/weapons/chain_whip/skills/r2_reave_effect.gd"
const ALT_ID := &"chain_whip_reave_line"
const CAST_ID := &"chain_whip_skill_reave_line_r2"
const VARKHAN := preload("res://game/campaign/maps/map_two_boss.tscn")
const PUPPET := preload("res://game/campaign/morthis/foes/puppet_grunt.tscn")
const IDS: Array[StringName] = [&"chain_whip", &"bow"]
var _effect: RefCounted
var _hits: Array[Dictionary] = []
var _samples: Dictionary = {}
var _targets: Array[Node3D] = []
var _used: Array[StringName] = []

func _run() -> void:
	var alt := AshR2SkillCatalog.load_alternate(WeaponRegistry.get_def(&"chain_whip"))
	if alt == null or not ResourceLoader.exists(EFFECT_PATH):
		_check(false, "native Reave Line resource/effect missing")
		_finish("R2_REAVE_LINE_SMOKE")
		return
	IsolatedUserConfig.begin("r2_reave")
	InputSettings.reset_to_defaults()
	await _alignment()
	await _live_alignment()
	await _cap_and_center()
	await _world_blocked_contact()
	await _blocked_alignment("wall")
	await _blocked_alignment("occupied")
	await _blocked_alignment("floor")
	await _lifecycle()
	await _interrupt_motion()
	await _stale_session()
	await _lethal_hit()
	await _exclusions()
	await _original_cyclone()
	IsolatedUserConfig.end()
	_finish("R2_REAVE_LINE_SMOKE")


func _open(live := false) -> void:
	_hits.clear()
	_samples.clear()
	_targets.clear()
	_used.clear()
	await _open_prototype(IDS, {&"chain_whip": ALT_ID}, SEED, not live)
	_place_player(Vector3.ZERO)
	var script := load(EFFECT_PATH) as GDScript
	_effect = script.new()
	_effect.bind(_player)
	_player.melee_hitbox.set_r2_hit_hooks(_effect.prepare, _effect.accepted)
	_player.skill_used.connect(func(_index: int, skill: AshSkillDef) -> void: _used.append(skill.id))
	_player.melee_hits_confirmed.connect(func(action: CombatAction, events: Array[Dictionary]) -> void:
		if action.action_id == CAST_ID:
			for event: Dictionary in events:
				_hits.append(event.duplicate(true)))
	await _frames(3)


func _close() -> void:
	_player.melee_hitbox.clear_r2_hit_hooks()
	_effect.clear()
	_effect = null
	await _close_arena()


func _spawn(kind: StringName, at: Vector3) -> Node3D:
	var foe := _spawn_prototype_enemy(kind, at)
	_targets.append(foe)
	return foe


func _receiver(foe: Node3D) -> HitReceiver:
	return foe.get_node("HitReceiver") as HitReceiver


func _cast() -> void:
	await _frames(3)
	# Held movement fixes cast-facing world -Z; release before another action.
	_key(KEY_W, true)
	_key(KEY_D, true)
	_tap(KEY_P)
	await _frames(2)
	_key(KEY_W, false)
	_key(KEY_D, false)
	for i: int in 40:
		await physics_frame
		if not _hits.is_empty():
			break
	_check(_used == [ALT_ID], "actual key casts selected Reave Line")


func _start_reactions() -> void:
	for foe: Node3D in _targets:
		if not is_instance_valid(foe):
			continue
		var receiver := _receiver(foe)
		receiver.drain_reactions(Callable(foe, "_on_hit"))
		if foe is AshGrunt:
			foe.practice_dummy = true
		elif foe is AshCaster:
			foe.practice_stationary = true
		_samples[foe] = [foe.global_position]
		foe.set_physics_process(true)


func _trace(ticks: int) -> void:
	for t: int in ticks:
		await physics_frame
		for foe: Node3D in _targets:
			if is_instance_valid(foe) and _samples.has(foe):
				_samples[foe].append(foe.global_position)


func _moved(foe: Node3D) -> bool:
	for event: Dictionary in _hits:
		if int(event.get("receiver_id", -1)) == _receiver(foe).receiver_id:
			return event.has("r2_reave_goal")
	return false


func _alignment() -> void:
	await _open()
	var a := _spawn(&"grunt", Vector3(-1.0, 0, -1.8))
	var b := _spawn(&"caster", Vector3(1.0, 0, -3.2))
	var rear := _spawn(&"grunt", Vector3(0, 0, 2.0))
	var a0 := a.global_position
	var b0 := b.global_position
	var r0 := rear.global_position
	await _cast()
	_check(_receiver(a).hit_count == 1 and _receiver(b).hit_count == 1 and _receiver(rear).hit_count == 0, "front only, one actual hit per target")
	_check(_moved(a) and _moved(b) and not _moved(rear), "eligible only, two staggered depth bodies align")
	_start_reactions()
	await _trace(20)
	for foe: Node3D in [a, b]:
		var path: Array = _samples[foe]
		var before: Vector3 = path.front()
		var after: Vector3 = path.back()
		_check(absf(after.x) < absf(before.x) and absf(after.z - before.z) < 0.02, "lateral alignment preserves forward depth")
		_check(before.distance_to(after) <= 1.26, "bounded total travel")
		for i: int in range(1, path.size()):
			_check((path[i] as Vector3).distance_to(path[i-1]) <= 1.25 / 12.0 + 0.02, "no teleport per tick")
		_check(not foe.has_meta(&"chain_pulled"), "no Hook Pull soul metadata")
		_check(not foe._r2_reave_motion.active(), "movement expires after the bounded tick budget")
		print("R2_REAVE_TRACE ", JSON.stringify(path.map(func(pos: Vector3) -> Array: return [pos.x, pos.y, pos.z])))
	_check(_receiver(a).health < _receiver(a).max_health and _receiver(b).health < _receiver(b).max_health, "genuine health loss")
	_check(rear.global_position.distance_to(r0) < 0.02, "rear body remains untouched")
	_check(a.global_position.distance_to(b.global_position) >= 1.0, "aligned bodies do not overlap")
	_check(_arena.kills == 0 and _arena.souls.rules.souls.is_empty(), "nonlethal alignment adds no reward or kill")
	print("R2_REAVE_ALIGNMENT ", JSON.stringify({"a_before": str(a0), "a_after": str(a.global_position), "b_before": str(b0), "b_after": str(b.global_position), "hp": [_receiver(a).health, _receiver(b).health]}))
	# Actual switch to Jupiter; the normal paired Piercing Arrow is a fresh input.
	await _frames(45)
	_tap(KEY_TAB)
	await _frames(8)
	_check(_player.active_weapon().id == &"bow", "normal legal swap to Jupiter")
	var shooter: BowShooter = _player._weapons.slots[_player._active_slot].rig.shooter
	var fired := shooter.arrows_fired
	var hp_a := _receiver(a).health
	var hp_b := _receiver(b).health
	_key(KEY_W, true)
	_key(KEY_D, true)
	_tap(KEY_P)
	await _frames(2)
	_key(KEY_W, false)
	_key(KEY_D, false)
	await _frames(70)
	_check(_used.back() == &"bow_piercing" and shooter.arrows_fired == fired + 1, "fresh original Jupiter B actually releases one piercing arrow")
	_check(_receiver(a).health < hp_a and _receiver(b).health < hp_b, "real original piercing arrow finds both aligned targets on its held line")
	print("R2_REAVE_PIERCE hp_before=", [hp_a, hp_b], " hp_after=", [_receiver(a).health, _receiver(b).health])
	await _close()


func _live_alignment() -> void:
	await _open(true)
	var a := _spawn(&"grunt", Vector3(-1.0, 0, -2.8))
	var b := _spawn(&"caster", Vector3(1.0, 0, -3.2))
	var initial: Array[Vector3] = [a.global_position, b.global_position]
	await _cast()
	# No manual drain, dummy flags, refill or forced attack in this witness.
	await _frames(25)
	_check(_hits.size() > 0 and _receiver(a).health < _receiver(a).max_health, "live native opponent takes actual Reave damage")
	_check(_arena.grunts.size() == 2 and a.global_position.distance_to(b.global_position) >= 1.0 - 0.02, "live alignment has no refill or body overlap")
	print("R2_REAVE_LIVE ", JSON.stringify({"before": initial, "after": [a.global_position, b.global_position], "hits": _hits.size(),
		"moved": [_moved(a), _moved(b)], "hp": [_receiver(a).health, _receiver(b).health], "damage_taken": _player.max_health - _player.health}))
	await _close()


func _cap_and_center() -> void:
	await _open()
	var bodies: Array[Node3D] = [
		_spawn(&"grunt", Vector3(-0.9, 0, -1.3)),
		_spawn(&"grunt", Vector3(0.9, 0, -2.35)),
		_spawn(&"grunt", Vector3(-1.0, 0, -3.4)),
		_spawn(&"grunt", Vector3(1.25, 0, -3.4)),
	]
	await _cast()
	var reservations := 0
	for foe: Node3D in bodies:
		_check(_receiver(foe).hit_count == 1, "capped alignments do not drop legitimate hit")
		reservations += int(_moved(foe))
		print("R2_REAVE_CAP_BODY id=", _receiver(foe).receiver_id, " pos=", foe.global_position, " reserved=", _moved(foe))
	_check(reservations == 3 and not _moved(bodies[3]), "only three sorted eligible bodies reserve motion")
	_start_reactions()
	await _trace(20)
	for i: int in bodies.size():
		for j: int in range(i + 1, bodies.size()):
			var a: Array = _samples[bodies[i]]
			var b: Array = _samples[bodies[j]]
			for tick: int in mini(a.size(), b.size()):
				_check((a[tick] as Vector3).distance_to(b[tick]) >= 1.0 - 0.01, "no pair overlap at intermediate tick")
	print("R2_REAVE_CAP reserved=", reservations, " hits=", _hits.size())
	await _close()


func _world_blocked_contact() -> void:
	await _open()
	var center := _spawn(&"grunt", Vector3(0, 0, -1.8))
	var blocked := _spawn(&"grunt", Vector3(1.5, 0, -2.5))
	_wall(Vector3(0.9, 0.9, -1.3), Vector3(0.65, 1.8, 0.3))
	await _cast()
	_check(_receiver(center).hit_count == 1 and not _moved(center), "already centered receives only ordinary hit")
	_check(_receiver(blocked).hit_count == 0 and not _moved(blocked), "wall blocks actual contact and movement reservation")
	await _close()


func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	_arena.add_child(body)
	body.global_position = at
	return body


func _blocked_alignment(kind: String) -> void:
	await _open()
	var foe := _spawn(&"grunt", Vector3(1.3, 0, -2.4))
	var obstacle: Node3D
	if kind == "wall":
		# Lateral path only; direct player-to-original-target contact stays clear.
		obstacle = _wall(Vector3(0.1, 0.9, -2.4), Vector3(0.2, 1.8, 0.55))
	elif kind == "occupied":
		obstacle = _spawn(&"elite", Vector3(0, 0, -2.4))
	await _cast()
	_check(_receiver(foe).hit_count == 1, "%s obstruction does not erase legitimate contact" % kind)
	if kind != "floor":
		_check(not _moved(foe), "%s blocked full lateral route cannot reserve alignment" % kind)
	var start := foe.global_position
	_start_reactions()
	if kind == "floor":
		_check(_moved(foe), "floor probe reserved real move")
		await _trace(10)
		_check(absf(foe.global_position.x) < absf(start.x), "motion had started on supported floor")
		for node: Node in _arena.get_node("Floor").get_children():
			if node is CollisionShape3D:
				node.set_deferred("disabled", true)
		await _frames(2)
		start = foe.global_position
		await _trace(14)
		_check(foe.global_position.distance_to(start) < 0.02 and not foe._r2_reave_motion.active(), "lost floor stops already-active movement")
	else:
		await _trace(20)
		_check(absf(foe.global_position.x) >= absf(start.x) - 0.02, "%s prevents unsafe motion toward corridor" % kind)

	if is_instance_valid(obstacle):
		_check(foe.global_position.distance_to(obstacle.global_position) >= 0.85, "blocked target cannot overlap obstacle")
	print("R2_REAVE_BLOCKED ", kind, " before=", start, " after=", foe.global_position, " reserved=", _moved(foe))
	await _close()


func _lifecycle() -> void:
	await _open()
	var foe := _spawn(&"grunt", Vector3(1, 0, -2.3))
	await _cast()
	_check(_moved(foe), "lifecycle probe got accepted alignment")
	_start_reactions()
	await _trace(7)
	# Recycle the actual actor while movement may still be underway, then acquire a
	# fresh life with the same pool. The old displacement must not survive.
	_arena.despawn_enemy(foe)
	_targets.clear()
	_samples.clear()
	var fresh := _spawn(&"grunt", Vector3(3, 0, 3))
	var start := fresh.global_position
	fresh.practice_dummy = true
	fresh.set_physics_process(true)
	await _frames(20)
	_check(fresh.global_position.distance_to(start) < 0.02 and _receiver(fresh).hit_count == 0, "pool reuse clears alignment and hit identity")
	await _close()


func _interrupt_motion() -> void:
	await _open()
	var foe := _spawn(&"grunt", Vector3(1.0, 0, -2.4))
	await _cast()
	_start_reactions()
	await _trace(10)
	_check(foe._r2_reave_motion != null and foe._r2_reave_motion.active(), "interruption fixture has live alignment")
	# Lifecycle fixture invokes the existing stagger transition without damage
	# or fabricated credit; real cast and its health loss already occurred.
	foe.stagger(0.1)
	var at := foe.global_position
	await _frames(15)
	_check(not foe._r2_reave_motion.active() and foe.global_position.distance_to(at) < 0.02, "ordinary stagger interrupts alignment")
	await _close()


func _stale_session() -> void:
	await _open()
	var foe := _spawn(&"grunt", Vector3(1.0, 0, -2.4))
	await _cast()
	_start_reactions()
	await _trace(10)
	_check(foe._r2_reave_motion != null and foe._r2_reave_motion.active(), "stale-session probe starts an actual accepted motion")
	var at := foe.global_position
	var hp := _receiver(foe).health
	# A title/session reset while an accepted movement is still queued must
	# stop that movement. This lifecycle fixture does not inject damage.
	AshR2TrainingSession.clear()
	await _frames(12)
	_check(not foe._r2_reave_motion.active() and foe.global_position.distance_to(at) < 0.02, "stale session stops already-active alignment")
	_check(_receiver(foe).health == hp and _receiver(foe).hit_count == 1 and _arena.kills == 0, "stale-session stop does not produce another reward or hit")
	print("R2_REAVE_STALE before=", at, " after=", foe.global_position)
	await _close()


func _lethal_hit() -> void:
	await _open()
	var foe := _spawn(&"caster", Vector3(0.8, 0, -1.8))
	var receiver := _receiver(foe)
	await _frames(3)
	var prior := receiver.health
	for n: int in 3:
		if receiver.health <= 18.0:
			break
		_place_player(Vector3.ZERO)
		_tap(KEY_J)
		for tick: int in 45:
			await physics_frame
			receiver.drain_reactions(Callable(foe, "_on_hit"))
	_check(receiver.health > 0.0 and receiver.health < prior and receiver.health <= 18.0, "actual ordinary light hits prepare lethal Reave, no HP fixture")
	var drops: Array[int] = []
	_arena.souls.soul_dropped.connect(func(_id: int, value: int, _enemy: int, _live: int) -> void: drops.append(value))
	_place_player(Vector3.ZERO)
	var start := foe.global_position
	await _cast()
	receiver.drain_reactions(Callable(foe, "_on_hit"))
	_check(foe.is_dead() and receiver.health == 0.0 and foe.global_position == start, "actual lethal hit: dead body does not move")
	_check(foe._r2_reave_motion == null or not foe._r2_reave_motion.active(), "death cannot retain alignment")
	_check(drops.size() == 1 and drops[0] == _arena.souls.rules.value_for(false) and _arena.kills == 1, "one ordinary soul and kill, no hook bonus")
	print("R2_REAVE_LETHAL drops=", drops, " kills=", _arena.kills)
	await _close()


func _exclusions() -> void:
	await _open()
	var elite := _spawn(&"elite", Vector3(1, 0, -2.0))
	var special := _spawn(&"lancer", Vector3(-1, 0, -2.6))
	var puppet := _arena._spawn_grunt(PUPPET, Vector3(-0.2, 0, -1.5)) as Node3D
	puppet.set_physics_process(false)
	var boss := _arena._spawn_grunt(VARKHAN, Vector3(0, 0, -3.3)) as Node3D
	boss.set_physics_process(false)
	await _cast()
	_check(_receiver(elite).hit_count == 1 and not _moved(elite), "elite receives ordinary hit, no alignment")
	_check(_receiver(special).hit_count == 1 and not _moved(special), "special subclass receives ordinary hit, no alignment")
	_check(not elite.has_meta(&"chain_pulled"), "elite not hooked or anchored through Reave")
	_check(_receiver(puppet).hit_count == 1 and not _moved(puppet), "puppet subclass receives no alignment")
	_check(_receiver(boss).hit_count == 1 and not _moved(boss), "actual boss receiver receives no forced movement")
	await _close()


func _original_cyclone() -> void:
	var ids: Array[StringName] = [&"chain_whip"]
	await _open_prototype(ids, {}, SEED, true)
	_place_player(Vector3.ZERO)
	var front := _spawn_prototype_enemy(&"grunt", Vector3(0, 0, -2))
	var back := _spawn_prototype_enemy(&"grunt", Vector3(0, 0, 2))
	await _frames(3)
	_tap(KEY_P)
	await _frames(45)
	_check(_receiver(front).hit_count == 1 and _receiver(back).hit_count == 1, "original Cyclone still hits surrounded front and rear")
	await _close_arena()
