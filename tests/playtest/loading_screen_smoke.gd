extends SmokeBase
## Loading screen: skipped headless, progress reaches 100% in steps, then the arena starts.

func _run() -> void:
	_check(not AshLoadingScreen.should_show(), "skipped under the headless display server")
	_check(AshLoadingScreen.cover_until_freed(root, Node.new()) == null, "arena cover skipped headless")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.tutorial = false
	PlaytestSession.intro_seen = true
	var screen := (load(AshLoadingScreen.SCENE) as PackedScene).instantiate() as AshLoadingScreen
	root.add_child(screen)
	current_scene = screen
	# Checked as the arena enters the tree, before its _ready loads anything.
	var dropped: Array[String] = ["arena never entered the tree"]
	node_added.connect(func(node: Node) -> void:
		if node.scene_file_path != PlaytestSession.ARENA_SCENE:
			return
		dropped.clear()
		for path in AshLoadingScreen.PRELOAD_PATHS + [PlaytestSession.ARENA_SCENE]:
			if not ResourceLoader.has_cached(path):
				dropped.append(path))
	var seen: Array[float] = []
	var guard := 0
	var finished := false
	while guard < 2000:
		await process_frame
		guard += 1
		if not is_instance_valid(screen):
			finished = true # the screen frees itself on the hand-over to the arena
			break
		finished = screen.done
		if seen.is_empty() or screen.progress != seen.back():
			seen.append(screen.progress)
		if finished:
			break
	_check(finished, "loading finished (%d frames)" % guard)
	_check(not seen.is_empty() and is_equal_approx(seen.back(), 1.0), "progress reached 100%% (%s)" % str(seen))
	_check(seen.size() >= 3, "progress advanced in steps (%d distinct values)" % seen.size())
	for i in 10:
		await process_frame
	var arena := current_scene
	_check(arena != null and arena.scene_file_path == PlaytestSession.ARENA_SCENE, "arena started after loading")
	_check(arena != null and arena.get("ready_ok") == true, "arena ready")
	_check(dropped.is_empty(), "loaded resources are still cached when the arena builds %s" % str(dropped))
	_check(not ResourceLoader.has_cached("res://game/ui/playtest_hud.tscn"), "held resources are released once the arena is built")
	KagariR34Model.preload_assets()
	var kept := KagariR34Model._scene
	KagariR34Model.preload_assets()
	_check(kept != null and KagariR34Model._scene == kept, "R34 model is loaded once and kept for the arena")
	_finish("LOADING_SCREEN_SMOKE")
	quit(_failures.size())
