extends RefCounted
## Test only. Puts one weapon in the hands of every player a course smoke creates: weapon=<id> after "--".

static func attach(tree: SceneTree) -> void:
	var weapon := &""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("weapon="):
			weapon = StringName(arg.trim_prefix("weapon="))
	if weapon == &"":
		return
	print("FORCED_WEAPON ", weapon)
	tree.physics_frame.connect(func() -> void:
		if tree.current_scene == null:
			return
		var player: Variant = tree.current_scene.get("player")
		if not is_instance_valid(player) or player.weapon_loadout == null:
			return
		if player.weapon_loadout.active_def().id != weapon:
			player.set_loadout(WeaponRegistry.build_loadout([weapon])))
