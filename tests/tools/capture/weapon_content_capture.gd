extends SceneTree

# Non-headless contact sheets of a weapon's rig + clips on the real player rig and combat camera.
#   godot --path . --script res://tests/tools/capture/weapon_content_capture.gd -- <out_dir> <weapon_id> [zoom] [clip_filter] [spacing]
# Mounts the rig under Motor/ArmRig/Forearm/Sword (built-in sword meshes hidden), the offhand rig under
# Motor/OffhandMount, replaces the animation library and saves one PNG per clip.

const PLAYER_SCENE := "res://game/player/player_combat.tscn"
const CAMERA_SCENE := "res://game/camera/combat_camera.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "user://"
	var weapon := StringName(args[1]) if args.size() > 1 else &"gauntlets"
	var zoom := float(args[2]) if args.size() > 2 else 14.0
	var only := args[3] if args.size() > 3 else ""
	var spacing := float(args[4]) if args.size() > 4 else (7.0 if weapon == &"chain_whip" else 3.4)
	var def := WeaponRegistry.get_def(weapon)
	if def == null:
		print("no def for ", weapon)
		quit(1)
		return
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 120)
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
	var sheets: Array = _sheets(def)
	for sheet in sheets:
		if only != "" and not String(sheet[0]).contains(only):
			continue
		var times: Array = sheet[1]
		var players: Array[Node3D] = []
		for i in times.size():
			var player: Node3D = (load(PLAYER_SCENE) as PackedScene).instantiate()
			root.add_child(player)
			player.set_physics_process(false)
			player.set_process(false)
			(player.get_node("WeaponPresenter") as Node).set_physics_process(false)
			_mount(player, def)
			var offset := (float(i) - float(times.size() - 1) * 0.5) * spacing
			player.position = Vector3(offset, 0.0, -offset) * 0.7071
			players.append(player)
		for i in times.size():
			var ap := players[i].get_node("AnimationPlayer") as AnimationPlayer
			ap.play(StringName(sheet[0]))
			ap.seek(float(times[i]), true, true)
			ap.pause()
		for _f in 3:
			await process_frame
		for i in times.size():
			var ap := players[i].get_node("AnimationPlayer") as AnimationPlayer
			ap.seek(float(times[i]), true, true)
		for _f in 8:
			await physics_frame
			await process_frame
		var image := root.get_texture().get_image()
		var file := "%s/weapons_%s_%s.png" % [out_dir, weapon, sheet[0]]
		image.save_png(file)
		print("saved ", file)
		for player in players:
			player.queue_free()
		await process_frame
	quit(0)

func _sheets(def: WeaponDef) -> Array:
	var out: Array = []
	for key in def.animation_library.get_animation_list():
		var clip := def.animation_library.get_animation(key)
		var length := clip.length
		var times: Array = []
		var action: CombatAction = null
		for a in def.actions:
			if a.animation_key == key:
				action = a
		if action != null:
			var su := action.startup_seconds
			var ac := action.active_seconds
			var rc := action.recovery_seconds
			times = [0.0, su * 0.7, su + ac * 0.15, su + ac * 0.5, su + ac * 0.95, su + ac + rc * 0.35, length * 0.98]
			if action.hit_windows.size() > 1:
				times = [0.0, su * 0.8, su + ac * 0.12, su + ac * 0.4, su + ac * 0.65, su + ac * 0.9, length * 0.98]
		else:
			times = [0.0, length * 0.25, length * 0.5, length * 0.75]
		out.append([String(key), times])
	return out

func _mount(player: Node3D, def: WeaponDef) -> void:
	var sword := player.get_node("Motor/ArmRig/Forearm/Sword") as Node3D
	for hidden in ["Grip", "Tsuba", "Blade", "BladeEdge"]:
		(sword.get_node(hidden) as Node3D).visible = false
	if def.rig_scene != null:
		sword.add_child(def.rig_scene.instantiate())
	if def.offhand_rig_scene != null:
		var mount := Node3D.new()
		mount.name = "OffhandMount"
		mount.position = Vector3(-0.28, 0.5, -0.05)
		player.get_node("Motor").add_child(mount)
		mount.add_child(def.offhand_rig_scene.instantiate())
	var ap := player.get_node("AnimationPlayer") as AnimationPlayer
	if ap.has_animation_library(&""):
		ap.remove_animation_library(&"")
	ap.add_animation_library(&"", def.animation_library)
