extends SceneTree
## Reproducible photo stage, using the live player, real armature, equipment and idle animations.
## godot --path . --rendering-method gl_compatibility --resolution 1280x720 --script res://tests/tools/capture/lab_fit_capture.gd -- /absolute/output [weapon_id]
## A clean profile is recommended. Only a dedicated QA skin selection file is written.

const PLAYER := preload("res://game/player/player_combat.tscn")
const FIGHTERS := {&"ronin": &"kane_r4_graphite", &"kagari": &"kagari_r34"}
const WEAPONS: Array[StringName] = [&"katana", &"gauntlets", &"twin_blades", &"bow", &"chain_whip"]
var _camera: Camera3D
var _fail := false


func _initialize() -> void:
	call_deferred("_run")


func _light(heading: Vector3, intensity: float, tint: Color) -> void:
	var lamp := DirectionalLight3D.new()
	root.add_child(lamp)
	lamp.look_at_from_position(heading, Vector3.ZERO)
	lamp.light_energy = intensity
	lamp.light_color = tint


func _stage() -> void:
	var world := WorldEnvironment.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("aab9d3")
	sky_material.sky_horizon_color = Color("e3d7cf")
	sky_material.ground_horizon_color = Color("797d87")
	sky_material.ground_bottom_color = Color("363540")
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.sky = sky
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("353944")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d6dcf0")
	env.ambient_light_energy = 0.65
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	world.environment = env
	root.add_child(world)
	_light(Vector3(3, 4, -4), 1.65, Color("fff1da"))
	_light(Vector3(-3, 1, -2), 0.75, Color("bfd9ff"))
	_light(Vector3(-2, 3, 3), 1.35, Color("ffe1b9"))
	var platform := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	collider.shape = box
	platform.add_child(collider)
	platform.position.y = -0.5
	root.add_child(platform)
	_camera = Camera3D.new()
	root.add_child(_camera)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.make_current()


func _photo(out: String, label: String, focus: Vector3, offset: Vector3, height: float) -> void:
	_camera.size = height
	_camera.look_at_from_position(focus + offset, focus)
	_camera.reset_physics_interpolation()
	# The compatibility swapchain can return the last view on the first readback.
	for i in 2:
		await process_frame
		await RenderingServer.frame_post_draw
	var raw := root.get_texture().get_image()
	if raw == null or raw.is_empty() or raw.save_png(out.path_join(label + ".png")) != OK:
		push_error("Missing framebuffer: " + label)
		_fail = true
		return
	print("LAB_FRAME ", label, " ", raw.get_size())


func _heavy(player: Node, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_K
	event.keycode = KEY_K
	event.pressed = pressed
	player.collector.accept_input_event(event)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		push_error("Pass an output directory and use a real display driver.")
		quit(1)
		return
	var out := args[0]
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		quit(1)
		return
	CharacterRegistry.config_path = "user://asset_lab_fit_capture_only.cfg"
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	_stage()
	for fighter: StringName in FIGHTERS:
		var id: StringName = FIGHTERS[fighter]
		var def := CharacterRegistry.get_def(fighter)
		if not SkinRegistry.select(def, id):
			quit(1)
			return
		var player := PLAYER.instantiate() as Node3D
		root.add_child(player)
		CharacterRegistry.apply_to(player, fighter)
		var model: SkeletalCharacterModel = player.get_node("Motor/Body/CharModel")
		if not ((id == &"kagari_r34" and model is KagariR34Model) or (id == &"kane_r4_graphite" and model is KaneR4GraphiteModel)):
			push_error("Incorrect fitted character model: " + id)
			quit(1)
			return
		for weapon in WEAPONS:
			if args.size() > 1 and args[1] != String(weapon):
				continue
			if not player.set_loadout(WeaponRegistry.build_loadout([weapon])) or player.active_weapon().id != weapon:
				push_error("Unavailable live equipment: " + weapon)
				quit(1)
				return
			player.reset_player()
			var motor: Node3D = player.get_node("Motor")
			motor.global_position = Vector3(0, 0.9, 0)
			for step in 16:
				await physics_frame
			await process_frame
			var forward := -motor.global_basis.z.normalized()
			var right := motor.global_basis.x.normalized()
			var offset := forward * 5.0 + right * (2.2 if weapon != &"bow" else -2.2) + Vector3.UP * 0.55
			var focus := Vector3(motor.global_position.x, 1.02, motor.global_position.z)
			var prefix := ("kane" if fighter == &"ronin" else "kagari") + "-" + String(weapon)
			await _photo(out, prefix, focus, offset, 2.4)
			var grip := model.palm_position(weapon == &"bow")
			var grip_view := (right * 5 + forward + Vector3.UP * 0.6) if weapon == &"chain_whip" else offset
			await _photo(out, prefix + "-grip", grip, grip_view, 0.94)
			if weapon == &"bow":
				_heavy(player, true)
				for step in 64:
					await physics_frame
				var side_on := -right * 4.8 + forward * 2.35 + Vector3.UP * 0.75
				await _photo(out, prefix + "-draw", focus + forward * 0.19, side_on, 2.22)
				await _photo(out, prefix + "-draw-grip", model.palm_position(true), side_on, 0.94)
				_heavy(player, false)
			if weapon in [&"twin_blades", &"gauntlets"]:
				await _photo(out, prefix + "-left-grip", model.palm_position(true), forward * 5.0 - right * 2.2 + Vector3.UP * 0.55, 0.94)
			print("LAB_PAIR ", id, " / ", player.active_weapon().display_name, " palm=", grip, " fighter_state=", player.get_state_label())
		player.queue_free()
		await process_frame
	quit(1 if _fail else 0)
