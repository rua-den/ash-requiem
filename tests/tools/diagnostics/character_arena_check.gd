extends SceneTree
# Loads the arena with a character selected and drives its ability against live grunts.
#   godot [--headless] --path . --script res://tests/tools/diagnostics/character_arena_check.gd -- [id]

func _initialize() -> void:
	call_deferred("_run")

func _key(player: Node, action: StringName) -> void:
	var key := KEY_J
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			key = (e as InputEventKey).physical_keycode
			break
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		ev.keycode = key
		ev.pressed = down
		player.collector.accept_input_event(ev)
		await physics_frame

func _press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await physics_frame
	ev = InputEventAction.new()
	ev.action = action
	ev.pressed = false
	Input.parse_input_event(ev)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	IsolatedUserConfig.begin("character_arena_check")
	var ids: Array = [args[0]] if args.size() > 0 else CharacterRegistry.ids()
	for id in ids:
		PlaytestSession.mode = PlaytestSession.Mode.TRAINING
		if not CharacterRegistry.select(StringName(id)):
			push_error("Fighter is not in the active roster: %s" % id)
			IsolatedUserConfig.end()
			quit(1)
			return
		print("CHECK start ", id)
		var arena: Node = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
		root.add_child(arena)
		for i in 60:
			await physics_frame
		var player: Node = arena.get("player")
		var kit: Node = arena.get("character_kit")
		print("CHECK kit ", kit, " ", kit.get_hud_data() if kit != null else {})
		var grunts: Array = arena.get("grunts")
		print("CHECK grunts ", grunts.size())
		if not grunts.is_empty():
			grunts[0].global_position = player.motor.global_position + Vector3(1.5, 0, 0)
		await _press(&"character_ability")
		for i in 30:
			await physics_frame
		print("CHECK after ability ", kit.get_hud_data() if kit != null else {})
		# Swing at the grunt inside the ability effect and verify damage lands.
		if not grunts.is_empty() and is_instance_valid(grunts[0]):
			var g: Node3D = grunts[0]
			var hr: Node = g.get_node_or_null("HitReceiver")
			var hp0: float = hr.health if hr != null else -1.0
			for n in 6:
				var to: Vector3 = g.global_position - player.motor.global_position
				to.y = 0.0
				if to.length() > 0.01:
					player.motor.facing = to.normalized()
				await _key(player, &"attack")
				for i in 14:
					if is_instance_valid(g):
						g.global_position = player.motor.global_position + player.motor.facing * 1.4
						g.global_position.y = 0.0
					await physics_frame
				if not is_instance_valid(g):
					break
			var hp1: float = hr.health if is_instance_valid(g) and hr != null else -999.0
			print("CHECK hits on grunt in ability: hp %s -> %s  grunt_state=%s" % [hp0, hp1, g.get_state_label() if is_instance_valid(g) else "dead"])
		print("CHECK alive ", id, " hp=", player.get("health"))
		arena.queue_free()
		await process_frame
		await process_frame
	print("CHECK done")
	quit()
