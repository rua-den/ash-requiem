extends SceneTree
## The sword ribbon must sample after the character model mounts the weapon (model runs at priority 1000), otherwise
## the first samples come from a stale pose and the ribbon sits on the side the blade has not travelled through.
## Also checks that a light attack produces a visible ribbon with no enemies around.
##   godot --headless --path . --script res://tests/playtest/trail_order_smoke.gd

const ARENA := "res://game/playtest/playtest_arena.tscn"
var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)

func _run() -> void:
	IsolatedUserConfig.begin("trail_order")
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	var arena: Node = (load(ARENA) as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	for i in 300:
		await physics_frame
		if bool(arena.get("ready_ok")):
			break
	var player: Node = arena.player
	CharacterRegistry.apply_to(player, &"ronin")
	for i in 20:
		await physics_frame
	for g in arena.grunts.duplicate():
		arena._remove_fallen(g)
	arena.finished = true
	var trail := player.get_node_or_null("SwordTrail") as SwordTrail
	_check(trail != null, "player has a SwordTrail")
	var model: Node = null
	for n in player.find_children("*", "Node", true, false):
		if n is SkeletalCharacterModel:
			model = n
			break
	_check(model != null, "character model found")
	if trail != null and model != null:
		_check(trail.process_priority > model.process_priority, "trail samples after the model mounts the weapon (%d > %d)" % [trail.process_priority, model.process_priority])
	var e := InputEventKey.new()
	e.physical_keycode = KEY_J
	e.keycode = KEY_J
	e.pressed = true
	player.collector.accept_input_event(e)
	var seen := false
	for i in 40:
		await process_frame
		if trail != null and trail.is_trail_visible():
			seen = true
	_check(seen, "light attack shows a ribbon")
	IsolatedUserConfig.end()
	print("TRAIL_ORDER_SMOKE %s" % ("PASS" if _failures.is_empty() else "FAIL %d" % _failures.size()))
	quit(0 if _failures.is_empty() else 1)
