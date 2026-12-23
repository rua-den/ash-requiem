extends SceneTree

# Headless smoke for ProceduralLocomotion (player) and the enemy models' walk clips (grunt, elite).
#   godot --headless --path . --script res://tests/playtest/anim_smoke.gd

const KEY_W := 87
const GRUNT := preload("res://game/enemy/grunt.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")

class FakePlayer extends Node3D:
	var motor := Node3D.new()
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func receive_enemy_attack(_p: Dictionary) -> String:
		return "hit"
	func is_dead() -> bool:
		return false

var _failures := 0
var _player: Node3D

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures += 1

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	event.keycode = code as Key
	event.pressed = pressed
	_player.collector.accept_input_event(event)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

## Largest deviation of any animated part from its stored rest transform.
func _max_dev(loco: ProceduralLocomotion, legs_only := false) -> float:
	var worst := 0.0
	for p in loco._parts:
		if legs_only and not (String(p.key).begins_with("Foot") or String(p.key).begins_with("Shin") or String(p.key).begins_with("Leg")):
			continue
		var n: Node3D = p.node
		worst = maxf(worst, (n.position - (p.rest_pos as Vector3)).length())
		worst = maxf(worst, (n.rotation - (p.rest_rot as Vector3)).length() * 0.5)
	return worst

func _gait(node_a: Node3D, node_b: Node3D, frames: int) -> Dictionary:
	var za: Array[float] = []
	var zb: Array[float] = []
	for i in frames:
		await physics_frame
		za.append(node_a.position.z)
		zb.append(node_b.position.z)
	var mean_a := 0.0
	var mean_b := 0.0
	for i in frames:
		mean_a += za[i] / frames
		mean_b += zb[i] / frames
	var cov := 0.0
	var amp_a := 0.0
	var amp_b := 0.0
	for i in frames:
		cov += (za[i] - mean_a) * (zb[i] - mean_b)
		amp_a = maxf(amp_a, absf(za[i] - mean_a))
		amp_b = maxf(amp_b, absf(zb[i] - mean_b))
	return {"cov": cov, "amp": minf(amp_a, amp_b)}

func _part(loco: ProceduralLocomotion, key: String) -> Node3D:
	for p in loco._parts:
		if p.key == key:
			return p.node
	return null

func _run() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	_player = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(_player)
	await _frames(30)
	var loco := _player.get_node("Locomotion") as ProceduralLocomotion
	_check(loco != null and loco._parts.size() > 20, "player locomotion has parts (%d)" % loco._parts.size())
	var foot_l := _player.get_node("Motor/Body/FootL") as Node3D
	var foot_r := _player.get_node("Motor/Body/FootR") as Node3D
	var rest_z := foot_l.position.z
	_check(_max_dev(loco, true) < 0.005 and _max_dev(loco) < 0.1, "idle near rest (legs %.4f, all %.4f)" % [_max_dev(loco, true), _max_dev(loco)])

	_key(KEY_W, true)
	await _frames(40)
	var g: Dictionary = await _gait(foot_l, foot_r, 90)
	_check(_player.get_state_label() == "move", "player moving: " + _player.get_state_label())
	_check(float(g.amp) > 0.1, "player foot swing amplitude %.3f > 0.1" % float(g.amp))
	_check(float(g.cov) < 0.0, "player feet alternate (cov %.3f < 0)" % float(g.cov))
	_check(loco.get_walk_weight() > 0.6, "walk weight high while moving (%.2f)" % loco.get_walk_weight())
	_key(KEY_W, false)
	await _frames(60)
	_check(_player.get_state_label() == "idle", "player idle again: " + _player.get_state_label())
	_check(_max_dev(loco, true) < 0.005 and _max_dev(loco) < 0.1, "player returns to rest after stop (legs %.4f, all %.4f)" % [_max_dev(loco, true), _max_dev(loco)])
	_check(absf(foot_l.position.z - rest_z) < 0.02, "foot back at rest z")

	# 10 s of start/stop, then the rest pose must be reached again (no drift).
	for cycle in 5:
		_key(KEY_W, true)
		await _frames(60)
		_key(KEY_W, false)
		await _frames(60)
	await _frames(60)
	_check(_max_dev(loco, true) < 0.005 and _max_dev(loco) < 0.1, "no drift after 10s start/stop (legs %.4f, all %.4f)" % [_max_dev(loco, true), _max_dev(loco)])
	_check((_player.get_node("Motor/Body") as Node3D).rotation.length() < 0.02, "body lean upright at idle")

	# Grunt and elite walking in toward a stationary fake player.
	for kind in ["grunt", "elite"]:
		var r3 := Node3D.new()
		root.add_child(r3)
		var fake := FakePlayer.new()
		r3.add_child(fake)
		var director := AshGruntDirector.new()
		r3.add_child(director)
		var e: AshGrunt = (GRUNT if kind == "grunt" else ELITE).instantiate()
		r3.add_child(e)
		e.global_position = Vector3(0, 0, 14)
		e.setup(fake, director, 700, 20.0)
		# Enemies wear a rigged model: a walk or run clip plays while they close in on the player.
		var emodel := e.get_node("Body/Model") as AshEnemyModel
		_check(emodel != null and emodel.animator != null, "%s wears an animated model" % kind)
		e.global_position = Vector3(0, 0, 14 if kind == "grunt" else 4.4) # the elite lunges from afar; walk it in from melee range
		await _frames(30)
		var clip := emodel.animator.current_clip
		var names: Dictionary = AshEnemyAnimator.RIGS[emodel.rig]
		_check(clip == names["walk"] or clip == names["run"], "%s plays a walk clip while approaching (%s)" % [kind, clip])
		r3.queue_free()
		await _frames(2)

	print("anim_smoke failed:%d" % _failures)
	quit(1 if _failures > 0 else 0)
