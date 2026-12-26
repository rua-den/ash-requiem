extends SceneTree
## Synthetic CPU test of the actual player impact presenter. No rendering or combat throughput claim.
## godot --headless --fixed-fps 60 --script res://tests/tools/diagnostics/impact_budget.gd
## One minute per effects preset at 60 updates/s, alternating Heavy and Slam every three frames.
const PLAYER := preload("res://game/player/player_combat.tscn")
const FRAMES: int = 60 * 60

func _initialize() -> void:
	call_deferred("_measure")

func _measure() -> void:
	IsolatedUserConfig.begin("impact_budget")
	var player: Node3D = PLAYER.instantiate() as Node3D
	root.add_child(player)
	var impact: Node3D = player.get_node("GroundImpact") as Node3D
	var failures: int = 0
	for quality: int in [0, 1, 2]:
		GameSettings.set_effects_level(quality)
		var samples: Array[int] = []
		var children: int = impact.get_child_count()
		var nodes: int = get_node_count()
		var peak: int = 0
		var visible_slots: int = 0
		for frame: int in range(-120, FRAMES):
			var start: int = Time.get_ticks_usec()
			if frame % 3 == 0:
				impact.call("_begin_burst", Vector3.ZERO, Vector3.FORWARD, frame % 6 == 0)
			impact.call("_process", 1.0 / 60.0)
			if frame >= 0:
				samples.append(Time.get_ticks_usec() - start)
			peak = maxi(peak, get_node_count() - nodes)
			if frame == 60:
				for slot: Node in impact.get_children():
					if (slot as Node3D).visible:
						visible_slots += 1
		for i: int in 30:
			impact.call("_process", 1.0 / 60.0)
		samples.sort()
		print("IMPACT_CPU quality=%d frames=%d slots=%d active=%d peak_extra_nodes=%d p95_us=%d" % [
			quality, FRAMES, children, visible_slots, peak, samples[ceili(FRAMES * 0.95) - 1]])
		if children != 6 or visible_slots != children or peak != 0 or impact.get_child_count() != children or impact.is_processing():
			failures += 1
	player.free()
	IsolatedUserConfig.end()
	quit(1 if failures else 0)
