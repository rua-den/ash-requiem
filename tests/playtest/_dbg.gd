extends SceneTree
func _initialize():
	call_deferred("_run")
func _run():
	var def := WeaponRegistry.get_def(&"gauntlets")
	var player: Node3D = (load("res://game/player/player_combat.tscn") as PackedScene).instantiate()
	root.add_child(player)
	var mount := Node3D.new()
	mount.name = "OffhandMount"
	player.get_node("Motor").add_child(mount)
	mount.add_child(def.offhand_rig_scene.instantiate())
	var ap := player.get_node("AnimationPlayer") as AnimationPlayer
	ap.remove_animation_library(&"")
	ap.add_animation_library(&"", def.animation_library)
	ap.play(&"gauntlets_light_4_anim")
	ap.seek(0.14, true, true)
	ap.pause()
	await process_frame
	var g := player.get_node("Motor/OffhandMount/GauntletRig/GreaveR") as Node3D
	print("greave rot ", g.rotation, " pos ", g.global_position, " boot ", (g.get_node("Boot") as Node3D).global_position, " motor ", player.get_node("Motor").global_position)
	quit()
