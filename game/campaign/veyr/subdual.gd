extends Node3D
## In-engine chapter beat. Gameplay has already committed the seal before this
## runs. An interrupted presentation can be replayed without a new boss kill.
const Layout := preload("res://game/campaign/veyr/terrain/layout.gd")
const BOSS := preload("res://game/campaign/maps/map_two_boss.tscn")
const LENGTH := 4.8

func play(arena: Node3D, terrain: Layout, opponent: Node3D) -> void:
	var anchor := terrain.point("banner")
	var hero: CharacterBody3D = arena.player.motor
	arena.player.set_physics_process(false)
	hero.velocity = Vector3.ZERO
	hero.global_position = anchor + Vector3(1.8, 0.91, 3.8)
	hero.reset_physics_interpolation()
	arena.camera_rig.teleport_to_floor(anchor.y)
	var boss := opponent
	if not is_instance_valid(boss):
		boss = BOSS.instantiate()
		add_child(boss)
		boss.get_node("Hurtbox").collision_layer = 0
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	boss.global_position = anchor + Vector3(-1.85, 0, 1.25)
	boss.rotation.y = -2.1
	boss.reset_physics_interpolation()
	boss.nameplate.hide()
	boss.bell_ring.hide()
	var model: AshEnemyModel = boss.model
	for surface in model.body_materials:
		surface.mat.set_shader_parameter("hit_energy", 0.0)
	var clip := model.animation_player
	clip.play("Idle")
	clip.seek(0.0, true)
	clip.pause()
	var skeleton := model.skeleton
	var kneel := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	# Fold the rear shin and bring the opposite foot forward. Leave the
	# torso, eyes and regalia visible when the standard comes down.
	for bone: String in ["upperleg.l", "lowerleg.l", "lowerleg.r", "spine", "head"]:
		var angle: float = {"upperleg.l": -78.0, "lowerleg.l": 78.0, "lowerleg.r": 90.0, "spine": 18.0, "head": 20.0}[bone]
		var index := skeleton.find_bone(bone)
		if index >= 0:
			var from := skeleton.get_bone_pose_rotation(index)
			var to := from * Quaternion(Vector3.RIGHT, deg_to_rad(angle))
			kneel.tween_method(_pose.bind(skeleton, index), from, to, 1.65)
	kneel.tween_property(model.visual, "position:y", -1.02, 1.65)
	for part: Node in terrain.get_node("Geometry").get_children():
		if part is Node3D and part.scene_file_path == Layout.STANDARD.resource_path and part.position.is_equal_approx(anchor):
			kneel.tween_property(part, "rotation:z", -1.32, 2.1).set_delay(0.4)
	var medal := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.36
	disc.bottom_radius = 0.36
	disc.height = 0.08
	disc.radial_segments = 8
	medal.mesh = disc
	var copper := StandardMaterial3D.new()
	copper.albedo_color = Color("#cb7943")
	copper.metallic = 0.65
	copper.emission_enabled = true
	copper.emission = Color("#ba5828")
	medal.material_override = copper
	add_child(medal)
	medal.global_position = boss.global_position + Vector3(0.5, 2.5, 0.6)
	medal.scale = Vector3.ONE * 0.01
	medal.rotation.x = 0.7
	kneel.tween_property(medal, "scale", Vector3.ONE, 0.4).set_delay(1.3)
	kneel.tween_property(medal, "global_position", hero.global_position + Vector3.UP, 1.9).set_delay(1.8)
	kneel.tween_property(medal, "rotation:y", TAU, 2.6).set_delay(1.4)
	kneel.tween_property(medal, "scale", Vector3.ONE * 0.01, 0.45).set_delay(3.8)
	var audio := get_tree().root.get_node_or_null("AudioDirector")
	if audio != null:
		audio.call("play", "issen_ring", {"pitch": 0.65})

func _pose(rotation: Quaternion, rig: Skeleton3D, index: int) -> void:
	rig.set_bone_pose_rotation(index, rotation)
