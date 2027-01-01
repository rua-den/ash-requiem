extends SmokeBase
## Native actor/physics fixture for the new mechanic. Not an F5/menu campaign acceptance run.
const Run := preload("res://game/campaign/nerissa/logic/run.gd")
const Route := preload("res://game/campaign/nerissa/route/lake_route.gd")
const Ending := preload("res://game/campaign/nerissa/ending/ending.gd")
const Trial := preload("res://game/campaign/nerissa/route/mirror_trial.gd")
const Her := preload("res://game/campaign/nerissa/route/lake_companion.gd")
const Ink := preload("res://game/campaign/nerissa/route/ink_echo.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const MASK := preload("res://game/campaign/nerissa/boss/nerissa.tscn")
const ARCHER := preload("res://game/campaign/nerissa/boss/tower_archer.tscn")
const Rolls := preload("res://tests/playtest/support/boss_rhythm_rolls.gd")

func _draws(seed_value: int) -> Array[Vector2i]:
	var before := PlaytestSession.fixed_seed
	PlaytestSession.fixed_seed = seed_value
	var archer := ARCHER.instantiate() as AshGrunt
	root.add_child(archer)
	PlaytestSession.fixed_seed = before
	archer.set_physics_process(false)
	var out: Array[Vector2i] = []
	for i in 40:
		out.append(archer._plan_shot())
	archer.free()
	return out

func _run() -> void:
	var test_path := "user://nerissa-contract-%d-%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]
	var gate := Run.new(test_path)
	_check(gate.start_new() and not gate.clear_archer() and not gate.subdue(), "prior region and skip cannot award Seal V")
	_check(gate.reach_tower() and not gate.subdue() and gate.clear_archer(), "local tower + cleared bridge checkpoint")
	_check(gate.subdue() and not gate.subdue() and gate.has_entitlement(Run.SEAL_V) and not gate.has_entitlement(Run.ENDING_ACK), "one seal and unresolved ending")
	var cold := Run.new(test_path)
	_check(cold.load_save() == OK and cold.ending_pending and cold.finish_ending() and cold.start_new() and cold.has_entitlement(Run.ENDING_ACK), "cold ending and durable replay")
	_check(Route != null and Ending != null, "physical stage and ending compile without dispatch registration")
	PlaytestSession.fixed_seed = 17
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	var arena := (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(arena)
	current_scene = arena
	await _frames(8)
	input_target = arena.player
	var motor: CharacterBody3D = arena.player.motor
	var center := motor.global_position * Vector3(1,0,1)
	var companion := Her.new()
	companion.bind_lake(arena,center+Vector3.RIGHT)
	var trial := Trial.new()
	arena.add_child(trial)
	trial.setup(arena.player,companion,center,1)
	var double_form: Node3D = trial.get_node("TheSoldierWhoStayed")
	_check(double_form != null and double_form.find_children("*","HitReceiver",true,false).is_empty(), "false soldier has no hurtbox HP or score")
	trial.begin()
	var hp: float = arena.player.health
	for i in 220:
		await physics_frame
		trial.advance(1.0/60)
	_check(trial.failures == 1 and trial.passes == 0 and hp == arena.player.health, "standing still loops only, no damage or free rescue")
	var bot := Bot.new(arena,_key)
	var missed: Array[String] = []
	trial.failed.connect(func(reason: String) -> void: missed.append(reason))
	var wrong := -trial.side
	for i in 125:
		bot.steer(Vector3(wrong,0,0))
		await physics_frame
		trial.advance(1.0/60)
		if trial.phase == Trial.Phase.RESETTING:
			break
	bot.release()
	print("NERISSA_WRONG_EDGE ",missed," passes=",trial.passes," hp=",arena.player.health," before=",hp," feet=",motor.global_position," phase=",trial.phase," side=",trial.side," elapsed=",trial.elapsed)
	_check(missed.has("closed_edge") and trial.passes == 0 and arena.player.health == hp, "walk into sealed side: no rescue or HP mutation")
	while trial.phase == Trial.Phase.RESETTING:
		await physics_frame
		trial.advance(1.0/60)
	_tap(KEY_J)
	for i in 45:
		await physics_frame
		trial.advance(1.0/60)
	print("NERISSA_WRONG_SWING ",missed," passes=",trial.passes," hp=",arena.player.health," before=",hp," feet=",motor.global_position," phase=",trial.phase," elapsed=",trial.elapsed)
	_check(missed.has("reflection") and trial.passes == 0 and arena.player.health == hp,"a real attack into the old soldier cannot damage the keeper or earn rescue")
	while trial.phase == Trial.Phase.RESETTING:
		await physics_frame
		trial.advance(1.0/60)
	var before := trial.side
	for turn in 2:
		var correct := trial.side
		for i in 135:
			bot.steer(Vector3(correct,0,0))
			await physics_frame
			trial.advance(1.0/60)
			if trial.phase == Trial.Phase.EXPOSED:
				break
		bot.release()
		print("NERISSA_GAP side=%d ticks=%.0f start=%.2f feet=%s end=%s fails=%d phase=%d" % [correct,trial.reach_ticks,trial.start_distance, motor.global_position,trial.grip(),trial.failures,trial.phase])
		_check(trial.phase == Trial.Phase.EXPOSED and trial.reach_ticks > 0 and trial.reach_ticks <= 120 and trial.start_distance <= 3.8,
			"base Kane walks the actual grip in time, side %d, ticks %.0f / distance %.2f" % [correct,trial.reach_ticks,trial.start_distance])
		for i in 240:
			await physics_frame
			trial.advance(1.0/60)
			if trial.phase == Trial.Phase.RING:
				break
	_check(trial.passes == 2 and trial.side == before, "both alternating gaps crossed, neither timeout nor command counts")
	trial.stop()
	var echo := Ink.new()
	arena.add_child(echo)
	echo.setup(arena.player)
	_tap(KEY_J)
	var only_actor := true
	for i in 95:
		await physics_frame
		echo.step(1.0/60,false)
		only_actor = only_actor and echo.get_child_count() == 1 and echo.get_child(0) == echo.soldier
	_check(only_actor, "the echo animates the original actor with no attack lane or ripple warning")
	_check(echo.recorded > 0 and echo.resolved > 0 and echo.harmful_hits == 0, "real committed light leaves harmless delayed shore imprint")
	var mask: Node = arena._spawn_grunt(MASK,center+Vector3.RIGHT*2)
	mask.shelter()
	var full: float = mask.receiver.health
	_check(mask.receiver.apply_damage({"damage":9000}).is_empty() and mask.receiver.health == full, "hidden mask refuses damage")
	mask.reveal(center+Vector3.RIGHT*2)
	var yields: Array[Node] = []
	mask.yielded.connect(func(body: Node) -> void: yields.append(body))
	mask.receiver.apply_damage({"damage":9000.0,"style_event":"heavy"})
	mask.shelter() # closing edge must drain an already accepted fatal strike.
	_check(yields.size() == 1 and mask.subdued, "fatal real contact on final open tick yields without another rescue")
	var memory := preload("res://game/campaign/nerissa/route/survivor_memory.gd").new()
	root.add_child(memory)
	memory.build()
	var sill: Vector3 = memory.AT
	_check(not memory.observe(sill, false, true) and not memory.prompt.visible, "no optional prompt or reward during the tower fight")
	_check(not memory.observe(sill, true, true), "a held key on arrival does not read the memory")
	memory.observe(sill, true, false)
	_check(memory.prompt.visible and memory.observe(sill, true, true) and memory.read and not memory.prompt.visible,
		"a fresh nearby inspection reads the optional physical windowsill")
	_check(not memory.observe(sill, true, false) and not memory.observe(sill, true, true), "no repeat credit or dialogue")
	memory.free()
	_check(Rolls.fair_and_seeded(root, MASK), "Nerissa's choices and holds vary by seed, repeat with it, never wind up under 0.35 s")
	var draws := _draws(3)
	_check(draws == _draws(3) and draws != _draws(4), "the tower archer's draws vary by seed and repeat with it")
	var held := 0
	var doubles := 0
	for i in draws.size():
		held += int(draws[i].x > 45)
		doubles += int(draws[i].y == 12)
		_check(draws[i].x >= 45 and (i == 0 or draws[i].y != 12 or draws[i-1].y != 12), "draw %d keeps its full tell and never chains a third arrow" % i)
	_check(held > 0 and held < draws.size() and doubles > 0 and doubles < draws.size() / 2, "held releases %d and second arrows %d only sometimes come" % [held, doubles])
	var archer := arena._spawn_grunt(ARCHER, center+Vector3.LEFT*3) as AshGrunt
	for i in 120:
		await physics_frame
		if archer.shots > 0:
			break
	_check(archer.shots == 1 and is_instance_valid(archer.arrow) and is_equal_approx(archer.arrow.def.damage, 13.8), "a live first arrow flies inside two seconds and hits for 15% more")
	arena.despawn_enemy(archer)
	DirAccess.remove_absolute(test_path)
	_finish("nerissa_rules_smoke")
