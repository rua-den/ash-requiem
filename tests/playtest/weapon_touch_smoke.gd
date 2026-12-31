extends SmokeBase
## A body touching Kane is hittable by every weapon's light and neutral heavy: a held grunt and a world knot
## (no aim assist) at 0.6 m. The whip's near samples point forward, so a body as close behind it is left alone.
##   godot --headless --fixed-fps 60 --path . --script res://tests/playtest/weapon_touch_smoke.gd

const Socket := preload("res://game/campaign/gharoth/route/root_socket.gd")
const WEAPONS: Array[StringName] = [&"katana", &"gauntlets", &"twin_blades", &"chain_whip", &"bow"]
const TOUCH := 0.6
var _player: Node3D

func _run() -> void:
	IsolatedUserConfig.begin("weapon_touch")
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	for id: StringName in WEAPONS:
		for key: Key in [KEY_J, KEY_K]:
			var move := "light" if key == KEY_J else "heavy"
			_check(await _hits_grunt(id, key), "%s %s hits a grunt %.1f m ahead" % [id, move, TOUCH])
			# Gauntlets' tap heavy lunges twice (charge and release) past a knot, which is not an enemy and blocks no
			# lunge: it is measured from a step further out.
			var gap := 1.0 if id == &"gauntlets" and key == KEY_K else TOUCH
			_check(await _hits_knot(id, key, -gap), "%s %s touches a knot %.1f m ahead" % [id, move, gap])
	_check(not await _hits_knot(&"chain_whip", KEY_J, TOUCH), "whip light leaves a knot %.1f m behind alone" % TOUCH)
	var whip := WeaponRegistry.get_def(&"chain_whip")
	var lash: float = whip.find_action(whip.neutral_heavy_id).payload[&"damage"]
	var light: float = whip.find_action(whip.opener_id).payload[&"damage"]
	_check(lash >= light * 2.0, "the whip's neutral heavy hits like a heavy (%.0f against a light's %.0f)" % [lash, light])
	IsolatedUserConfig.end()
	_finish("WEAPON_TOUCH_SMOKE")

func _hits_grunt(id: StringName, key: Key) -> bool:
	await _spawn_player(id)
	var director := AshGruntDirector.new()
	root.add_child(director)
	var grunt: Node3D = (load("res://game/enemy/grunt.tscn") as PackedScene).instantiate()
	root.add_child(grunt)
	grunt.global_position = Vector3(0, 0, -TOUCH)
	grunt.setup(_player, director, 700, 400.0)
	grunt.set_physics_process(false)  # holds the gap
	_player.set_target_candidates([grunt])
	await _frames(2)
	await _press(id, key)
	var hit: bool = grunt.receiver.health < 400.0
	grunt.queue_free()
	director.queue_free()
	_player.queue_free()
	await _frames(2)
	return hit

## `z` is the knot's offset from Kane, who faces -Z.
func _hits_knot(id: StringName, key: Key, z: float) -> bool:
	await _spawn_player(id)
	var node := Node3D.new()
	root.add_child(node)
	var socket := Socket.new()
	socket.receiver_id = 81001
	socket.team_id = 2
	socket.name = "HitReceiver"
	node.add_child(socket)
	var zone := Hurtbox.new()
	zone.collision_layer = 16
	zone.collision_mask = 0
	node.add_child(zone)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.76  # a grove root knot, at a root's height
	shape.shape = sphere
	zone.add_child(shape)
	node.global_position = Vector3(0, 1.0, z)
	var touched := [0]
	socket.touched.connect(func(_source: StringName) -> void: touched[0] += 1)
	await _frames(2)
	await _press(id, key)
	node.queue_free()
	_player.queue_free()
	await _frames(2)
	return touched[0] > 0

func _spawn_player(id: StringName) -> void:
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	_player.set_loadout(WeaponRegistry.build_loadout([id]))
	input_target = _player
	await _frames(8)
	_player.motor.global_position = Vector3(0, 0.9, 0)
	_player.motor.velocity = Vector3.ZERO
	_player.motor.facing = Vector3.FORWARD

func _press(id: StringName, key: Key) -> void:
	_key(key, true)
	await _frames(70 if id == &"bow" and key == KEY_K else 2)
	_key(key, false)
	await _frames(60)
