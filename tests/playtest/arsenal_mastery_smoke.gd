extends SmokeBase
## Weapon Mastery: the versioned store, XP from real confirmed hits (melee, arrow in flight across a switch),
## the write on leaving, and which arena modes track it.
##   godot --headless --path . --script res://tests/playtest/arsenal_mastery_smoke.gd

const GRUNT := preload("res://game/enemy/grunt.tscn")
const KEY_J := 74
const PATH := "user://iso_arsenal_mastery.cfg"

var _player: Node3D
var _holder: Node3D

func _run() -> void:
	PlaytestSession.intro_seen = true
	IsolatedUserConfig.begin("arsenal_mastery")
	PlaytestLogger.log_dir = "user://iso_arsenal_mastery_logs"
	AshWeaponMastery.save_path = PATH
	_wipe()
	_store()
	await _hits()
	await _arena_modes()
	_wipe()
	AshWeaponMastery.save_path = AshWeaponMastery.DEFAULT_PATH
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	IsolatedUserConfig.end()
	_finish("ARSENAL_MASTERY_SMOKE")

func _wipe() -> void:
	for path: String in [PATH, PATH + ".corrupt"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

func _write(text: String) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _store() -> void:
	var store := AshWeaponMastery.load_saved()
	_check(store.xp.is_empty(), "a missing file loads empty")
	store.add(&"katana", 3)
	store.add(&"katana", 2)
	store.add(&"bow", 1)
	store.add(&"bow", -5)
	_check(store.save() == OK, "the store saves")
	var loaded := AshWeaponMastery.load_saved()
	_check(loaded.xp_of(&"katana") == 5 and loaded.xp_of(&"bow") == 1 and loaded.xp_of(&"gauntlets") == 0, "XP round-trips per weapon")

	_write("[mastery\nnot a config")
	var corrupt := AshWeaponMastery.load_saved()
	_check(corrupt.xp.is_empty(), "a corrupt file loads empty")
	corrupt.add(&"katana", 1)
	_check(corrupt.save() == OK and AshWeaponMastery.load_saved().xp_of(&"katana") == 1, "and can be saved over")
	_check(FileAccess.get_file_as_string(PATH + ".corrupt").contains("not a config"), "after keeping the corrupt bytes aside")

	_write("[mastery]\nversion=1\nxp={\"katana\": 7, \"bow\": -1, \"gauntlets\": \"x\"}\n")
	var mixed := AshWeaponMastery.load_saved()
	_check(mixed.xp_of(&"katana") == 7 and mixed.xp.size() == 1, "bad rows are skipped, good ones kept")

	var future := "[mastery]\nversion=2\nxp={\"katana\": 900}\n"
	_write(future)
	var newer := AshWeaponMastery.load_saved()
	newer.add(&"katana", 1)
	_check(newer.xp_of(&"katana") == 1 and newer.save() == ERR_UNAVAILABLE and FileAccess.get_file_as_string(PATH) == future, "a newer file is never written")

	var real := AshWeaponMastery.load_saved(AshWeaponMastery.DEFAULT_PATH)
	real.add(&"katana", 1)
	_check(real.save() == ERR_UNAUTHORIZED, "a test run cannot write the player's file")
	_wipe()

func _grunt(pos: Vector3, sid: int) -> AshGrunt:
	var grunt: AshGrunt = GRUNT.instantiate()
	_holder.add_child(grunt)
	grunt.global_position = pos
	grunt.setup(_player, null, sid, 40.0)
	grunt.set_physics_process(false)
	grunt.receiver.max_health = 1000.0
	grunt.receiver.reset_health()
	return grunt

func _play(count: int) -> void:
	for i in count:
		_player.set("_invuln_left", 100000)
		await physics_frame

func _hits() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	_holder = Node3D.new()
	root.add_child(_holder)
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	_holder.add_child(_player)
	_check(_player.set_loadout(WeaponRegistry.build_loadout([&"katana", &"bow"])), "katana and bow equipped")
	var observer := AshMasteryObserver.new()
	_holder.add_child(observer)
	observer.bind(_holder, _player)
	input_target = _player
	await _play(8)
	_player.motor.global_position = Vector3(0, 0.9, 0)
	_player.motor.velocity = Vector3.ZERO
	_player.motor.facing = Vector3.FORWARD

	_player.set_target_candidates([])
	_tap(KEY_J)
	await _play(60)
	_check(observer.pending_xp(&"katana") == 0, "a swing that hits nothing earns nothing")

	var near := _grunt(Vector3(0, 0, -1.2), 701)
	_player.set_target_candidates([near])
	_player.motor.facing = Vector3.FORWARD
	_tap(KEY_J)
	await _play(60)
	var melee := observer.pending_xp(&"katana")
	_check(near.receiver.hit_count > 0 and melee == near.receiver.hit_count, "each confirmed blade hit earns XP (%d hits, %d XP)" % [near.receiver.hit_count, melee])
	near.queue_free()

	_tap(KEY_TAB)
	await _play(12)
	var far := _grunt(Vector3(0, 0, -9.0), 702)
	_player.set_target_candidates([far])
	_player.motor.global_position = Vector3(0, 0.9, 0)
	_player.motor.facing = Vector3.FORWARD
	_tap(KEY_J)
	for i in 90:
		await _play(1)
		if not get_nodes_in_group(BowArrow.GROUP).is_empty():
			break
	_check(not get_nodes_in_group(BowArrow.GROUP).is_empty() and far.receiver.hit_count == 0, "an arrow is in the air")
	await _play(1)
	_player.action_runner.reset("test")
	_tap(KEY_TAB)
	await _play(60)
	_check(_player.weapon_loadout.active_def().id == &"katana", "switched back before it landed")
	_check(far.receiver.hit_count == 1 and observer.pending_xp(&"bow") == 1 and observer.pending_xp(&"katana") == melee, "the arrow's hit belongs to the bow (%d hits, bow %d)" % [far.receiver.hit_count, observer.pending_xp(&"bow")])

	_check(not FileAccess.file_exists(PATH), "nothing is written mid-fight")
	observer.flush()
	observer.flush()
	var saved := AshWeaponMastery.load_saved()
	_check(saved.xp_of(&"katana") == melee and saved.xp_of(&"bow") == 1, "a flush writes the XP once")

	_player.issen_performed.emit("true", far)
	_check(observer.pending_xp(&"katana") == 0, "an Issen that took no health pays nothing")
	_check(far.receive_issen("true", {"damage": 1.0}).has("killed"), "an Issen strike lands")
	_player.issen_performed.emit("true", far)
	_player.issen_performed.emit("true", far)
	_check(observer.pending_xp(&"katana") == 1, "an Issen that took health pays once")
	_holder.queue_free()
	await process_frame
	await process_frame
	_check(AshWeaponMastery.load_saved().xp_of(&"katana") == melee + 1, "leaving saves what is left, on top of the saved XP")
	floor_body.queue_free()

func _arena_modes() -> void:
	for mode: int in [PlaytestSession.Mode.PLAY, PlaytestSession.Mode.TRAINING, PlaytestSession.Mode.LAB]:
		PlaytestSession.mode = mode
		var arena: Node = (load(PlaytestSession.ARENA_SCENE) as PackedScene).instantiate()
		root.add_child(arena)
		await _frames(4)
		var tracked := arena.get_node_or_null("WeaponMastery") != null
		_check(tracked == (mode == PlaytestSession.Mode.PLAY), "%s tracks Mastery: %s" % [PlaytestSession.mode_title(mode), tracked])
		arena.queue_free()
		await process_frame
		await process_frame
