extends SmokeBase
## Demon Kagari's body adapter: every pose, the two forms, the enemy look hooks and per-instance materials.

const BODY := preload("res://game/campaign/garden/boss/demon_kagari_body.gd")


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	KagariR34Model.preload_assets()
	var body := BODY.new()
	var other := BODY.new()
	world.add_child(body)
	world.add_child(other)
	await _frames(3)
	_check(body.model != null and body.model.skeleton != null and body.model.animator != null, "R34 rig bound")
	_check(body.find_children("*", "BowShooter", true, false).is_empty() and body.model.get_parent() == body, "no player kit")
	print("GARDEN_BODY load_ms=", snappedf(body.load_ms, 0.1), " second=", snappedf(other.load_ms, 0.1))
	for p: int in BODY.Pose.values():
		for mirrored: bool in [false, true]:
			body.play(p, 0.4, mirrored)
			await _frames(12)
			var clip := body.model.animation_player.assigned_animation
			_check(clip != "" and body.model.animation_player.has_animation(clip), "pose %s has a clip" % BODY.Pose.keys()[p])
	var whip := body._whip
	var bow := body._bow.root
	body.play(BODY.Pose.DRAW, 0.9)
	await _frames(55)
	_check(bow.global_position.distance_to(body.model.palm_position(true)) < 0.05, "drawn bow sits in the left palm")
	_check(body._bow.arrow.visible, "arrow nocked")
	_check(whip.get_parent() == body._hip, "whip on the hip while the bow is out")
	body.play(BODY.Pose.RELEASE, 0.3)
	await _frames(10)
	_check(not body._bow.arrow.visible, "arrow gone on release")
	body.play(BODY.Pose.IDLE)
	await _frames(20)
	_check(bow.get_parent() == body._back, "bow back on her back")
	_check(whip.get_parent() == body and whip.global_position.distance_to(body.model.palm_position(false)) < 0.05, "whip in the right hand")
	body.play(BODY.Pose.SWEEP_WINDUP, 0.8)
	await _frames(48)
	body.play(BODY.Pose.SWEEP, 0.15)
	await _frames(12)
	_check(whip.reach > 0.9, "chain at full reach through the sweep")
	var tip := whip.get_node("TrailTip") as Node3D
	var reach := Vector2(tip.global_position.x, tip.global_position.z).length()
	_check(reach > 3.5 and reach < 5.2, "chain tip reaches the arc (%.2f m)" % reach)

	var horns := body.find_children("Horn*", "MeshInstance3D", true, false)
	_check(horns.size() == 2 and (horns[0] as MeshInstance3D).is_visible_in_tree(), "two horns")
	body.set_size(1.4)
	_check(body.scale.is_equal_approx(Vector3.ONE * 1.4), "demon size")
	body.set_demon(false)
	_check(not (horns[0] as MeshInstance3D).visible and body.scale == Vector3.ONE, "human form: no horns, size 1.0")
	var eyes := body.model.visual.find_child("Eyes", true, false) as MeshInstance3D
	var eye := eyes.get_surface_override_material(0) as ShaderMaterial
	_check(float(eye.get_shader_parameter(&"base_energy")) == 0.0, "no eye glow")
	var cape := body.model.visual.find_child("K_Cape", true, false) as MeshInstance3D
	var cloth := cape.get_surface_override_material(0) as ShaderMaterial
	var authored := cape.mesh.surface_get_material(0) as BaseMaterial3D
	_check(cloth.get_shader_parameter(&"albedo") == authored.albedo_color, "human cloth at its authored colour")
	body.set_demon(true)
	_check(float(eye.get_shader_parameter(&"base_energy")) > 0.0, "eyes glow again")
	_check(cloth.get_shader_parameter(&"albedo") != authored.albedo_color, "demon cloth darkened")
	_check(authored.albedo_color == Color.WHITE and cape.mesh.surface_get_material(0) is StandardMaterial3D, "shared material untouched")
	var twin := other.model.visual.find_child("K_Cape", true, false) as MeshInstance3D
	_check(twin.get_surface_override_material(0) != cloth, "materials are per instance")

	body.look.play_hit_flash(true)
	body.look.apply(Color.WHITE, 0.0, Color.BLACK, 0.0, null, false, false)
	_check(float(cloth.get_shader_parameter(&"hit_energy")) > 0.0, "hit flash")
	body.look.decay(1.0)
	body.look.apply(Color(1, 0, 0), 0.5, Color(1, 0, 0), 1.0, null, false, false)
	_check(cloth.get_shader_parameter(&"hit_glow") == Color(1, 0, 0), "cue tint")
	body.look.death_tick(0.6, false)
	_check(is_equal_approx(float(cloth.get_shader_parameter(&"dissolve")), 0.6), "dissolve")
	body.look.reset()
	_check(float(cloth.get_shader_parameter(&"dissolve")) == 0.0, "reset")
	body.set_demon(true)
	_check(cloth.get_shader_parameter(&"albedo") != authored.albedo_color, "reset keeps the form's colour")
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for p: int in BODY.Pose.values():
		body.play(p, 0.2)
		await _frames(3)
	_check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) == nodes, "poses instance nothing")
	world.queue_free()
	await process_frame
	_finish("GARDEN_BODY_SMOKE")
