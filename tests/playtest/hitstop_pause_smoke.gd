extends SmokeBase
## R-1-06: a pause inside a local hitstop keeps the ticks that were left.
##   godot --headless --path . --script res://tests/playtest/hitstop_pause_smoke.gd

func _run() -> void:
	var stop := LocalHitstop.new()
	await physics_frame
	stop.request(0.1, Engine.get_physics_frames())
	await _frames(2)
	_check(stop.is_held(), "hitstop holds after contact")
	var left := stop.remaining_ticks()
	paused = true
	await _frames(20)
	_check(stop.remaining_ticks() == left, "paused ticks do not count (%d -> %d)" % [left, stop.remaining_ticks()])
	paused = false
	await _frames(1)
	_check(stop.is_held() and stop.remaining_ticks() == left - 1, "resume continues the hold (%d -> %d)" % [left, stop.remaining_ticks()])
	await _frames(left)
	_check(not stop.is_held(), "hitstop ends after its own length")
	# A second pause must not shift a hold requested after the first one.
	stop.request(0.05, Engine.get_physics_frames())
	await _frames(1)
	_check(stop.remaining_ticks() == 3, "a hold after a pause lasts its own length (%d)" % stop.remaining_ticks())
	_finish("HITSTOP_PAUSE_SMOKE")
