extends SmokeBase
## Contract checks, not a traversal: the real arena/boss/receiver and isolated save are
## measured here. Separate organic input bot proves the play path.
const Run := preload("res://game/campaign/bragor/logic/run.gd")
const BOSS := preload("res://game/campaign/bragor/boss/bragor.tscn")
const Boss := preload("res://game/campaign/bragor/boss/bragor.gd")
const Rolls := preload("res://tests/playtest/support/boss_rhythm_rolls.gd")
const RIVETER := preload("res://game/campaign/bragor/boss/riveter.tscn")

func _run() -> void:
	_check_ack_gate()
	const Her := preload("res://game/campaign/bragor/route/forge_companion.gd")
	var corner := Her.safe_leg(Vector3(-4,0,-25),Vector3(-5.8,0,-31))
	_check(corner.x > -2.1 and is_equal_approx(corner.z,-25), "Kagari skirts quench press via free aisle before moving down")
	var bypass := Her.safe_leg(Vector3(0,0,-25),Vector3(0,0,-32))
	_check(bypass == Vector3(0,0,-32), "open aisle keeps natural follow path")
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
	_check(pending.start_new() and pending.seal and pending.has_entitlement(Run.ENDING_ACK) and pending.rooms == 0 and not pending.chapter_complete, "replay retains seal, resets run")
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
	await _check_workshop(arena)
	var boss := arena._spawn_grunt(BOSS, Vector3(0,0,-5)) as Boss
	boss.set_physics_process(false)
	var full := boss.receiver.health
	boss.state = AshGrunt.State.RECOVERY
	_hit(boss, "light", 8.0)
	_check(boss.dents == 1 and boss.re_rivet() and boss.dents == 0 and boss.plates_left == 3 and not boss.seam_open(),
		"riveting closes only current seam, clears one partial dent, never adds a plate")
	boss._begin_windup("combo")
	boss.state = AshGrunt.State.APPROACH
	_hit(boss, "heavy", 9999.0)
	_check(boss.plates_left == 3 and boss.receiver.health == full, "closed plate refuses raw HP damage")
	boss._begin_windup("combo")
	var route: Variant = arena._campaign_route
	var previous: Variant = route.boss
	route.boss = boss
	route._companion_status(boss.global_position)
	_check(route._late_badge._reason=="Wait for loose hammer chain" and not route._late_badge._context_ready,"wrong chain window has no ready key")
	_check(not boss.catch_chain(), "combo has no chain offer; refusal spends nothing")
	boss._begin_windup("sweep")
	_check(not boss.catch_chain(), "before the hammer cue there is no chain to catch")
	boss._timer = boss._windup_len * 0.5
	var origin := boss.global_position
	route._companion_status(origin+Vector3(10,0,0))
	_check(route._late_badge._reason=="Move within chain reach" and not route._late_badge._context_ready,"real loose chain outside range refuses readiness")
	route._companion_status(origin)
	_check(route._late_badge._context_ready and route._late_badge._reason.begins_with("Chain ready"),"real loose chain within reach advertises legal key")
	_check(boss.catch_chain() and not boss.catch_chain() and boss.global_position == origin, "one chain pull opens, never moves boss")
	_hit(boss, "heavy", 9999.0)
	_hit(boss, "heavy", 9999.0)
	_check(boss.plates_left == 2 and boss.receiver.health == full, "one plate, no damage overflow in one opening")
	boss._begin_windup("sweep")
	boss._timer = boss._windup_len * 0.5
	_check(not boss.catch_chain(), "second spin inside recharge cannot be cancelled")
	route._companion_status(origin)
	_check(route._late_badge._reason=="Chain recharging" and route._late_badge._seconds>0 and not route._late_badge._context_ready,"actual chain recharge reflected, no false key")
	route.boss = previous
	boss.state = AshGrunt.State.RECOVERY
	_hit(boss, "light", 8.0)
	boss._begin_windup("combo")
	_check(boss.dents == 0 and boss.plates_left == 2, "natural shell closure clears partial dents only")
	boss.state = AshGrunt.State.RECOVERY
	for i in 3:
		_hit(boss, "light", 8.0)
	_check(boss.plates_left == 1 and boss.receiver.health == full, "light route accumulates dents")
	boss._begin_windup("combo")
	_hit(boss, "issen_true", 9999.0)
	_check(boss.plates_left == 0 and boss.receiver.health == full and not boss.yielded, "third plate does not auto-yield")
	_check(not boss.re_rivet(), "lost plate cannot be repaired")
	route.boss=boss
	route._companion_status(origin)
	_check(route._late_badge._context_title.ends_with("plates 0/3") and not route._late_badge._reason.begins_with("Chain"),"real completed plates remain visible with ordinary companion command only")
	route.boss=previous
	var yields: Array[Node] = []
	var deaths: Array[Node] = []
	boss.subdued.connect(func(node: Node) -> void: yields.append(node))
	boss.died.connect(func(node: Node) -> void: deaths.append(node))
	_hit(boss, "heavy", 9999.0)
	_check(boss.yielded and yields.size() == 1 and deaths.is_empty(), "exposed real receiver yields, no kill or soul")
	_check_rhythm()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(broken_path)
	_finish("bragor_rules_smoke")

func _check_rhythm() -> void:
	_check(Rolls.fair_and_seeded(root, BOSS), "Bragor's choices and holds vary by seed, repeat with it, never wind up under 0.35 s")
	var seen := "".join(Rolls.elite(root, BOSS, 3))
	_check(seen.contains("sweep|") and seen.contains("combo|"), "both the stamp and the combo are rolled")
	_check(_stamps(3) == _stamps(3) and _stamps(3) != _stamps(4), "the riveter's held stamps vary by seed and repeat with it")

