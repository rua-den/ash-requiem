extends SceneTree

# `move_blocked` playtest diagnostic: a move input held for 1 s while the motor does not move writes one
# `move_blocked` event (state, lock, held actions, collider); free running and an idle player write none.
#   godot --headless --path . --script res://tests/playtest/move_blocked_smoke.gd

const KEY_W := 87
const LOG_DIR := "user://move_blocked_smoke_logs"

var _fail := 0
var _arena: Node
var _player: Node3D

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_fail += 1

func _frames(n: int) -> void:
	for i in n:
		if _player != null and is_instance_valid(_player):
			_player.set("_invuln_left", 100000)
		await physics_frame

func _key(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = pressed
	_player.collector.accept_input_event(ev)

func _events(name: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var logger: Node = _arena.get("logger")
	logger._file.flush()
	var path: String = logger.log_path
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return out
	while not file.eof_reached():
		var line := file.get_line()
		if line.is_empty():
			continue
		var row: Variant = JSON.parse_string(line)
		if row is Dictionary and String((row as Dictionary).get("event", "")) == name:
			out.append(row)
	return out

func _run() -> void:
	IsolatedUserConfig.begin("move_blocked_smoke")
	PlaytestLogger.log_dir = LOG_DIR
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = true
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	await _frames(60)
	_player = _arena.get("player")
	for g in _arena.get("grunts"):
		(g as Node3D).global_position = Vector3(40.0, 0.0, 40.0)
		g.set_physics_process(false)
	_player.motor.global_position = Vector3(0.0, 0.9, 0.0)
	await _frames(4)
	_check(_events("move_blocked").is_empty(), "idle player: no move_blocked")
	_key(KEY_W, true)
	await _frames(90)
	_check(_player.motor.global_position.distance_to(Vector3(0.0, 0.9, 0.0)) > 3.0, "W moves the motor freely")
	_key(KEY_W, false)
	await _frames(20)
	_check(_events("move_blocked").is_empty(), "free running: no move_blocked")
	# a wall one metre ahead of the player
	_player.motor.global_position = Vector3(0.0, 0.9, 0.0)
	var ahead: Vector3 = -(_player.camera_back as Vector3)
	ahead.y = 0.0
	ahead = ahead.normalized()
	var wall := StaticBody3D.new()
	wall.name = "TestWall"
	wall.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, 3, 0.5)
	shape.shape = box
	wall.add_child(shape)
	root.add_child(wall)
	wall.look_at_from_position(Vector3(0.0, 1.5, 0.0) + ahead * 1.0, Vector3(0.0, 1.5, 0.0))
	await _frames(4)
	_key(KEY_W, true)
	await _frames(40)
	_check(_events("move_blocked").is_empty(), "blocked for under a second: not logged yet")
	await _frames(60)
	var rows := _events("move_blocked")
	_check(rows.size() == 1, "one move_blocked after holding into a wall (%d)" % rows.size())
	if rows.size() == 1:
		var row := rows[0]
		_check((row.get("held", []) as Array).has("move_up"), "event lists the held action %s" % str(row.get("held")))
		_check(String((row.get("collider", {}) as Dictionary).get("name", "")) == "TestWall", "event names the collider %s" % str(row.get("collider")))
		_check(row.has("player_state") and row.has("locked_id") and row.has("direction") and row.has("nearest_enemy_m"), "event carries state, lock, direction and enemy distance")
	await _frames(60)
	_check(_events("move_blocked").size() == 1, "logged once per episode, not every tick")
	_key(KEY_W, false)
	_arena.queue_free()
	_player = null
	await _frames(3)
	wall.queue_free()
	for file in DirAccess.get_files_at(LOG_DIR):
		DirAccess.remove_absolute("%s/%s" % [LOG_DIR, file])
	DirAccess.remove_absolute(LOG_DIR)
	PlaytestLogger.log_dir = PlaytestLogger.LOG_DIR
	IsolatedUserConfig.end()
	print("SMOKE_RESULT fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)
