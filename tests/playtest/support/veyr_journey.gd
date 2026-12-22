extends RefCounted
## Test only. Cross actual thresholds and land decisive receiver hits. Motor
## traversal and rendering have separate checks, this fixture isolates event flow.
var _tree: SceneTree
var _check: Callable
var arena: Node
var route
var _seen: Dictionary = {}

func _init(tree: SceneTree, level: Node, check: Callable) -> void:
	_tree = tree
	arena = level
	route = level._campaign_route
	_check = check

func at(id: String, offset := Vector3.ZERO) -> void:
	var motor: CharacterBody3D = arena.player.motor
	motor.global_position = route.layout.point(id) + Vector3.UP * 0.91 + offset
	arena._last_safe = motor.global_position
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()
	arena.camera_rig.teleport_to_floor(motor.global_position.y - 0.91)
	await _tree.physics_frame
	await _tree.physics_frame

func use(id: String) -> bool:
	await at(id)
	var success: bool = route.interact(id)
	_check.call(success, "Interact from " + id)
	return success

func enter(id: String, backwards := false) -> void:
	var anchor := id + "_reverse" if backwards else id
	var ahead := Vector3.BACK if backwards else Vector3.FORWARD
	if id == "K":
		ahead = Vector3.RIGHT
	await at(anchor, -ahead * 0.4)
	await at(anchor, ahead * 0.15)
	_check.call(route.run.active_group == id, "Enter %s with correct direction, active=%s" % [id, route.run.active_group])

func clear(id: String, backwards := false) -> bool:
	await enter(id, backwards)
	if route.run.active_group != id:
		return false
	for i in 360:
		for enemy: Node in arena.grunts.duplicate():
			var hp := enemy.get_node("HitReceiver") as HitReceiver
			var key: String = enemy.get_meta(&"veyr_actor")
			if hp.health > 0.0:
				_check.call(not _seen.has(key), "One live spawn per ID " + key)
				_seen[key] = true
				hp.apply_damage({"damage": 9999.0, "style_event": "issen_true"})
		if route.run.cleared_groups.has(id):
			_check.call(arena.grunts.is_empty(), "No cross-packs after " + id)
			return true
		await _tree.physics_frame
	_check.call(false, "Timeout on group " + id)
	return false

func section(ids: Array, backwards := false) -> bool:
	for id: String in ids:
		if not await clear(id, backwards):
			return false
	return true

func approach() -> bool:
	return await section(["01a", "01b", "02a", "02b"])

func branch(id: String, backwards := false) -> bool:
	if backwards and id == "B" and not route.run.bridge_open:
		if not await use("bridge_winch"):
			return false
	for i in [4, 3, 2, 1] if backwards else [1, 2, 3, 4]:
		var group := id + str(i)
		if route.run.cleared_groups.has(group):
			continue
		if not await clear(group, backwards):
			return false
		if group == "B3" and not backwards and not await use("bridge_winch_forward"):
			return false
	return true

func court() -> bool:
	if not await section(["04a", "04b"]):
		return false
	if not await use("court_winch"):
		return false
	return await clear("04c")

func cross() -> bool:
	if not await approach() or not await branch("A") or not await court():
		return false
	return await use("map_exit")

func forge(vault: bool) -> bool:
	if not await section(["05a", "05b"]) or not await use("machine_stop"):
		return false
	if not await section(["05c", "05d"]):
		return false
	if vault:
		if not await use("vault_winch") or not await clear("K") or not await use("T03"):
			return false
	if not await clear("05e") or not await use("red_door"):
		return false
	await enter("06")
	return route.run.active_group == "06"

static func cleanup(tree: SceneTree) -> void:
	if is_instance_valid(tree.current_scene):
		tree.current_scene.queue_free()
	await tree.process_frame
	await tree.process_frame
	# Detached hit effects remain in their process-wide pool once their scene frees.
	for free_list: Array in AshHitSpark._pool.values():
		for spark: Node in free_list:
			if is_instance_valid(spark) and not spark.is_inside_tree():
				spark.free()
	AshHitSpark._pool.clear()
	for burst: Node in AshBurst._pool:
		if is_instance_valid(burst) and not burst.is_inside_tree():
			burst.free()
	AshBurst._pool.clear()
	for steam: Node in AshStatusFx._steam_pool:
		if is_instance_valid(steam) and not steam.is_inside_tree():
			steam.free()
	AshStatusFx._steam_pool.clear()
