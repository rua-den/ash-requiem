extends "res://tests/playtest/support/smoke_base.gd"

# P3-F07 layout matrix: three live stock grunts (real AI, real arena, real attack director) in wall, corner, crowded and
# line-of-sight-blocked layouts, 30 s each at 60 ticks/s. Per layout: the player is never trapped or dropped, grunts never
# collapse into one point, the director never exceeds its attacker cap, every grunt that is not walled off is granted a
# token (no starvation), and the hard lock only ever names a live enemy while it is cycled.
#   godot --headless --path . --script res://tests/playtest/ground_layout_smoke.gd

const TICKS := 1800
const ARENA_LIMIT := 11.9
const MIN_SEPARATION := 0.3

## name -> {player, grunts (Array[Vector3]), wall (optional [center, size]), blocked (grunt indexes that may stay behind the wall)}
const LAYOUTS := {
	"corner": {"player": Vector3(11.0, 0.1, 11.0), "grunts": [Vector3(7, 0, 7), Vector3(11, 0, 6), Vector3(6, 0, 11)]},
	"flat_wall": {"player": Vector3(0, 0.1, 11.3), "grunts": [Vector3(-4, 0, 8), Vector3(0, 0, 7), Vector3(4, 0, 8)]},
	"crowd_stack": {"player": Vector3(0, 0.1, 0), "grunts": [Vector3(0, 0, -4), Vector3(0.5, 0, -4.5), Vector3(-0.5, 0, -4.5)]},
	"surround": {"player": Vector3(0, 0.1, 0), "grunts": [Vector3(-4, 0, -3), Vector3(4, 0, -3), Vector3(0, 0, 5)]},
	"los_blocked": {
		"player": Vector3(0, 0.1, 0),
		"grunts": [Vector3(-2, 0, -5), Vector3(0, 0, -5), Vector3(2, 0, -5)],
		"wall": [Vector3(0, 1.5, -2.5), Vector3(6, 3, 0.5)],
	},
}

var _arena: Node
var _player: Node3D

func _bound(action: StringName) -> int:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return int((ev as InputEventKey).physical_keycode)
	return 0

func _run() -> void:
	IsolatedUserConfig.begin("ground_layout_smoke")
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	_arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	root.add_child(_arena)
	await _frames(5)
	_arena.set("ready_ok", false)
	_player = _arena.get("player")
	input_target = _player
	_player.set("health", 1000000.0)
	_player.set("max_health", 1000000.0)
	for name: String in LAYOUTS:
		await _run_layout(name, LAYOUTS[name])
	_arena.queue_free()
	_player = null
	await _frames(3)
	IsolatedUserConfig.end()
	_finish("GROUND_LAYOUT_SMOKE")

func _run_layout(layout_name: String, layout: Dictionary) -> void:
	for g in (_arena.get("grunts") as Array).duplicate():
		_arena.despawn_enemy(g)
	var director: AshGruntDirector = _arena.get("director")
	director.reset()
	var motor := _player.get("motor") as CharacterBody3D
	motor.velocity = Vector3.ZERO
	motor.global_position = layout["player"]
	var wall: StaticBody3D = null
	if layout.has("wall"):
		wall = StaticBody3D.new()
		wall.name = "LayoutWall"
		wall.collision_layer = 1
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = (layout["wall"] as Array)[1]
		shape.shape = box
		wall.add_child(shape)
		root.add_child(wall)
		wall.global_position = (layout["wall"] as Array)[0]
	var grunts: Array[Node] = []
	for at: Vector3 in layout["grunts"]:
		grunts.append(_arena.spawn_enemy(&"grunt", at))
	await _frames(4)
	var falls_before := int(_arena.get("player_falls"))
	var enemy_falls_before := int(_arena.get("enemy_falls"))
	var selector: AshTargetSelector = _arena.get("selector")
	var tokens_seen: Dictionary = {}
	var max_attackers := 0
	var cap_breaks := 0
	var invalid_locks := 0
	var max_extent := 0.0
	var min_separation := INF
	var lock_key := _bound(&"target_lock")
	var switch_key := _bound(&"target_switch")
	for t in TICKS:
		if t == 30:
			_tap(lock_key)
		elif t > 30 and t % 120 == 0:
			_tap(switch_key)
		await physics_frame
		var attackers := director.attacker_count()
		max_attackers = maxi(max_attackers, attackers)
		if attackers > director.max_attackers:
			cap_breaks += 1
		var locked := selector.get_locked_id()
		if locked != 0 and not grunts.any(func(g: Node) -> bool: return is_instance_valid(g) and int(g.get("stable_id")) == locked and (_arena.get("grunts") as Array).has(g)):
			invalid_locks += 1
		var p := motor.global_position
		max_extent = maxf(max_extent, maxf(absf(p.x), absf(p.z)))
		for i in grunts.size():
			if director.has_token(grunts[i]):
				tokens_seen[i] = true
			for j in range(i + 1, grunts.size()):
				min_separation = minf(min_separation, (grunts[i] as Node3D).global_position.distance_to((grunts[j] as Node3D).global_position))
	var label := "%s:" % layout_name
	print("%s attackers max=%d tokens=%s min_separation=%.2f extent=%.2f" % [label, max_attackers, str(tokens_seen.keys()), min_separation, max_extent])
	_check(int(_arena.get("player_falls")) == falls_before, "%s no player fall" % label)
	_check(int(_arena.get("enemy_falls")) == enemy_falls_before, "%s no enemy fall" % label)
	_check(max_extent <= ARENA_LIMIT, "%s player stayed inside the arena (%.2f)" % [label, max_extent])
	_check(cap_breaks == 0, "%s attacker cap respected (max %d, cap %d)" % [label, max_attackers, director.max_attackers])
	_check(invalid_locks == 0, "%s lock never named a dead or removed enemy (%d bad ticks)" % [label, invalid_locks])
	_check(min_separation >= MIN_SEPARATION, "%s grunts never collapsed onto one point (%.2f)" % [label, min_separation])
	_check(not tokens_seen.is_empty(), "%s the encounter was not deadlocked: someone attacked" % label)
	if not layout.has("wall"):
		_check(tokens_seen.size() == grunts.size(), "%s no grunt starved of attack tokens (%d of %d)" % [label, tokens_seen.size(), grunts.size()])
	# Not trapped: with the grunts parked, at least one of eight directions moves the player 2 m within a second.
	for g in grunts:
		if is_instance_valid(g):
			_arena.despawn_enemy(g)
	var escaped := false
	for d: Vector2 in [Vector2(0, -1), Vector2(1, -1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0), Vector2(-1, -1)]:
		var start := motor.global_position
		_dir(d, true)
		await _frames(60)
		_dir(d, false)
		if motor.global_position.distance_to(start) >= 2.0:
			escaped = true
			break
	_check(escaped, "%s player can still walk away afterwards (not trapped)" % label)
	if wall != null:
		wall.queue_free()
	await _frames(2)

func _dir(d: Vector2, on: bool) -> void:
	if d.x < 0: _key_action(&"move_left", on)
	if d.x > 0: _key_action(&"move_right", on)
	if d.y < 0: _key_action(&"move_up", on)
	if d.y > 0: _key_action(&"move_down", on)

func _key_action(action: StringName, pressed: bool) -> void:
	var code := _bound(action)
	_key(code, pressed)
