extends "res://tests/playtest/support/issen_arena_harness.gd"
## Vesper keys drive the production Heavy and Slam paths. Additional same-frame
## notifications stress the pool without changing the arena encounter.

var _presenter: Node3D

func _run() -> void:
	IsolatedUserConfig.begin("ground_impact")
	GameSettings.set_effects_level(0)
	await _open_arena(&"katana", 5)
	_presenter = _player.get_node("GroundImpact") as Node3D
	var aerial: AshPlayerAerial = _player.get("_aerial")
	_check(_presenter.get_child_count() == 6, "starts with a fixed pool of six instances")

	_place_player(Vector3.ZERO)
	_tap(KEY_K)
	await _frames(75)
	_check(_active_count() == 0 and int(_presenter.get("_next")) == 0, "Heavy whiff emits no ground impact")
	_tap(KEY_SPACE)
	await _frames(12)
	_tap(KEY_I)
	await _frames(105)
	_check(aerial.slams == 1 and int(_presenter.get("_next")) == 0, "empty Slam reaches the floor with no impact VFX")

	_place_player(Vector3.ZERO)
	var grunt: AshGrunt = _arena.call("spawn_enemy", &"grunt", Vector3(0.0, 0.0, -1.25)) as AshGrunt
	grunt.practice_dummy = true
	grunt.receiver.max_health = 1000.0
	grunt.receiver.reset_health()
	await _frames(5)
	_tap(KEY_K)
	_check(await _wait_for_burst(0, 75), "confirmed Heavy starts a burst at Low")
	var heavy: Variant = _presenter.get("_pool")[0]
	_check(heavy.particle_count == 4 and heavy.crack_count == 0 and heavy.direction.dot(Vector3.FORWARD) > 0.5,
		"Heavy favors the confirmed travel direction and uses the Low particle budget")
	await _frames(60)

	GameSettings.set_effects_level(2)
	_place_player(Vector3.ZERO)
	grunt.global_position = Vector3(0.0, 0.0, -1.25)
	grunt.reset_physics_interpolation()
	_tap(KEY_SPACE)
	await _frames(12)
	_tap(KEY_I)
	_check(await _wait_for_burst(1, 90), "a Slam that hits starts one grounded burst")
	var slam: Variant = _presenter.get("_pool")[1]
	_check(slam.particle_count == 12 and slam.crack_count == 5 and absf(slam.display.global_position.y) < 0.08,
		"High Slam uses radial dust and short floor cracks at floor height")
	for i: int in 18:
		_player.emit_signal("aerial_event", &"slam_land", {"hits": 3, "position": _player.motor.global_position})
	_check(_presenter.get_child_count() == 6 and _active_count() == 6, "rapid multi-target impacts reuse six slots")
	await _frames(30)
	_check(_active_count() == 0 and not _presenter.is_processing(), "bursts fade and stop processing")

	_player.emit_signal("aerial_event", &"slam_land", {"hits": 1, "position": _player.motor.global_position})
	_check(_active_count() == 1, "one burst is active before pause")
	paused = true
	await process_frame
	await process_frame
	paused = false
	_check(_active_count() == 0 and not _presenter.is_processing(), "pause clears effects before resume")
	await physics_frame
	_player.emit_signal("aerial_event", &"slam_land", {"hits": 1, "position": _player.motor.global_position})
	_check(_active_count() == 1, "the pool can be reused after resume")
	_player.emit_signal("died")
	_check(_active_count() == 0 and not _presenter.is_processing(), "death clears all visible slots")
	await _close_arena()
	_check(not is_instance_valid(_presenter), "arena teardown releases the pool")
	IsolatedUserConfig.end()
	_finish("GROUND_IMPACT_SMOKE")

func _wait_for_burst(before: int, max_ticks: int) -> bool:
	for i: int in max_ticks:
		if int(_presenter.get("_next")) != before:
			return true
		await physics_frame
	return false

func _active_count() -> int:
	var count: int = 0
	for child: Node in _presenter.get_children():
		if (child as MeshInstance3D).visible:
			count += 1
	return count
