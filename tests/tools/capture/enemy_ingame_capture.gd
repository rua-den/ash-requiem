extends SceneTree
## Review renders of the enemy models from the real enemy scenes: a lineup with Kane, the gameplay camera in the
## arena mid-attack and in a live four-enemy fight, an assassin caught mid-lunge, Varkhan's surrender kneel and a pose sheet per kind.
## Needs a real window:
##   godot --path . -s res://tests/tools/capture/enemy_ingame_capture.gd -- <output_dir>

const ARENA := "res://game/playtest/playtest_arena.tscn"
const KANE := "res://game/characters/skins/data/kane_r4_graphite.tres"
const KINDS := {
	"guard": "res://game/enemy/grunt.tscn",
	"caster": "res://game/enemy/caster/caster.tscn",
	"elite": "res://game/enemy/elite.tscn",
	"shield": "res://game/campaign/veyr/logic/shield.tscn",
	"hammer": "res://game/campaign/veyr/logic/heavy.tscn",
	"varkhan": "res://game/campaign/veyr/logic/boss.tscn",
	"assassin": "res://game/enemy/assassin/assassin.tscn",
}

var _out := ""
var _stage: Node3D
var _camera: Camera3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else OS.get_user_data_dir().path_join("enemy_ingame")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1920, 1080)
	root.msaa_3d = Viewport.MSAA_4X
	await _studio()
	await _arena_shots()
	quit(0)


func _shot(file: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	print("SHOT ", file, " err=", root.get_texture().get_image().save_png(_out.path_join(file)))


func _label(text: String, at: Vector3, size := 40) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.outline_size = 8
	label.position = at
	_stage.add_child(label)


func _front(center: Vector3, width: float, pitch_deg := 10.0) -> void:
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = width * 1080.0 / 1920.0
	var pitch := deg_to_rad(pitch_deg)
	_camera.position = center + Vector3(0, sin(pitch), cos(pitch)) * 90.0
	_camera.look_at(center)


## A still enemy from its real scene, facing the camera.
func _place(kind: String, at: Vector3, yaw := PI) -> Node3D:
	var node := (load(KINDS[kind]) as PackedScene).instantiate() as Node3D
	_stage.add_child(node)
	node.position = at
	node.rotation.y = yaw
	node.process_mode = Node.PROCESS_MODE_DISABLED
	return node


func _model(node: Node3D) -> AshEnemyModel:
	return node if node is AshEnemyModel else node.find_children("*", "AshEnemyModel", true, false)[0] as AshEnemyModel


func _pose(node: Node3D, clip: String, fraction: float) -> void:
	var model := _model(node)
	model.animator.pose_layer.cancel()
	model.animation_player.play(clip)
	model.animation_player.seek(model.animation_player.get_animation(clip).length * fraction, true)
	model.animation_player.pause()


func _kane(at: Vector3, yaw: float) -> void:
	var skin := load(KANE) as SkinDef
	var model := skin.model_scene.instantiate() as Node3D
	model.call("apply_skin", skin)
	var holder := Node3D.new()
	holder.add_child(model)
	_stage.add_child(holder)
	holder.position = at + Vector3(0, 0.9, 0)
	holder.rotation.y = yaw
	holder.process_mode = Node.PROCESS_MODE_DISABLED
	var player := model.get("animation_player") as AnimationPlayer
	player.play("Idle")
	player.seek(0.0, true)
	player.pause()


func _new_stage() -> void:
	if _stage != null:
		_stage.free()
	_stage = Node3D.new()
	root.add_child(_stage)


func _studio() -> void:
	var studio := Node3D.new()
	root.add_child(studio)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.05, 0.055)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.52, 0.58)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	studio.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 20, 0)
	sun.light_color = Color(1.0, 0.9, 0.78)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 140.0
	studio.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	ground.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.17, 0.15, 0.14)
	ground.material_override = material
	studio.add_child(ground)
	_camera = Camera3D.new()
	studio.add_child(_camera)
	_camera.current = true

	_new_stage()
	var xs := {"guard": -6.6, "caster": -4.2, "elite": -1.5, "shield": 1.7, "hammer": 5.0, "varkhan": 8.8, "assassin": 12.0}
	_kane(Vector3(-9.0, 0, 0), PI)
	_label("Kane", Vector3(-9.0, -0.35, 1.0))
	for kind: String in KINDS:
		var node := _place(kind, Vector3(xs[kind], 0, 0))
		# Kind names replace the in-fight bars and nameplate here.
		for extra in node.find_children("VarkhanNameplate", "Label3D", true, false):
			(extra as Label3D).hide()
		_pose(node, "Idle", 0.0)
		_label(kind, Vector3(xs[kind], -0.35, 1.0))
	_front(Vector3(1.4, 2.0, 0), 25.0)
	await _shot("01_lineup.png")

	# Pose sheet: idle, walk, strike, hit, stagger, airborne, get-up, death.
	var poses := [["Idle", 0.0], ["Walk", 0.3], ["Strafe_L", 0.3], ["strike", 0.255], ["Hit_Chest", 0.5], ["Stagger", 0.5], ["Jump", 0.5], ["GetUp", 0.45], ["Death", 1.0]]
	for kind: String in KINDS:
		_new_stage()
		for i in poses.size():
			var node := _place(kind, Vector3((i - 4) * 4.6, 0, 0), PI * 0.8)
			for extra in node.find_children("*", "Label3D", true, false):
				(extra as Label3D).hide()
			var clip: String = poses[i][0]
			var model := _model(node)
			var names: Dictionary = AshEnemyAnimator.RIGS[model.rig]
			var fraction := float(poses[i][1])
			if clip == "strike":
				var spec := model.animator.rig_attack_spec("strike_1")
				clip = spec[0]
				fraction = spec[1]
			elif clip != "Idle":
				clip = names[{"Walk": "walk", "Strafe_L": "strafe_l", "Hit_Chest": "hit", "Stagger": "stagger", "Jump": "air", "GetUp": "getup", "Death": "death"}[clip]]
			_pose(node, clip, fraction)
			_label(clip, Vector3((i - 4) * 4.6, -0.6, 1.5), 50)
		_front(Vector3(0, 1.8, 0), 43.0, 20.0)
		await _shot("sheet_%s.png" % kind)

	_new_stage()
	# Away from the world origin, where the scenes' idle one-shot particles sit.
	var boss := _place("varkhan", Vector3(28.8, 0, 0), PI * 0.82)
	(boss.get("nameplate") as Label3D).hide()
	_pose(boss, "Kneel", 1.0)
	_kane(Vector3(32.8, 0, 0.6), PI * 1.3)
	_front(Vector3(30.3, 1.9, 0), 11.0, 16.0)
	await _shot("04_varkhan_kneel.png")
	_stage.free()
	_stage = null
	studio.free()


