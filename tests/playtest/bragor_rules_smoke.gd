extends SmokeBase
## Contract checks, not a traversal: the real arena/boss/receiver and isolated save are
## measured here. Separate organic input bot proves the play path.
const Run := preload("res://game/campaign/bragor/logic/run.gd")
const BOSS := preload("res://game/campaign/bragor/boss/bragor.tscn")
const Boss := preload("res://game/campaign/bragor/boss/bragor.gd")

func _run() -> void:
	var path := "user://bragor-smoke-%d.cfg" % Time.get_ticks_usec()
	var run := Run.new(path)
	_check(run.load_save() == ERR_FILE_NOT_FOUND and run.start_new(), "fresh isolated save")
	_check(not run.inspect_mark() and not run.subdue() and not run.finish_ending(), "no early mark, yield or skip")
	_check(not run.accept_actor(1, "shield", false) and not run.accept_actor(0, "unknown", false), "no foreign or early actors")
	_check(run.accept_actor(0, "sentry", false), "one paid credit in unfinished room")
	var loaded := Run.new(path)
	_check(loaded.load_save() == OK and loaded.rooms == 0 and loaded.credited.size() == 1, "cold partial room")
	_check(not loaded.accept_actor(0, "sentry", true), "cannot seal room with missing second actor")
	_check(loaded.accept_actor(0, "smith", true) and loaded.local_checkpoint() == "M6_PRESS", "first gate and checkpoint atomically")
	_check(loaded.accept_actor(1, "shield", false) and loaded.accept_actor(1, "winder", true), "second gate")
	_check(not loaded.subdue() and loaded.inspect_mark() and loaded.subdue(), "mark then subdual")
	var pending := Run.new(path)
	_check(pending.load_save() == OK and pending.ending_pending and pending.has_entitlement(Run.SEAL_IV), "pending ending and seal cold load")
	_check(not pending.subdue() and pending.finish_ending() and pending.finish_ending(), "seal not re-awarded on acknowledgement")
	_check(pending.start_new() and pending.seal and pending.rooms == 0 and not pending.chapter_complete, "replay retains seal, resets run")
	var broken_path := path + "-broken"
	var file := FileAccess.open(broken_path, FileAccess.WRITE)
	file.store_string("[wrong]\na=1\n")
	file.close()
	var before := FileAccess.get_sha256(broken_path)
	var broken := Run.new(broken_path)
	_check(not broken.start_new() and before == FileAccess.get_sha256(broken_path), "unreadable save preserved")
	var arena := (load(BragorChapter.MAP) as PackedScene).instantiate() as Node3D
	root.add_child(arena)
	current_scene = arena
	await _frames(8)
	_check(arena.ready_ok and CampaignBook.in_bragor() and BragorChapter.run != null, "real foundry arena entry")
	var boss := arena._spawn_grunt(BOSS, Vector3(0,0,-5)) as Boss
	boss.set_physics_process(false)
	var full := boss.receiver.health
	_hit(boss, "heavy", 9999.0)
	_check(boss.plates_left == 3 and boss.receiver.health == full, "closed plate refuses raw HP damage")
	boss.state = AshGrunt.State.WINDUP
	var origin := boss.global_position
	_check(boss.catch_chain() and not boss.catch_chain() and boss.global_position == origin, "one chain pull opens, never moves boss")
	_hit(boss, "heavy", 9999.0)
	_hit(boss, "heavy", 9999.0)
	_check(boss.plates_left == 2 and boss.receiver.health == full, "one plate, no damage overflow in one opening")
	boss._begin_windup("combo")
	boss.state = AshGrunt.State.RECOVERY
	for i in 3:
		_hit(boss, "light", 8.0)
	_check(boss.plates_left == 1 and boss.receiver.health == full, "light route accumulates dents")
	boss._begin_windup("combo")
	_hit(boss, "issen_true", 9999.0)
	_check(boss.plates_left == 0 and boss.receiver.health == full and not boss.yielded, "third plate does not auto-yield")
	var yields: Array[Node] = []
	var deaths: Array[Node] = []
	boss.subdued.connect(func(node: Node) -> void: yields.append(node))
	boss.died.connect(func(node: Node) -> void: deaths.append(node))
	_hit(boss, "heavy", 9999.0)
	_check(boss.yielded and yields.size() == 1 and deaths.is_empty(), "exposed real receiver yields, no kill or soul")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(broken_path)
	_finish("bragor_rules_smoke")

func _hit(boss: Boss, style: String, damage: float) -> void:
	boss.receiver.apply_damage({"style_event": style, "damage": damage})
	boss.receiver.drain_reactions(boss._on_hit)
