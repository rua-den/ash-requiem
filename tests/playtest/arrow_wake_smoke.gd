extends SmokeBase
## The arrow's wake starts where the arrow is drawn, not where the last simulation tick left it: drawn above 60 FPS,
## a head on the tick pose slides back and forth along the shaft.
##   godot --headless --path . --script res://tests/playtest/arrow_wake_smoke.gd

class AfterFrame extends Node:
	signal done
	func _process(_delta: float) -> void:
		done.emit()

func _run() -> void:
	var after := AfterFrame.new()
	after.process_priority = 100000
	root.add_child(after)
	var holder := Node3D.new()
	root.add_child(holder)
	var spec := BowTuning.shared().shot_for(&"bow_light")
	Engine.max_fps = 240
	await physics_frame
	var arrow := BowArrow.spawn(holder, Vector3(0, 20.0, 0), Vector3(0, 0, -spec.speed_mps), spec, {&"damage": 1.0}, 1, 1, 7)
	var wake := arrow.get_node("Trail/Wake") as AshTrailRibbon
	var worst := 0.0
	var between_ticks := 0
	var samples := 0
	for i: int in 400:
		await after.done
		if arrow.state != BowArrow.State.FLYING or samples >= 40:
			break
		if wake.count < 3 or arrow.age_ticks < 3:
			continue
		var head: Vector4 = wake._points[wake._head]
		var drawn := arrow.get_global_transform_interpolated().origin
		worst = maxf(worst, Vector3(head.x, head.y, head.z).distance_to(drawn))
		between_ticks += 1 if drawn.distance_to(arrow.global_position) > 0.02 else 0
		samples += 1
	Engine.max_fps = 0
	_check(samples > 10 and between_ticks > 0, "frames were drawn between ticks (%d of %d)" % [between_ticks, samples])
	_check(worst < 0.01, "wake head stays on the drawn arrow (worst %.3f m)" % worst)
	holder.queue_free()
	await process_frame
	_finish("ARROW_WAKE")
