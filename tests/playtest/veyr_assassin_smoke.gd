extends SmokeBase
## The assassin took three common-guard slots (A3, B3, 05c) without changing an actor ID. A save written before the
## swap (stopped inside A3 with Veyr.A3.02's soul already credited) still loads, and all three groups clear and open
## their way on through the real maps.
const Journey := preload("res://tests/playtest/support/veyr_journey.gd")
const Run := preload("res://game/campaign/veyr/logic/run.gd")
const SWAPPED: Dictionary[String, String] = {"A3": "Veyr.A3.02", "B3": "Veyr.B3.02", "05c": "Veyr.05c.02"}
## Written by the game before the swap, byte for byte apart from run_id.
const OLD_SAVE := """[campaign]

schema=1
revision="Veyr R03"
state={
"chapter_complete": false,
"checkpoint": "CPR",
"cleared_groups": Dictionary[String, bool]({
"01a": true,
"01b": true,
"02a": true,
"02b": true,
"A1": true,
"A2": true
}),
"entitlements": Dictionary[String, bool]({}),
"gates": Dictionary[String, bool]({
"bridge": false,
"court_winch": false,
"machine_stopped": false,
"red_door": false,
"shortcut": false,
"vault": false,
"wheel": false
}),
"map": 1,
"opened_chests": Dictionary[String, bool]({}),
"opening_films": 2,
"outro_seen": false,
"run_id": "pre-assassin",
"soul_credits": Dictionary[String, bool]({
"Veyr.01a.01": true,
"Veyr.01b.01": true,
"Veyr.02a.01": true,
"Veyr.02a.02": true,
"Veyr.02b.01": true,
"Veyr.02b.02": true,
"Veyr.A1.01": true,
"Veyr.A2.01": true,
"Veyr.A2.02": true,
"Veyr.A2.03": true,
"Veyr.A3.02": true
})
}
"""
var j: Journey

func _run() -> void:
	PlaytestSession.mode = PlaytestSession.Mode.CAMPAIGN
	PlaytestSession.fixed_seed = 41
	IsolatedUserConfig.begin("veyr_assassin")
	VeyrChapter.save_path = "user://veyr_assassin_%d.cfg" % OS.get_process_id()
	_check_roster()
	var file := FileAccess.open(VeyrChapter.save_path, FileAccess.WRITE)
	file.store_string(OLD_SAVE)
	file.close()
	_check(VeyrChapter.resume() and VeyrChapter.run.run_id == "pre-assassin" and VeyrChapter.run.cleared_groups.size() == 6
		and VeyrChapter.run.has_soul_credit("Veyr.A3.02"), "the earlier save loads as it was")
	await _arrive(VeyrChapter.MAP_ONE_SCENE)
	_check_prewarmed()
	await _clear_swapped("A3")
	_check(j.route.run.group_state("A4") == "ready", "A3 opens the way to A4")
	await j.clear("A4")
	await j.section(["B1", "B2"])
	await _clear_swapped("B3")
	_check(await j.use("bridge_winch_forward") and j.route.run.bridge_open, "B3 opens the bridge winch")
	await j.clear("B4")
	await j.court()
	_check(await j.use("map_exit"), "Map I crosses on")
	for i in 120:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == VeyrChapter.MAP_TWO_SCENE:
			break
	await _frames(5)
	j = Journey.new(self, current_scene, _check)
	_check_prewarmed()
	await j.section(["05a", "05b"])
	await j.use("machine_stop")
	await _clear_swapped("05c")
	_check(j.route.run.group_state("05d") == "ready", "05c opens the way to 05d")
	await j.clear("05d")
	var reloaded := Run.new(VeyrChapter.save_path)
	_check(reloaded.load_save() == OK and reloaded.cleared_groups.has("05d") and reloaded.cleared_groups.has("A3")
		and reloaded.cleared_groups.has("B3"), "progress saves over the earlier file")
	await Journey.cleanup(self)
	DirAccess.remove_absolute(VeyrChapter.save_path)
	VeyrChapter.reset_opening()
	VeyrChapter.save_path = Run.DEFAULT_SAVE_PATH
	PlaytestSession.mode = PlaytestSession.Mode.PLAY
	PlaytestSession.fixed_seed = -1
	IsolatedUserConfig.end()
	_finish("VEYR_ASSASSIN_SMOKE")

