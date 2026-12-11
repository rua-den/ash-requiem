extends SceneTree

# Windowed capture of the skill tree screen with a demo profile (dummy Cinders, no file written).
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/skill_tree_capture.gd -- <out.png>

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://skill_tree.png"
	SkillProfile.config_path = "user://skill_tree_capture_profile.cfg"
	SkillTreeFlags.enabled = true
	var tree := SkillTree.shared().duplicate(true) as SkillTree
	for node in tree.nodes_of_style(SkillNode.Style.PYRE):
		node.pending_field = false
		for variant in node.all_variants():
			for effect: SkillEffect in variant:
				effect.pending_field = false
	var profile := SkillProfile.new()
	profile.cinders = 95
	profile.unlocked = {"pyre_open_hand": "", "pyre_quicker_rite": "a", "vigil_steady_guard": "", "vigil_thin_margin": "b"}
	profile.mastery_xp = {"pyre": 120, "vigil": 60}
	var screen := AshSkillTreeScreen.new()
	root.add_child(screen)
	await _frames(3)
	screen.open(profile, tree)
	await _frames(4)
	screen.select(&"vigil_reach_of_resolve")
	await _frames(40)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	print("SAVED ", out)
	quit(0)
