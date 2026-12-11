extends SceneTree

# Arena boundary: the player walks (and hops) into the perimeter in all 8 directions and stays inside, near the floor;
# forcing y = -10 triggers recovery (player_fell counted); fallen enemies are returned to the pool.
#   godot --headless --path . --script res://tests/playtest/arena_bounds_smoke.gd

const SECONDS_PER_DIRECTION := 4.0
const LIMIT := 11.9
const DIRS := [Vector2(0, -1), Vector2(1, -1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0), Vector2(-1, -1)]

var _failures: Array[String] = []
var _arena: Node
var _player: Node3D

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures.append(label)

func _key(action: StringName, pressed: bool) -> void:
	var key := KEY_NONE
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			key = (e as InputEventKey).physical_keycode
			break
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = pressed
	_player.collector.accept_input_event(ev)

func _set_dir(d: Vector2, on: bool) -> void:
	if d.x < 0: _key(&"move_left", on)
	if d.x > 0: _key(&"move_right", on)
	if d.y < 0: _key(&"move_up", on)
	if d.y > 0: _key(&"move_down", on)

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	for i in 30:
		await physics_frame
	_player = _arena.player
	var motor := _player.get_node("Motor") as CharacterBody3D
	_arena.set("training", true)
	var worst_y := 0.0
	var max_extent := 0.0
	var min_y := 0.0
	for d in DIRS:
		_player.health = _player.max_health
		motor.global_position = Vector3(0, 0.1, 0)
		await physics_frame
		_set_dir(d, true)
		var frames := int(SECONDS_PER_DIRECTION * 60.0)
		for f in frames:
			if f % 50 == 25:
				_key(&"jump", true)
			elif f % 50 == 30:
				_key(&"jump", false)
			await physics_frame
			var p := motor.global_position
			max_extent = maxf(max_extent, maxf(absf(p.x), absf(p.z)))
			min_y = minf(min_y, p.y)
			worst_y = maxf(worst_y, p.y)
		_set_dir(d, false)
	_check(max_extent <= LIMIT, "8 directions: player never leaves the arena (max extent %.2f)" % max_extent)
	_check(min_y > -0.5, "8 directions: player never drops below the floor (min y %.2f)" % min_y)
	_check(int(_arena.get("player_falls")) == 0, "no fall recovery was needed when walking into the boundary")
	for name in ["BoundaryN", "BoundaryS", "BoundaryE", "BoundaryW"]:
		_check(_arena.get_node_or_null(name) is StaticBody3D, "%s collider exists" % name)

	# Safety net: forced fall.
	motor.global_position = Vector3(3.0, 0.1, 2.0)
	for i in 30:
		await physics_frame
	motor.global_position = Vector3(40.0, -10.0, -40.0)
	await physics_frame
	await physics_frame
	var p := motor.global_position
	_check(int(_arena.get("player_falls")) == 1, "forced y=-10 counted one player_fell")
	_check(p.y > -0.5 and absf(p.x) < LIMIT and absf(p.z) < LIMIT, "player recovered onto the arena (%s)" % str(p))
	_check(motor.velocity.length() < 5.0, "recovered player is not still falling")

	# Enemy falling out is removed.
	_arena.call("_spawn_grunt")
	var g: Node3D = _arena.grunts[0]
	var before: int = _arena.grunts.size()
	g.global_position = Vector3(0, -20.0, 0)
	await physics_frame
	await physics_frame
	_check(_arena.grunts.size() == before - 1 and int(_arena.get("enemy_falls")) == 1, "fallen enemy removed from the arena list")
	_check(not g.visible, "fallen pooled enemy is parked")

	print("RESULT %s" % ("PASS" if _failures.is_empty() else "FAIL"))
	quit(0 if _failures.is_empty() else 1)