func _check_roster() -> void:
	var assassins: Array[String] = []
	var actors := 0
	for id: String in Run.DATA.groups:
		for actor: Dictionary in Run.DATA.actor_list(id):
			actors += 1
			if actor.kind == "A":
				assassins.append(actor.id)
	assassins.sort()
	var expected: Array = SWAPPED.values()
	expected.sort()
	_check(actors == 45 and assassins == expected and Run.DATA.validate().is_empty(), "45 actors, one assassin in A3, B3 and 05c")
	for id: String in SWAPPED:
		_check(Run.DATA.actor_list(id).any(func(a: Dictionary) -> bool: return a.kind == "G"), id + " keeps a common guard")

## The kinds with a costly first build are parked at map load, as many as the largest group fields.
func _check_prewarmed() -> void:
	for kind: String in ["A", "S", "H"]:
		var most := 0
		for id: String in Run.DATA.groups_on_map(j.route.run.current_map):
			most = maxi(most, Run.DATA.actor_list(id).filter(func(a: Dictionary) -> bool: return a.kind == kind).size())
		var free: int = j.arena._pool.free_count(load(j.route.field.SCENES[kind]) as PackedScene)
		_check(free >= most, "map %d parks %d of kind %s at load (%d)" % [j.route.run.current_map, most, kind, free])

func _arrive(scene: String) -> void:
	change_scene_to_file(scene)
	await scene_changed
	await _frames(5)
	j = Journey.new(self, current_scene, _check)

## Enter, confirm the swapped actor really is an assassin, then let the journey finish the group.
func _clear_swapped(id: String) -> void:
	await j.enter(id)
	var limit := j.arena.get_node_or_null("EngagementLimit") as StaticBody3D
	_check(limit != null and limit.has_node("IronInlay"), id + " marks the active barrier with a ground inlay")
	if limit != null and limit.has_node("IronInlay"):
		var collider := limit.get_child(0) as CollisionShape3D
		var shape := collider.shape as BoxShape3D
		var meshes: Array[Node] = limit.get_node("IronInlay").find_children("*", "MeshInstance3D", true, false)
		_check(shape.size.y == 8.0 and is_equal_approx(shape.size.z, 0.1) and collider.position.y == 2.0,
			id + " retains its original collision dimensions")
		_check(meshes.size() == 1, id + " batches the boundary in one draw")
		for node: Node in meshes:
			var bounds: AABB = (node as MeshInstance3D).get_aabb()
			_check(bounds.size.x < shape.size.x and bounds.end.y < 0.07,
				id + " keeps the inlay on the deck and inside the collision span")
	var found: Node = null
	for i in 120:
		for enemy: Node in j.arena.grunts:
			if enemy.get_meta(&"veyr_actor") == SWAPPED[id]:
				found = enemy
		if found != null:
			break
		await physics_frame
	_check(found is AshAssassin and found.has_meta(&"veyr_ground"), id + " spawns the assassin on the campaign ground")
	for i in 360:
		for enemy: Node in j.arena.grunts.duplicate():
			var hp := enemy.get_node("HitReceiver") as HitReceiver
			if hp.health > 0.0:
				hp.apply_damage({"damage": 9999.0, "style_event": "issen_true"})
		if j.route.run.cleared_groups.has(id):
			break
		await physics_frame
	await _frames(2)
	_check(j.route.run.cleared_groups.has(id) and j.arena.grunts.is_empty() and j.arena.director.attacker_count() == 0
		and j.arena.get_node_or_null("EngagementLimit") == null, id + " clears, frees its tokens and drops the barrier")
