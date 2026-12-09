extends SceneTree

# Real-flow sweep (menu -> select -> arena -> scripted bot -> pause/loadout/restart/death -> menu) for every
# character x weapon pair. Any engine error printed during play fails the run.
# Headless parent: spawns one child Godot per character (parallel, --fixed-fps 60). Each child captures every engine
# error with an OS Logger (see flow_sweep_core.gd) and writes its verdict to user://flow_sweep_result_<char>.txt.
#   godot --headless --path . --script res://tests/playtest/flow_sweep_smoke.gd
# Child mode (direct): ... --script res://tests/playtest/flow_sweep_smoke.gd -- --child [chars=a,b] [pairs=0,1]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--child"):
		await _child(args)
		return
	# One child per character, in parallel, each at --fixed-fps 60 (as fast as the CPU allows).
	var jobs: Array = []
	var chars: Array = []
	for a in args:
		if a.begins_with("chars="):
			chars = a.trim_prefix("chars=").split(",")
	if chars.is_empty():
		chars = CharacterRegistry.ids()
	for c in chars:
		var cmd := ["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/playtest/flow_sweep_smoke.gd", "--", "--child", "chars=%s" % c, "tag=%s" % c, "full=1"]
		for a in args:
			if not a.begins_with("chars="):
				cmd.append(a)
		var result_path := "user://flow_sweep_result_%s.txt" % c
		DirAccess.remove_absolute(result_path)
		jobs.append({"char": c, "pid": OS.create_process(OS.get_executable_path(), cmd), "path": result_path})
	var ok := true
	for job in jobs:
		while OS.is_process_running(job["pid"]):
			OS.delay_msec(250)
		var text := FileAccess.get_file_as_string(job["path"]) if FileAccess.file_exists(job["path"]) else ""
		if not text.begins_with("PASS"):
			ok = false
		print(text if text != "" else "FAIL %s: child produced no result file" % job["char"])
	print("FLOW SWEEP SMOKE %s" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)

func _child(args: PackedStringArray) -> void:
	var options := {"full": false}
	for a in args:
		if a.begins_with("chars="):
			options["chars"] = a.trim_prefix("chars=").split(",")
		elif a.begins_with("tag="):
			options["tag"] = a.trim_prefix("tag=")
		elif a == "full=1":
			options["full"] = true
		elif a.begins_with("pairs="):
			var picked: Array = []
			for i in a.trim_prefix("pairs=").split(","):
				picked.append(FlowSweepCore.PAIRS[int(i)])
			options["pairs"] = picked
	var core := FlowSweepCore.new(self, options)
	var result: Dictionary = await core.run_all()
	var failures: Array = result["failures"]
	var head := "PASS" if failures.is_empty() else "FAIL"
	var lines: Array = ["%s %s checks=%d failures=%d" % [head, options.get("tag", "direct"), result["checks"], failures.size()]]
	lines.append_array(result["report"])
	lines.append_array(failures)
	print("FLOW SWEEP " + lines[0])
	var f := FileAccess.open("user://flow_sweep_result_%s.txt" % options.get("tag", "direct"), FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(lines)))
	f.close()
	quit(0 if failures.is_empty() else 1)
