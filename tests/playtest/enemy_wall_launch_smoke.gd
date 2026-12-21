extends "res://tests/playtest/support/smoke_base.gd"

# Regression R-5-01: an outward wall/corner clamp must not ground an airborne hurtbox.
const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const GRUNT := preload("res://game/enemy/grunt.tscn")
const LAUNCHER := preload("res://game/combat/moveset/aerial/launcher.tres")
const DIRS: Array[Vector3] = [
	Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK,
	Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1),
]
const TOLERANCE := 0.001

class LaunchTrace:
	var _hurtbox: Area3D
	var _hurtbox_offset: float
	var apex := 0.0
	var peak_height_gap := 0.0
	var peak_hurtbox_gap := 0.0
	var air_wall_ticks := 0
	var max_extent := 0.0
	var landed := false

	func _init(enemy: AshGrunt) -> void:
		_hurtbox = enemy.get_node("Hurtbox") as Area3D
		_hurtbox_offset = _hurtbox.position.y

	func sample(enemy: AshGrunt, extent: float) -> void:
		var p := enemy.global_position
		var edge := maxf(absf(p.x), absf(p.z))
		max_extent = maxf(max_extent, edge)
		if enemy.is_airborne():
			var h := enemy.air_height()
			apex = maxf(apex, h)
			peak_height_gap = maxf(peak_height_gap, absf(p.y - h))
			peak_hurtbox_gap = maxf(peak_hurtbox_gap, absf(_hurtbox.global_position.y - _hurtbox_offset - h))
			if h > TOLERANCE and is_equal_approx(edge, extent):
				air_wall_ticks += 1
		elif apex > 0.0 and not enemy.air.airborne and enemy.get_state_label() == "getup" and absf(p.y) < TOLERANCE:
			landed = true

var _pressed: Dictionary = {}
var _motor: CharacterBody3D

func _run() -> void:
	IsolatedUserConfig.begin("enemy_wall_launch_smoke")
	await _stock_combat_lab()
	await _boundary_matrix()
	IsolatedUserConfig.end()
	_finish("ENEMY_WALL_LAUNCH_SMOKE")

# Live PLAY Wave 1, default gear and authored spawn timings, fixed seed for repeatability.
# The bot only reads state and emits keys: no teleports, artificial spawns or direct hit injection.
func _stock_combat_lab() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 23
	var arena := ARENA.instantiate() as Node3D
	root.add_child(arena)
	var player: Node = arena.player
	_motor = player.motor
	await _frames(34)
	var grunt: AshGrunt = arena.grunts[0] as AshGrunt if not arena.grunts.is_empty() else null
	_check(arena.runner != null and arena.wave == 1 and grunt != null, "stock: authored wave and natural grunt")
	if grunt == null:
		arena.queue_free()
		await _frames(3)
		return
	await _go(Vector3(11.39, 0, 0), 190)
	await _frames(220)
	await _go(Vector3(11.45, 0, 6.0), 95)
	await _frames(50)
	# Lure the grunt east, sweep along the boundary, then cross onto its interior side.
	await _go(grunt.global_position - Vector3(1.4, 0, 0), 80, 0.28)
	_move_toward(grunt.global_position - _motor.global_position)
	await _frames(5)
	_move_toward(Vector3.ZERO)
	# Heavy whiffs here; its normal movement and recovery set up the underlying launcher route.
	_tap(KEY_K)
	await _frames(48)
	await _go(grunt.global_position - Vector3(1.55, 0, 0), 36, 0.25)
	_move_toward(grunt.global_position - _motor.global_position)
	await _frames(4)
	_move_toward(Vector3.ZERO)
	var trace := LaunchTrace.new(grunt)
	_tap(KEY_O)
	for i in 75:
		await physics_frame
		trace.sample(grunt, arena.ARENA_RADIUS)
	_check(grunt.receiver.last_event.get("style_event", &"") == &"launcher_hit" and grunt.air.launches == 1, "stock: real keyboard launcher hit")
	_assert_trace("stock PLAY", trace, arena.ARENA_RADIUS, true)
	_check(arena.player_falls == 0 and arena.enemy_falls == 0, "stock: no arena recovery or despawn")
	arena.queue_free()
	await _frames(3)

