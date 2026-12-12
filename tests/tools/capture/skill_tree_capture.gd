extends SceneTree

# Windowed capture of the skill tree screen with a demo profile (dummy Cinders, no file written).
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/skill_tree_capture.gd -- <out.png> [mastery 0|1|3] [selected node id]
# `mastery` picks the Mastery demo profile: 0 = all Styles below rank 1, 1 = rank 1 with partial progress,
# 3 = every Style at the top rank. Default keeps the original demo (Pyre 120 xp, Vigil 60 xp).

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
	var mastery := args[1] if args.size() > 1 else ""
	match mastery:
		"0":
			profile.mastery_xp = {"edge": 60, "vigil": 0, "pyre": 190}
		"1":
			profile.mastery_xp = {"edge": 340, "vigil": 230, "pyre": 410}
		"3":
			profile.mastery_xp = {"edge": 1500, "vigil": 1500, "pyre": 1500}
		_:
			profile.mastery_xp = {"pyre": 120, "vigil": 60}
	var screen := AshSkillTreeScreen.new()
	root.add_child(screen)
	await _frames(3)
	screen.open(profile, tree)
	await _frames(4)
	screen.select(StringName(args[2]) if args.size() > 2 else &"vigil_reach_of_resolve")
	await _frames(40)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	print("SAVED ", out)
	quit(0)
