extends SceneTree

# Non-headless contact sheets of the sword clips from the real combat camera setup.
#   godot --path . --script res://tests/tools/capture/weapon_screens.gd -- <out_dir> [zoom_size]
# Each PNG shows several poses of one clip side by side (one player per time slice).

const PLAYER_SCENE := "res://game/player/player_combat.tscn"
const CAMERA_SCENE := "res://game/camera/combat_camera.tscn"
const PRESENTER := preload("res://game/player/weapon_presenter.gd")

const SHEETS := {
	"rest": [["pose", "rest"], ["clip", "idle_anim", 0.0], ["clip", "idle_anim", 0.8], ["clip", "move_anim", 0.0], ["clip", "move_anim", 0.25], ["pose", "guard"], ["pose", "dodge"], ["pose", "hitstun"]],
	"light_opener": [["clip", "light_opener_anim", 0.0], ["clip", "light_opener_anim", 0.06], ["clip", "light_opener_anim", 0.1], ["clip", "light_opener_anim", 0.15], ["clip", "light_opener_anim", 0.2], ["clip", "light_opener_anim", 0.27], ["clip", "light_opener_anim", 0.33]],
	"light_follow": [["clip", "light_follow_anim", 0.0], ["clip", "light_follow_anim", 0.06], ["clip", "light_follow_anim", 0.1], ["clip", "light_follow_anim", 0.15], ["clip", "light_follow_anim", 0.2], ["clip", "light_follow_anim", 0.27], ["clip", "light_follow_anim", 0.33]],
	"light_finish": [["clip", "light_finish_anim", 0.0], ["clip", "light_finish_anim", 0.06], ["clip", "light_finish_anim", 0.1], ["clip", "light_finish_anim", 0.15], ["clip", "light_finish_anim", 0.2], ["clip", "light_finish_anim", 0.27], ["clip", "light_finish_anim", 0.33]],
	"heavy_finish": [["clip", "heavy_finish_anim", 0.0], ["clip", "heavy_finish_anim", 0.1], ["clip", "heavy_finish_anim", 0.2], ["clip", "heavy_finish_anim", 0.25], ["clip", "heavy_finish_anim", 0.3], ["clip", "heavy_finish_anim", 0.42], ["clip", "heavy_finish_anim", 0.5]],
	"heavy_neutral": [["clip", "heavy_neutral_anim", 0.0], ["clip", "heavy_neutral_anim", 0.12], ["clip", "heavy_neutral_anim", 0.25], ["clip", "heavy_neutral_anim", 0.3], ["clip", "heavy_neutral_anim", 0.35], ["clip", "heavy_neutral_anim", 0.47], ["clip", "heavy_neutral_anim", 0.55]],
	"dash_attack": [["clip", "dash_attack_anim", 0.0], ["clip", "dash_attack_anim", 0.1], ["clip", "dash_attack_anim", 0.22], ["clip", "dash_attack_anim", 0.3], ["clip", "dash_attack_anim", 0.4], ["clip", "dash_attack_anim", 0.5], ["clip", "dash_attack_anim", 0.6]],
}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "user://"
	var zoom := float(args[1]) if args.size() > 1 else 14.0
	var only := args[2] if args.size() > 2 else ""
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	floor_mesh.mesh = plane
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.1, 0.1, 0.12)
	floor_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	floor_mesh.material_override = floor_material
	root.add_child(floor_mesh)
	var anchor := Node3D.new()
	root.add_child(anchor)
	var camera_rig: Node3D = (load(CAMERA_SCENE) as PackedScene).instantiate()
	root.add_child(camera_rig)
	camera_rig.bind_anchors(anchor, null, 0.0)
	(camera_rig.get_node("Camera3D") as Camera3D).size = zoom
	for sheet in SHEETS:
		if only != "" and only != sheet:
			continue
		var entries: Array = SHEETS[sheet]
		var players: Array[Node3D] = []
		var spacing := minf(3.6 if zoom > 10.0 else 3.0, 22.0 / float(entries.size()) if zoom > 10.0 else 3.0)
		for i in entries.size():
			var player: Node3D = (load(PLAYER_SCENE) as PackedScene).instantiate()
			root.add_child(player)
			player.set_physics_process(false)
			player.set_process(false)
			(player.get_node("WeaponPresenter") as Node).set_physics_process(false)
			var offset := (float(i) - float(entries.size() - 1) * 0.5) * spacing
			player.position = Vector3(offset, 0.0, -offset) * 0.7071
			players.append(player)
		for i in entries.size():
			_pose(players[i], entries[i])
		for _f in 2:
			await process_frame
		for i in entries.size():
			var motor := players[i].get_node("Motor") as Node3D
			var tip := motor.to_local((players[i].get_node("Motor/ArmRig/Forearm/Sword/BladeTip") as Node3D).global_position)
			var hand := motor.to_local((players[i].get_node("Motor/ArmRig/Forearm/Hand") as Node3D).global_position)
			print("%s %s hand=(%.2f %.2f %.2f) tip=(%.2f %.2f %.2f)" % [sheet, str(entries[i].slice(1)), hand.x, hand.y, hand.z, tip.x, tip.y, tip.z])
		for _f in 8:
			await physics_frame
		await process_frame
		await process_frame
		var image := root.get_texture().get_image()
		image.save_png("%s/weapon_%s%s.png" % [out_dir, sheet, "" if zoom > 10.0 else "_zoom"])
		print("saved ", sheet)
		for player in players:
			player.queue_free()
		await process_frame
	quit(0)

func _pose(player: Node3D, entry: Array) -> void:
	if entry[0] == "pose":
		var values: Dictionary = PRESENTER.to_values(PRESENTER.POSES[entry[1]])
		(player.get_node("Motor/ArmRig") as Node3D).rotation = values.arm_rot
		(player.get_node("Motor/ArmRig") as Node3D).position = values.arm_pos
		(player.get_node("Motor/ArmRig/Forearm") as Node3D).rotation = values.fore_rot
		(player.get_node("Motor/ArmRig/Forearm/Sword") as Node3D).rotation = values.sword_rot
		(player.get_node("Motor/MeshInstance3D") as Node3D).rotation = values.body_rot
		return
	var animation_player := player.get_node("AnimationPlayer") as AnimationPlayer
	animation_player.play(StringName(entry[1]))
	animation_player.seek(float(entry[2]), true, true)
	animation_player.pause()
