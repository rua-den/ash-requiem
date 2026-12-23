extends SceneTree
## Compares each enemy attack's strike fraction with the measured peak of its clip on both rig families (the same
## metric as measure_strike_frames.gd: fastest weapon tip or hand).
##   godot --headless --path . -s res://tests/tools/diagnostics/measure_enemy_strikes.gd

const MEASURE := preload("res://tests/tools/diagnostics/measure_strike_frames.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for model_scene in ["grunt_model", "elite_model", "caster_model", "assassin_model"]:
		var model := (load("res://game/enemy/models/%s.tscn" % model_scene) as PackedScene).instantiate() as AshEnemyModel
		root.add_child(model)
		await process_frame
		var skeleton := model.skeleton
		var blade := Basis.from_euler(Vector3(0, 0, PI * 0.5)) * Vector3.RIGHT
		var table: Dictionary = AshEnemyAnimator.RIGS[model.rig]
		var specs := {}
		if model.clip_set == &"caster":
			specs[&"cast"] = table["cast"]
		else:
			specs = (table["attacks"] as Dictionary).duplicate()
			specs.merge((table["overrides"] as Dictionary).get(model.clip_set, {}), true)
			if model.rig == AshEnemyAnimator.RIG_UAL:
				specs[&"bash"] = AshEnemyAnimator.BASH
		print("== ", model_scene)
		for tag: StringName in specs:
			var spec: Array = specs[tag]
			var anim := model.animation_player.get_animation(spec[0])
			var series: Dictionary = MEASURE.speed_series(skeleton, anim, skeleton.find_bone(table["main_bone"]), skeleton.find_bone(table["off_bone"]), blade)
			var line := "  %-9s %-18s length %.3f strike %.3f | measured" % [tag, spec[0], anim.length, spec[1]]
			for key in series:
				line += " %s %.3f" % [key, MEASURE.peak_fraction(series[key], anim.length)]
			print(line)
		model.queue_free()
	quit(0)
