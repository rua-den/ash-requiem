extends SmokeBase
## How close and how far each weapon's light (and heavy) still touches a world knot: the Gharoth cart roots, a
## sphere that is not an enemy, so nothing pulls or aims the swing toward it. One tap per trial from a standstill.
##   godot --headless --fixed-fps 60 --path . --script res://tests/tools/arsenal_boss_bot/reach_probe.gd

const ARENA := preload("res://game/playtest/playtest_arena.tscn")
const Socket := preload("res://game/campaign/gharoth/route/root_socket.gd")
const DISTANCES: Array[float] = [0.6, 1.0, 1.4, 1.8, 2.4, 3.0, 4.0, 6.0]

func _run() -> void:
	IsolatedUserConfig.begin("arsenal_reach")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	var arena := ARENA.instantiate() as Node3D
	root.add_child(arena)
	current_scene = arena
	arena.set_physics_process(false)
	var player: Node3D = arena.player
	input_target = player
	await _frames(10)
	var socket := Socket.new()
	socket.receiver_id = 81001
	socket.team_id = 2
	socket.name = "HitReceiver"
	var node := Node3D.new()
	arena.add_child(node)
	node.add_child(socket)
	var zone := Hurtbox.new()
	zone.collision_layer = 16
	zone.collision_mask = 0
	node.add_child(zone)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.76
	shape.shape = sphere
	zone.add_child(shape)
	var touched := [0]
	socket.touched.connect(func(_source: StringName) -> void: touched[0] += 1)
	var home: Vector3 = player.motor.global_position
	# The height of a grove root above Kane's feet.
	var lift := 1.0
	for id: StringName in [&"katana", &"gauntlets", &"twin_blades", &"chain_whip", &"bow"]:
		player.set_loadout(WeaponRegistry.build_loadout([id]))
		for key: Key in [KEY_J, KEY_K]:
			var reached: Array[float] = []
			for distance in DISTANCES:
				player.motor.global_position = home
				player.motor.velocity = Vector3.ZERO
				player.motor.facing = Vector3.FORWARD
				node.global_position = home * Vector3(1, 0, 1) + Vector3(0, lift, -distance)
				await _frames(3)
				var before: int = touched[0]
				_key(key, true)
				await _frames(2 if id != &"bow" or key == KEY_J else 70)
				_key(key, false)
				await _frames(80)
				if touched[0] > before:
					reached.append(distance)
			print("REACH %s %s touches at %s m" % [id, "light" if key == KEY_J else "heavy", reached])
			_check(not reached.is_empty(), "%s can touch a knot" % id)
	IsolatedUserConfig.end()
	_finish("ARSENAL_REACH_PROBE")
