extends SceneTree

# Frame time while cycling weapons in the Armory (windowed, vsync off).
#   godot --path . --resolution 1600x900 --script res://tests/tools/capture/weapon_ui_perf.gd -- [object|hand]
# Prints, per pass, the worst frame right after a switch (the hitch) and the average / p95 of the settled frames.

const SETTLE := 120
const HITCH_FRAMES := 5

func _initialize() -> void:
	call_deferred("_run")

func _frame_ms() -> float:
	var start := Time.get_ticks_usec()
	await process_frame
	return float(Time.get_ticks_usec() - start) / 1000.0

func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var args := OS.get_cmdline_user_args()
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	var menu := (load("res://game/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	for i in 60:
		await process_frame
	menu.armory.open(AshArmory.Tab.WEAPONS)
	if args.size() > 0 and menu.armory.has_method("set_view"):
		menu.armory.set_view(1 if args[0] == "hand" else 0)
	for i in SETTLE:
		await process_frame
	for pass_index in 2:
		var hitches: Array[float] = []
		var steady: Array[float] = []
		for id in menu.armory.entry_ids.duplicate():
			var start := Time.get_ticks_usec()
			menu.armory.select(id)
			var worst := float(Time.get_ticks_usec() - start) / 1000.0
			for i in HITCH_FRAMES:
				worst = maxf(worst, await _frame_ms())
			hitches.append(worst)
			for i in SETTLE:
				steady.append(await _frame_ms())
		steady.sort()
		var total := 0.0
		for v in steady:
			total += v
		print("PERF pass=%d avg_ms=%.2f p95_ms=%.2f hitch_ms=%s" % [pass_index, total / steady.size(), steady[int(steady.size() * 0.95)], str(hitches.map(func(v: float) -> String: return "%.1f" % v))])
	quit(0)