func _stamps(seed_value: int) -> Array[int]:
	var before := PlaytestSession.fixed_seed
	PlaytestSession.fixed_seed = seed_value
	var smith := RIVETER.instantiate() as AshGrunt
	root.add_child(smith)
	PlaytestSession.fixed_seed = before
	smith.set_physics_process(false)
	var out: Array[int] = []
	for i in 30:
		smith._windup_len = smith.tuning.windup_seconds
		smith.attack_telegraphed.emit(smith, smith._windup_len)
		out.append(roundi(smith._windup_len * 60.0))
	smith.free()
	return out

## Component instrument: two live pooled enemies; the hammer is held in recovery to
## isolate the riveter's actual timed approach/stamp and damage-interrupt callback.
func _check_workshop(arena: Node3D) -> void:
	var hand := arena._spawn_grunt(preload("res://game/campaign/bragor/boss/hammer_hand.tscn"), Vector3(2,0,1)) as Boss
	var smith: Node = arena._spawn_grunt(preload("res://game/campaign/bragor/boss/riveter.tscn"),Vector3(2,0,2.5))
	smith.smith = hand
	hand.set_physics_process(false)
	hand.state = AshGrunt.State.RECOVERY
	_hit(hand, "light", 7.0)
	await _frames(50)
	_check(smith.repairs == 1 and hand.dents == 0 and hand.plates_left == 1 and not hand.seam_open(), "live riveter strokes only the unfinished plate closed")
	hand._begin_windup("combo")
	hand.state = AshGrunt.State.RECOVERY
	await _frames(10)
	smith.receiver.apply_damage({"style_event":"light", "damage":2})
	await _frames(45)
	_check(smith.repairs == 1 and hand.seam_open(), "actual hit interrupts second rivet")
	# The same fan drives both the ordinary strike and a longer pin if brass is in its area.
	hand._begin_windup("sweep")
	hand.anvil_point = hand.global_position
	hand._begin_active(null, INF, Vector3.FORWARD)
	_check(hand.state == AshGrunt.State.RECOVERY and hand._recovery_len() == hand.RULES.pinned_seconds, "physical fan striking anvil pins hammer")
	arena.director.unregister(hand)
	arena.director.unregister(smith)
	arena.despawn_enemy(smith)
	arena.despawn_enemy(hand)

## Contract fixture through the III run API; not campaign traversal evidence.
func _check_ack_gate() -> void:
	var old3 := MorthisChapter.save_path
	var old4 := BragorChapter.save_path
	var path := "user://iii-gate-%d.cfg" % Time.get_ticks_usec()
	MorthisChapter.save_path = path
	BragorChapter.save_path = path + "-iv"
	var third := MorthisChapter.Run.new(path)
	third.start_new()
	for lap in 2:
		for group: String in ["10a","10b","10c","10d","10e","10f","10z"]:
			third.activate(group)
			for actor: Dictionary in third.actors(group):
				third.register_spawn(actor.id, third.active_attempt)
				third.record_death(actor.id, third.active_attempt)
		_check(BragorChapter.unlocked() == (lap == 1), "first III ending required; repeated III ending cannot revoke IV")
		third.finish_ending()
		_check(third.has_entitlement(MorthisChapter.Run.ENDING_ACK) and BragorChapter.unlocked(), "acknowledged III unlocks IV")
		third.start_new()
		_check(BragorChapter.unlocked(), "III replay retains IV even before entering IV")
	# Recreate the exact 0.8.6 mid-replay representation from the completed/replayed
	# run above by dropping only fields that did not exist in that release.
	var store := MorthisChapter.Run.Store.new(path,MorthisChapter.Run.SECTION,MorthisChapter.Run.REVISION)
	var record := store.read()
	record.state.entitlements.erase(MorthisChapter.Run.ENDING_ACK)
	_check(store.write(record.state) == OK and not record.state.chapter_complete and not record.state.ending_pending, "0.8.6 mid-replay record")
	var disk_before := FileAccess.get_sha256(path)
	_check(BragorChapter.unlocked() and disk_before == FileAccess.get_sha256(path), "legacy seal reopens IV read-only")
	var legacy := MorthisChapter.Run.new(path)
	legacy.load_save()
	legacy.activate("10a")
	var actor: Dictionary = legacy.actors("10a")[0]
	legacy.register_spawn(actor.id,legacy.active_attempt)
	legacy.record_death(actor.id,legacy.active_attempt)
	_check(legacy.has_entitlement(MorthisChapter.Run.ENDING_ACK), "next ordinary III write promotes legacy ACK")
	# New first-ending replay is explicitly ineligible, distinguishable from old files.
	var blocked := MorthisChapter.Run.new(path)
	blocked.load_save()
	for group: String in ["10a","10b","10c","10d","10e","10f","10z"]:
		blocked.activate(group)
		for foe: Dictionary in blocked.actors(group):
			blocked.register_spawn(foe.id,blocked.active_attempt)
			blocked.record_death(foe.id,blocked.active_attempt)
	record = store.read()
	record.state.entitlements.erase(MorthisChapter.Run.ENDING_ACK)
	store.write(record.state)
	blocked.load_save()
	_check(not BragorChapter.unlocked() and blocked.start_new() and not BragorChapter.unlocked(), "replaying first pending ending cannot bypass IV")
	MorthisChapter.save_path = old3
	BragorChapter.save_path = old4
	DirAccess.remove_absolute(path)

func _hit(boss: Boss, style: String, damage: float) -> void:
	boss.receiver.apply_damage({"style_event": style, "damage": damage})
	boss.receiver.drain_reactions(boss._on_hit)
