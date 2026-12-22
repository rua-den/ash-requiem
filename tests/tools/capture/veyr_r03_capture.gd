extends SceneTree
const Journey := preload("res://tests/playtest/support/veyr_journey.gd")
## Render the production map, player and HUD on Linux, with no disk-backed chapter.
## godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 \
##   --script tests/tools/capture/veyr_r03_capture.gd
const OUTPUT := "res://.agent-work/previews/veyr-r03"
const VIEWS := {
	1: ["CPR", "A1", "A3", "B2", "bridge_gate", "04a", "04c"],
	2: ["05b", "05e", "06"],
}
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 27
	VeyrChapter.save_path = ""
	for stage: int in VIEWS:
		VeyrChapter.reset_opening()
		change_scene_to_file(VeyrChapter.MAP_ONE_SCENE if stage == 1 else VeyrChapter.MAP_TWO_SCENE)
		await scene_changed
		var arena := current_scene
		var route = arena._campaign_route
		var motor: CharacterBody3D = arena.player.motor
		for frame in 180:
			if not arena.find_children("*", "AshLoadingScreen", true, false).is_empty():
				await process_frame
			else:
				break
		arena.hud.flash("", 0.0)
		for id: String in VIEWS[stage]:
			var point: Vector3 = route.layout.point(id)
			# Stage each camera independently. The fixture seeds preceding groups
			# through the run API, then crosses the live trigger with the real hero.
			route.field.retreat()
			_prepare(route.run, id)
			route._refresh()
			motor.global_position = point + Vector3(0, 0.91, 0.25)
			arena._last_safe = motor.global_position
			motor.velocity = Vector3.ZERO
			motor.reset_physics_interpolation()
			arena.camera_rig.teleport_to_floor(point.y)
			await physics_frame
			await physics_frame
			motor.global_position.z -= 3.5 if id == "06" else 0.50
			motor.reset_physics_interpolation()
			await _simulate(5)
			arena.hud.flash("", 0.0)
			await _capture(id, motor, route)
			if id in ["A1", "B2"]:
				arena.player.grant_invulnerability(200)
				_press(&"jump", true)
				await _simulate(14)
				_press(&"jump", false)
				print("JUMP ", id, " height=", arena.player._aerial.height())
				if arena.player._aerial.height() < 0.4:
					failures += 1
				await _capture(id + "-jump", motor, route)
				# Wait for a grounded action window after the jump.
				await _simulate(55)
				for tick in 60:
					if motor.is_on_floor() and not arena.player._aerial.airborne:
						break
					await _simulate(1)
				_press(&"move_down", true)
				_press(&"dodge", true)
				await _simulate(6)
				print("DASH ", id, " ticks=", arena.player._dodge_left, " grounded=",motor.is_on_floor())
				if arena.player._dodge_left <= 0:
					failures += 1
				_press(&"dodge", false)
				_press(&"move_down", false)
				await _capture(id + "-dash", motor, route)
				await _simulate(28)
			if id == "06":
				route.field.boss.get_node("HitReceiver").apply_damage({"damage": 9999.0, "style_event": "light_1"})
				await _simulate(185)
				print("SEAL complete=",route.run.chapter_complete)
				if not route.run.chapter_complete:
					failures += 1
				await _capture("seal", motor, route)
	await Journey.cleanup(self)
	print("CAPTURE failures=", failures)
	quit(failures)

func _press(action: StringName, down: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = InputSettings.current_key(action)
	key.pressed = down
	Input.parse_input_event(key)
	Input.flush_buffered_events()

func _simulate(frames: int) -> void:
	RenderingServer.render_loop_enabled = false
	for frame in frames:
		await physics_frame
	RenderingServer.render_loop_enabled = true

func _capture(id: String, motor: CharacterBody3D, route) -> void:
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = size
		await process_frame
		await RenderingServer.frame_post_draw
		var begin := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		var elapsed := Time.get_ticks_usec() - begin
		var image := root.get_texture().get_image()
		var camera := root.get_camera_3d()
		var center := camera.unproject_position(motor.global_position)
		var file := "%s/%s-%dp.png" % [OUTPUT, id, size.y]
		var ok: bool = image.get_size() == size and root.get_visible_rect().has_point(center)
		if not ok or image.save_png(file) != OK:
			failures += 1
		print("VIEW ", file, " ", image.get_size(), " hero=", center, " frame_ms=", elapsed / 1000.0, " group=", route.run.active_group)

func _prepare(run, id: String) -> void:
	var order := ["01a", "01b", "02a", "02b", "A1", "A2", "A3", "A4", "B1", "B2", "B3", "B4", "04a", "04b", "04c"]
	if run.current_map == 2:
		order = ["05a", "05b", "05c", "05d", "05e", "06"]
	for group: String in order:
		if group == id or (id == "CPR" and group == "A1") or (id == "bridge_gate" and group == "B4"):
			break
		if group == "B4":
			run.open_bridge(false)
		if group == "04c":
			run.operate_court_winch()
		if group == "05c":
			run.stop_machine()
		if run.activate(group):
			for actor in run.actors(group):
				run.register_spawn(actor.id, run.active_attempt)
				run.record_death(actor.id, run.active_attempt)
	if id == "bridge_gate":
		# The marker is inside the closed portcullis. Cross only after B3
		# and the forward winch, as in a playable approach.
		if not run.open_bridge(false):
			failures += 1
	if id == "04c":
		run.operate_court_winch()
	if id == "06":
		run.open_red_door()
