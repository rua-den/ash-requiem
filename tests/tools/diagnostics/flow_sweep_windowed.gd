extends SceneTree

# Windowed twin of tests/playtest/flow_sweep_smoke.gd: same bot, same flow, real window and real time.
#   godot --path . --script res://tests/tools/diagnostics/flow_sweep_windowed.gd -- [chars=ronin,kagari] [pairs=0,3]
# Prints SWEEP lines per session and FLOW SWEEP PASS/FAIL; exit code 1 on failure.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var options := {"full": true}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("chars="):
			options["chars"] = a.trim_prefix("chars=").split(",")
			options["full"] = false
		elif a.begins_with("pairs="):
			var picked: Array = []
			for i in a.trim_prefix("pairs=").split(","):
				picked.append(FlowSweepCore.PAIRS[int(i)])
			options["pairs"] = picked
			options["full"] = false
	var core := FlowSweepCore.new(self, options)
	var result: Dictionary = await core.run_all()
	var failures: Array = result["failures"]
	print("FLOW SWEEP %s checks=%d failures=%d" % ["PASS" if failures.is_empty() else "FAIL", result["checks"], failures.size()])
	quit(0 if failures.is_empty() else 1)
