extends SceneTree

# Windowed capture of the results screen with the skill tree economy lines (dummy numbers, nothing is written).
#   godot --path . --resolution 1280x720 --script res://tests/tools/capture/skill_economy_capture.gd -- <out.png> [no_economy]

func _initialize() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://skill_economy.png"
	var screen := AshResultsScreen.new()
	root.add_child(screen)
	await _frames(3)
	var summary := {"outcome": "VICTORY", "rank": "S", "max_combo": 23, "issen_true": 3, "issen_deflect": 2, "issen_chain": 1,
		"damage_taken": 36.0, "time": 214.0, "kills": 12,
		"economy": {
			"cinders": {"base": 11, "loss_permille": 1000, "rank_permille": 1250, "vow_permille": 1000, "total": 13, "balance": 48},
			"mastery": {
				"edge": {"xp": 62, "total": 230, "rank_before": 0, "rank": 1},
				"vigil": {"xp": 41, "total": 141, "rank_before": 0, "rank": 0},
				"pyre": {"xp": 88, "total": 288, "rank_before": 1, "rank": 1},
			}}}
	if args.has("no_economy"):
		summary.erase("economy")
	screen.show_results(summary)
	await _frames(30)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	print("SAVED ", out)
	quit(0)
