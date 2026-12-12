extends SceneTree

# Arena roster: the spawn ring keeps consuming the seeded RNG in the original order, and an explicit spawn position
# still burns the same draws (seeded runs and the tutorial depend on it).
#   godot --headless --path . --script res://tests/playtest/arena_roster_smoke.gd

const ROSTER := preload("res://game/playtest/arena_roster.gd")
const ARENA := "res://game/playtest/playtest_arena.tscn"
const RADIUS := 9.5

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		print("FAIL ", label)

## The original inline maths, kept here as the reference sequence.
func _reference(rng: RandomNumberGenerator, player_pos: Vector3) -> Vector3:
	var away := Vector2(-player_pos.x, -player_pos.z)
	var base_angle := away.angle() if away.length() > 1.0 else rng.randf() * TAU
	var angle := base_angle + rng.randf_range(-0.9, 0.9)
	var pos := Vector3(cos(angle) * RADIUS, 0.0, sin(angle) * RADIUS)
	pos.x = clampf(pos.x, -RADIUS, RADIUS)
	pos.z = clampf(pos.z, -RADIUS, RADIUS)
	return pos

func _run() -> void:
	for seed_value in [1, 7, 4242]:
		var a := RandomNumberGenerator.new()
		var b := RandomNumberGenerator.new()
		a.seed = seed_value
		b.seed = seed_value
		var roster = ROSTER.new(a, 201, RADIUS)
		var stand: Array[Vector3] = [Vector3.ZERO, Vector3(6, 0, 3), Vector3(0.2, 0, -0.3), Vector3(-7, 0, -2), Vector3(0.5, 0, 0.5)]
		var same := true
		for i in 20:
			var p := stand[i % stand.size()]
			same = same and roster.ring_position(p).is_equal_approx(_reference(b, p))
		_check(same, "ring positions match the reference sequence (seed %d)" % seed_value)
		_check(a.randi() == b.randi(), "both generators are in the same state after 20 draws (seed %d)" % seed_value)
	_check(ROSTER.new(RandomNumberGenerator.new(), 201, RADIUS).next_id == 201, "ids start at the first stable id")

	# Through the real arena: an explicit position (spawn_enemy) consumes the same draws as a ring spawn.
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.endless = true
	PlaytestSession.intro_seen = true
	PlaytestSession.fixed_seed = 99
	var arena := (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	for i in 240:
		await physics_frame
		if bool(arena.get("ready_ok")):
			break
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var first: Node = arena.spawn_enemy(&"grunt", Vector3(2, 0, 2))
	_reference(rng, Vector3.ZERO)  # the explicit spawn still draws
	var second: Node = arena.spawn_enemy(&"grunt")
	var expected := _reference(rng, Vector3.ZERO)
	_check(first.get("stable_id") != second.get("stable_id") and int(second.get("stable_id")) == int(first.get("stable_id")) + 1, "ids count up per spawn")
	_check((second as Node3D).global_position.is_equal_approx(expected), "ring spawn after an explicit spawn lands on the expected draw (%s vs %s)" % [str((second as Node3D).global_position), str(expected)])
	PlaytestSession.fixed_seed = -1
	PlaytestSession.endless = false
	print("ARENA_ROSTER_SMOKE checks=%d failures=%d %s" % [_checks, _failures.size(), str(_failures)])
	quit(1 if not _failures.is_empty() else 0)