# Exact boundary controls on the real grunt state machine. These fixtures deliberately set positions and inject the
# shipped launcher payload; the authored route above is the independent position-and-hit reachability check.
func _boundary_matrix() -> void:
	var hosts := Node3D.new()
	root.add_child(hosts)
	var extent := 11.0
	var ground := Node3D.new()
	hosts.add_child(ground)
	var grunts: Array[AshGrunt] = []
	var traces: Array[LaunchTrace] = []
	var dirs := DIRS.duplicate()
	dirs.append(Vector3.ZERO)  # inboard control
	for d: Vector3 in dirs:
		ground.position = d * extent
		AshEnemyMotion.move_clamped(ground, d, 0.0, extent)
		_check(ground.position.is_equal_approx(d * extent), "ground: unchanged clamp %s" % d)
		var target := Node3D.new()
		var motor := Node3D.new()
		motor.name = "Motor"
		target.add_child(motor)
		hosts.add_child(target)
		motor.position = d * (extent - 2.0) if d != Vector3.ZERO else Vector3.LEFT * 2.0
		var grunt := GRUNT.instantiate() as AshGrunt
		hosts.add_child(grunt)
		grunt.position = d * extent
		grunt.setup(target, null, 400 + grunts.size(), extent)
		grunts.append(grunt)
		traces.append(LaunchTrace.new(grunt))
		grunt.receiver.apply_damage(LAUNCHER.payload)
	for tick in 60:
		await physics_frame
		for i in grunts.size():
			traces[i].sample(grunts[i], extent)
	for i in grunts.size():
		_assert_trace("fixture %s" % dirs[i], traces[i], extent, dirs[i] != Vector3.ZERO)
	hosts.queue_free()
	await _frames(3)

func _assert_trace(label: String, trace: LaunchTrace, extent: float, expect_wall: bool) -> void:
	print("WALL_LAUNCH %s apex=%.6f body_gap=%.6f hurtbox_gap=%.6f wall_ticks=%d extent=%.6f landed=%s" % [
		label, trace.apex, trace.peak_height_gap, trace.peak_hurtbox_gap, trace.air_wall_ticks, trace.max_extent, trace.landed
	])
	_check(trace.apex > 1.0 and trace.max_extent <= extent + TOLERANCE and trace.landed, "%s: bounded full arc and get-up" % label)
	_check((trace.air_wall_ticks > 0) == expect_wall, "%s: wall/control condition exercised" % label)
	_check(trace.peak_height_gap <= TOLERANCE and trace.peak_hurtbox_gap <= TOLERANCE, "%s: body and hurtbox track air height on every tick" % label)

func _key(code: int, down: bool) -> void:
	if bool(_pressed.get(code, false)) == down:
		return
	_pressed[code] = down
	var e := InputEventKey.new()
	e.keycode = code as Key
	e.physical_keycode = code as Key
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _move_toward(v: Vector3) -> void:
	# Default arena camera is fixed at 45 degrees; preserve the 8-way keyboard input.
	var direction := Vector3(v.x, 0.0, v.z).normalized()
	var right := direction.dot(Vector3(0.7071068, 0.0, -0.7071068))
	var back := direction.dot(Vector3(0.7071068, 0.0, 0.7071068))
	_key(KEY_D, right > 0.38)
	_key(KEY_A, right < -0.38)
	_key(KEY_S, back > 0.38)
	_key(KEY_W, back < -0.38)

func _go(to: Vector3, max_ticks: int, tol: float = 0.12) -> void:
	for i in max_ticks:
		var delta := to - _motor.global_position
		delta.y = 0.0
		if delta.length() < tol:
			break
		_move_toward(delta)
		await physics_frame
	_move_toward(Vector3.ZERO)
