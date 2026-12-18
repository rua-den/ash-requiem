extends SceneTree

# Headless: grunt, elite and caster wear a rigged KayKit model; it animates from the enemy state,
# dies with the enemy, and a pooled enemy reuses the same single model without leaks or duplicates.
#   godot --headless --path . --script res://tests/playtest/enemy_model_smoke.gd

const GRUNT := preload("res://game/enemy/grunt.tscn")
const ELITE := preload("res://game/enemy/elite.tscn")
const CASTER := preload("res://game/enemy/caster/caster.tscn")

class FakePlayer extends Node3D:
	var motor := Node3D.new()
	func _init() -> void:
		motor.name = "Motor"
		add_child(motor)
	func receive_enemy_attack(_p: Dictionary) -> String:
		return "miss"
	func is_dead() -> bool:
		return false

var _fail := 0

func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1

func _step(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	call_deferred("_run")

func _models(e: Node) -> Array:
	return e.find_children("*", "AshEnemyModel", true, false)

func _meshes(e: Node) -> int:
	return e.find_children("*", "MeshInstance3D", true, false).size()

func _spawn(parent: Node, scene: PackedScene, pos: Vector3, player: Node, id: int) -> Node3D:
	var e: Node3D = scene.instantiate()
	parent.add_child(e)
	e.global_position = pos
	e.call("setup", player, null, id, 30.0)
	return e

func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var fake := FakePlayer.new()
	world.add_child(fake)

	# 1. Every enemy type has exactly one model with the rig, every clip the animator asks for, and a posed (not T-pose) idle.
	var kinds := {"grunt": GRUNT, "elite": ELITE, "caster": CASTER}
	var spawned: Dictionary = {}
	var i := 0
	for kind in kinds:
		var e := _spawn(world, kinds[kind], Vector3(20 + i * 4, 0, 20), null, 900 + i)
		spawned[kind] = e
		i += 1
		await _step(3)
		var models := _models(e)
		_check(models.size() == 1, "%s has exactly one AshEnemyModel" % kind)
		var m: AshEnemyModel = models[0]
		_check(m.skeleton != null and m.animation_player != null and m.animator != null, "%s model has skeleton, animation player and animator" % kind)
		var missing: Array[String] = []
		for clip in AshEnemyAnimator.enemy_clips(m.clip_set):
			if not m.animation_player.has_animation(clip):
				missing.append(clip)
		_check(missing.is_empty(), "%s rig has every clip the animator uses %s" % [kind, str(missing)])
		_check(m.animator.current_clip == SkeletalAnimator.IDLE, "%s idles (%s), not T-pose" % [kind, m.animator.current_clip])
		_check(m.body_materials.size() >= 8 and not m.eye_materials.is_empty(), "%s model has body and eye materials (%d / %d)" % [kind, m.body_materials.size(), m.eye_materials.size()])
		var tinted_ok := true
		for entry in m.body_materials:
			if not (e._mats as Array).has(entry):
				tinted_ok = false
		_check(tinted_ok and e._all_mats.size() == m.body_materials.size() + m.eye_materials.size(), "%s hit-flash and dissolve lists include the model materials" % kind)
		_check(m.visual != null and m.visual.get_child_count() == 1, "%s model instance is not duplicated" % kind)
	var gm: AshEnemyModel = _models(spawned["grunt"])[0]
	var em: AshEnemyModel = _models(spawned["elite"])[0]
	_check(em.model_scale > gm.model_scale * 1.3, "elite is clearly larger than a grunt (%.2f vs %.2f)" % [em.model_scale, gm.model_scale])
	_check(em.eye_color != gm.eye_color and em.tint != gm.tint, "elite has its own tint and eye colour")

	# 2. Locomotion: a grunt walking toward the player plays a walk/run clip.
	var g := spawned["grunt"] as AshGrunt
	g.setup(fake, null, 910, 30.0)
	g.global_position = Vector3(0, 0, 12)
	await _step(30)
	var walk_clips := [AshEnemyAnimator.WALK_CLIP, SkeletalAnimator.RUN]
	_check(g.state == AshGrunt.State.APPROACH and walk_clips.has(gm.animator.current_clip), "approaching grunt plays a walk clip (%s)" % gm.animator.current_clip)

	# 3. Windup follows the logic's own timer; the strike clip is an attack clip.
	g.state = AshGrunt.State.WINDUP
	g.set("_windup_len", 0.7)
	g.set("_timer", 0.1)
	await _step(2)
	var chop: String = SkeletalAnimator.CHOP[0]
	_check(gm.animator.current_clip == chop, "windup plays the attack clip (%s)" % gm.animator.current_clip)
	var pos_early: float = gm.animation_player.current_animation_position
	g.set("_timer", 0.6)
	await _step(2)
	var pos_late: float = gm.animation_player.current_animation_position
	_check(pos_late > pos_early + 0.1 and gm.animation_player.speed_scale == 0.0, "windup pose is driven by windup progress (%.2f -> %.2f)" % [pos_early, pos_late])
	g.state = AshGrunt.State.ACTIVE
	await _step(2)
	_check(gm.animation_player.speed_scale > 0.0 and gm.animation_player.current_animation_position >= pos_late - 0.01, "strike plays on after the windup")
	g.state = AshGrunt.State.APPROACH

	# 4. Hit reaction, elite attack kinds, caster shot.
	g.get_node("HitReceiver").apply_damage({"damage": 1.0, "style_event": "light_1"})
	await _step(2)
	_check(gm.animator.current_clip == SkeletalAnimator.HIT, "hit plays the hit clip (%s)" % gm.animator.current_clip)
	var el := spawned["elite"] as AshElite
	el.setup(fake, null, 911, 30.0)
	el.global_position = Vector3(0, 0, 14)
	await _step(3)
	el.call("_begin_windup", "sweep")
	await _step(3)
	_check(em.animator.current_clip == SkeletalAnimator.SPINNING[0], "elite sweep plays the spin clip (%s)" % em.animator.current_clip)
	el.call("_end_attack")
	el.call("add_posture", 100.0)
	await _step(3)
	_check(el.is_broken() and em.animator.current_clip == AshEnemyAnimator.STAGGER_CLIP, "broken elite plays the stagger clip (%s)" % em.animator.current_clip)
	var ca := spawned["caster"] as AshCaster
	ca.setup(fake, null, 912, 30.0)
	ca.global_position = Vector3(0, 0, 10)
	await _step(2)
	ca.state = AshCaster.State.WINDUP
	ca.set("_timer", 0.3)
	await _step(2)
	var cm: AshEnemyModel = _models(ca)[0]
	_check(cm.animator.current_clip == AshEnemyAnimator.CASTER_SHOOT[0], "caster windup plays the spell clip (%s)" % cm.animator.current_clip)

	# 5. Death: the clip plays and the model dissolves with the enemy.
	g.get_node("HitReceiver").apply_damage({"damage": 9999.0, "style_event": "light_1"})
	await _step(12)
	_check(g.is_dead() and gm.animator.current_clip == SkeletalAnimator.DEATH, "dying grunt plays the death clip (%s)" % gm.animator.current_clip)
	var dissolve := float((gm.body_materials[0]["mat"] as ShaderMaterial).get_shader_parameter(&"dissolve"))
	var eye_dissolve := float(gm.eye_materials[0].get_shader_parameter(&"dissolve"))
	_check(dissolve > 0.1 and eye_dissolve > 0.1, "model body and eyes dissolve (%.2f / %.2f)" % [dissolve, eye_dissolve])
	for e in spawned.values():
		e.queue_free()
	await _step(3)

	# 6. Pool: park / unpark / reuse keeps one model, resets pose and materials, and does not leak nodes.
	var pool := AshEnemyPool.new(world)
	for scene in [GRUNT, ELITE, CASTER]:
		pool.prewarm(scene, 1)
		var first: Node3D = pool.acquire(scene)
		var nodes0 := first.find_children("*", "", true, false).size()
		var meshes0 := _meshes(first)
		first.call("unpark", Vector3(18, 0, 18))
		first.call("setup", null, null, 920, 30.0)
		var m: AshEnemyModel = _models(first)[0]
		var all0: int = first._all_mats.size()
		var idle := m.animation_player.get_animation(SkeletalAnimator.IDLE)
		var driven_positions: Dictionary = {}
		for track in idle.get_track_count():
			if idle.track_is_enabled(track) and idle.track_get_type(track) == Animation.TYPE_POSITION_3D:
				driven_positions[String(idle.track_get_path(track).get_subname(0))] = true
		await _step(10)
		for cycle in 3:
			first.get_node("HitReceiver").apply_damage({"damage": 99999.0, "style_event": "light_1"})
			await _step(70)
			_check(pool.is_pooled(first) and not first.visible, "%s parked after death (cycle %d)" % [first.name, cycle])
			# Runtime pose modifiers, attachments or art tweaks may leave an unkeyed bone channel edited.
			var original_positions: Dictionary = {}
			var overrides: Dictionary = {}
			for bone in m.skeleton.get_bone_count():
				if not driven_positions.has(m.skeleton.get_bone_name(bone)):
					original_positions[bone] = m.skeleton.get_bone_pose_position(bone)
					var edited: Vector3 = original_positions[bone] + Vector3(0.12, 0.01 * (bone + 1), -0.17)
					m.skeleton.set_bone_pose_position(bone, edited)
					overrides[bone] = edited
			var again: Node3D = pool.acquire(scene)
			_check(again == first, "%s is handed out again" % first.name)
			var unkeyed_ok := not overrides.is_empty()
			for bone in overrides:
				if not m.skeleton.get_bone_pose_position(bone).is_equal_approx(overrides[bone]):
					unkeyed_ok = false
			_check(unkeyed_ok, "%s keeps all %d unkeyed position overrides (cycle %d)" % [first.name, overrides.size(), cycle])
			# Compare the same-tick reset with the authoritative animation sample, before any deferred update.
			var reset_pose: Array[Transform3D] = []
			for bone in m.skeleton.get_bone_count():
				reset_pose.append(m.skeleton.get_bone_pose(bone))
			var reset_clock_ok := is_zero_approx(m.animation_player.current_animation_position)
			m.animation_player.seek(0.0, true)
			var pose_ok := reset_clock_ok
			for bone in reset_pose.size():
				if not m.skeleton.get_bone_pose(bone).is_equal_approx(reset_pose[bone]):
					pose_ok = false
					break
			_check(pose_ok, "%s immediate Idle frame-zero bone pose and clock (cycle %d)" % [first.name, cycle])
			for bone in original_positions:
				m.skeleton.set_bone_pose_position(bone, original_positions[bone])
			again.call("unpark", Vector3(18, 0, 18))
			again.call("setup", null, null, 921 + cycle, 30.0)
			await _step(4)
			_check(_models(again).size() == 1 and m.visual.get_child_count() == 1, "%s still has exactly one model after reuse" % first.name)
			_check(m.animator.current_clip == SkeletalAnimator.IDLE, "%s reuse starts in the idle pose (%s)" % [first.name, m.animator.current_clip])
			var clean := true
			for mat in again._all_mats:
				if float((mat as ShaderMaterial).get_shader_parameter(&"dissolve")) != 0.0:
					clean = false
			_check(clean and again._all_mats.size() == all0, "%s materials undissolved, list unchanged (%d)" % [first.name, all0])
			_check(again.find_children("*", "", true, false).size() == nodes0 and _meshes(again) == meshes0, "%s node count flat after reuse (%d)" % [first.name, nodes0])
		first.get_node("HitReceiver").apply_damage({"damage": 99999.0, "style_event": "light_1"})
		await _step(70)
	print("enemy_model_smoke failed:%d" % _fail)
	quit(1 if _fail > 0 else 0)