func _arena_shots() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	var arena: Node3D = (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	await create_timer(3.0).timeout
	for enemy: Node in arena.get("grunts").duplicate():
		arena.call("despawn_enemy", enemy)
	var player: Node3D = arena.get("player")
	var motor := player.get("motor") as Node3D
	motor.global_position = Vector3(0, 0.1, 0)

	var rows := [["guard", Vector3(-2.4, 0.1, -0.6)], ["shield", Vector3(2.6, 0.1, -0.4)], ["hammer", Vector3(-0.6, 0.1, -3.2)], ["caster", Vector3(3.4, 0.1, -4.2)]]
	var enemies: Array[Node3D] = []
	for row: Array in rows:
		enemies.append(arena.call("_spawn_grunt", load(KINDS[row[0]]) as PackedScene, row[1]) as Node3D)
	var winding := 0
	var shot_mid := false
	for i in 900:
		await physics_frame
		player.set("health", player.get("max_health"))
		winding = 0
		for enemy in enemies:
			var info: Dictionary = enemy.call("presentation_info")
			if info["phase"] == "windup" and float(info["progress"]) > 0.45 and float(info["progress"]) < 0.65:
				winding += 1
		if i > 60 and winding >= 1 and not shot_mid:
			shot_mid = true
			paused = true
			await _shot("02_gameplay_attack.png")
			paused = false
		if shot_mid and i > 240:
			break
	paused = true
	await _shot("03_four_enemy_fight.png")
	paused = false

	for enemy in enemies:
		arena.call("despawn_enemy", enemy)
	motor.global_position = Vector3(0, 0.1, 0)
	var last: Array[Node3D] = []
	for row: Array in [["elite", Vector3(-2.6, 0.1, -1.0)], ["varkhan", Vector3(1.6, 0.1, -3.4)]]:
		last.append(arena.call("_spawn_grunt", load(KINDS[row[0]]) as PackedScene, row[1]) as Node3D)
	last.append(arena.call("_spawn_grunt", load(KINDS["assassin"]) as PackedScene, Vector3(-4.2, 0.1, 2.0)) as Node3D)
	last[2].rotation.y = PI * 1.25
	last[2].process_mode = Node.PROCESS_MODE_DISABLED
	for i in 150:
		await physics_frame
		player.set("health", player.get("max_health"))
	paused = true
	await _shot("05_elite_and_varkhan.png")
	paused = false

	for enemy in last:
		arena.call("despawn_enemy", enemy)
	motor.global_position = Vector3(0, 0.1, 0)
	await _lunge_shot(arena, player)


## A live assassin, frozen in the middle of its lunge, from a low camera beside the lane.
func _lunge_shot(arena: Node3D, player: Node3D) -> void:
	var assassin := arena.call("_spawn_grunt", load(KINDS["assassin"]) as PackedScene, Vector3(0.0, 0.1, -5.0)) as AshAssassin
	for i in 1800:
		await physics_frame
		player.set("health", player.get("max_health"))
		if assassin.state == AshGrunt.State.ACTIVE and float(assassin.get("_lunge_left")) < assassin.tuning.get("lunge_distance") - 1.6:
			break
	paused = true
	var toward := (player.get("motor") as Node3D).global_position - assassin.global_position
	toward.y = 0.0
	var side := toward.normalized().cross(Vector3.UP)
	var camera := Camera3D.new()
	arena.add_child(camera)
	camera.fov = 40.0
	camera.position = assassin.global_position + side * 6.0 + toward.normalized() * 2.0 + Vector3(0, 3.2, 0)
	camera.look_at(assassin.global_position + toward.normalized() * 0.6 + Vector3(0, 1.1, 0))
	camera.current = true
	await _shot("06_assassin_lunge.png")
	# The same frame without the strike flash (grunt.gd whitens every attacker while ACTIVE), to judge the pose.
	for entry: Dictionary in _model(assassin).body_materials:
		var material := entry["mat"] as ShaderMaterial
		material.set_shader_parameter(&"albedo", entry["base"])
		material.set_shader_parameter(&"hit_energy", 0.0)
	await _shot("07_assassin_lunge_no_flash.png")
	paused = false
