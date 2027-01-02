extends SmokeBase
## Real Ash Field actors, gates and receivers; synthetic profile, not an owner play log.
const Journey := preload("res://tests/playtest/support/veyr_journey.gd")
const Run := preload("res://game/campaign/veyr/logic/run.gd")
const Sections := preload("res://game/campaign/veyr/terrain/section_paths.gd")
var j: Journey

func _run() -> void:
	IsolatedUserConfig.begin("w5_encounter_persistence")
	var old_path: String = VeyrChapter.save_path
	VeyrChapter.save_path = "user://w5_encounter_%d.cfg" % OS.get_process_id()
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 92
	PlaytestSession.intro_seen = true
	_check(VeyrChapter.replay() and VeyrChapter.run.complete_opening(), "New synthetic run")
	change_scene_to_file(VeyrChapter.MAP_ONE_SCENE)
	await scene_changed
	await _frames(10)
	j = Journey.new(self, current_scene, _check)
	await j.enter("01a")
	await _frames(3)
	if _check_roster(1):
		await _opening()
	await Journey.cleanup(self)
	DirAccess.remove_absolute(VeyrChapter.save_path)
	VeyrChapter.reset_opening()
	VeyrChapter.save_path = old_path
	PlaytestSession.fixed_seed = -1
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	IsolatedUserConfig.end()
	_finish("W5_ENCOUNTER_PERSISTENCE_SMOKE")

func _check_roster(n: int) -> bool:
	var matches: bool = j.arena.grunts.size() == n
	_check(matches, "Expected %d live bodies, got %d" % [n, j.arena.grunts.size()])
	return matches

## Follow the authored deck centre in small steps; raycheck the walking surface
## rather than teleport the enemy, disable AI or pretend an off-map point is reachable.
func _walk_field(target_z: float) -> void:
	var motor: CharacterBody3D = j.arena.player.motor
	var start := motor.global_position.z
	var steps := maxi(1, ceili(absf(target_z - start) / 0.4))
	for k: int in range(1, steps + 1):
		var z := lerpf(start, target_z, float(k) / steps)
		var deck := Sections.sample(Sections.FIELD, z)
		var floor_at := Vector3(deck.x, deck.y, z)
		var ray := PhysicsRayQueryParameters3D.create(floor_at + Vector3.UP * 0.65, floor_at - Vector3.UP * 0.65, 1)
		var hit := motor.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or hit.normal.y < 0.7:
			_check(false, "No walkable floor at %s" % floor_at)
			return
		motor.global_position = hit.position + Vector3.UP * AshPlayerAerial.STAND_HEIGHT
		motor.velocity = Vector3.ZERO
		await physics_frame

func _opening() -> void:
	var run: Run = j.route.run
	var token := run.active_attempt
	var run_id := run.run_id
	var guard: Node3D = j.arena.grunts[0]
	var id: String = guard.get_meta(&"veyr_actor")
	var receiver := guard.get_node("HitReceiver") as HitReceiver
	receiver.apply_damage({"damage": 5.0, "style_event": "light_1"})
	var hp := receiver.health
	_check(hp > 0.0 and hp < receiver.max_health, "Opening guard wounded")
	var gate: StaticBody3D = j.route.field._limit
	for crossing: int in 3:
		await _walk_field(10.3)
		_check(run.active_group == "01a" and run.active_attempt == token and run.run_id == run_id
			and j.arena.grunts == [guard] and guard.get_meta(&"veyr_attempt") == token and is_equal_approx(receiver.health, hp),
			"Backtrack %d keeps same wounded actor, attempt and roster" % crossing)
		if run.active_group != "01a":
			return
		_check(is_instance_valid(gate) and j.route.field._limit == gate and gate.collision_layer != 0
			and run.group_state("01b") != "ready", "Gate holds throughout rear crossing")
		if crossing == 0:
			var player_at: Vector3 = j.arena.player.motor.global_position
			var before := guard.global_position.distance_to(player_at)
			var prev := guard.global_position
			var longest := 0.0
			for t: int in 50:
				await physics_frame
				longest = maxf(longest, prev.distance_to(guard.global_position))
				prev = guard.global_position
			var after := guard.global_position.distance_to(player_at)
			print("W5 pursuit distance ", before, " -> ", after, "; largest step ", longest)
			_check(after < before - 0.25 and longest < 0.8, "Live enemy approaches on connected deck without a teleport")
		await _walk_field(1.5)
		_check(j.arena.grunts == [guard] and run._spawned.size() == 1 and not run.has_soul_credit(id),
			"Re-entry does not replace the guard, spawn another or pay a soul")
	# Let the guard follow outside its entry before its one actual death.
	await _walk_field(10.3)
	for t: int in 240:
		if guard.global_position.z > j.route.layout.point("01a").z + 3.0:
			break
		await physics_frame
	_check(guard.global_position.z > j.route.layout.point("01a").z + 3.0, "Death position is outside original entrance")
	var kills: int = j.arena.kills
	receiver.apply_damage({"damage": 9999.0, "style_event": "issen_true"})
	await _frames(3)
	_check(run.cleared_groups.has("01a") and run.has_soul_credit(id) and j.arena.kills == kills + 1
		and j.route.field._limit == null and run.group_state("01b") == "ready", "Off-origin kill opens gate and pays once")
	var committed := FileAccess.get_sha256(VeyrChapter.save_path)
	_check(not run.record_death(id, token).accepted and committed == FileAccess.get_sha256(VeyrChapter.save_path),
		"Late death cannot repay or rewrite save")
	await j.clear("01b")
	await j.enter("02a")
	await _frames(5)
	if not _check_roster(2):
		return
	var survivor: Node = j.arena.grunts[1]
	var first: Node = j.arena.grunts[0]
	var first_id: String = first.get_meta(&"veyr_actor")
	token = run.active_attempt
	first.get_node("HitReceiver").apply_damage({"damage": 9999.0, "style_event": "issen_true"})
	await _frames(3)
	await j.at("01b", Vector3.BACK * 1.5)
	_check(run.active_group == "02a" and run.active_attempt == token and j.arena.grunts == [survivor]
		and run.has_soul_credit(first_id) and not run.record_death(first_id, token).accepted,
		"Partial two-guard pack retains its survivor and rejects duplicate credit")
	await j.at("02a")
	_check(j.arena.grunts == [survivor] and run._spawned.size() == 2, "Dead half of the pack stays gone on return")
	survivor.get_node("HitReceiver").apply_damage({"damage": 9999.0, "style_event": "issen_true"})
	await _frames(3)
	_check(run.cleared_groups.has("02a") and run.group_state("02b") == "ready", "Remaining death unlocks next pack")

