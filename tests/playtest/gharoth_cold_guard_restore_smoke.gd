extends SmokeBase
## Structural checkpoint fixtures only. The independent earned-title matrix lives in
## tests/tools/gharoth_cold_return; this fast smoke prevents the initial roster policy regressing.
const Arena := preload("res://game/playtest/playtest_arena.tscn")
const Route := preload("res://game/campaign/gharoth/route/grove_route.gd")
const Run := preload("res://game/campaign/gharoth/logic/run.gd")
const S := preload("res://game/campaign/gharoth/logic/grove_contract.gd")
var arena: Node3D

func _run() -> void:
	IsolatedUserConfig.begin("gharoth_cold_guard_restore")
	PlaytestSession.intro_seen = true
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.fixed_seed = 3
	for bits: int in range(4):
		for repaired: bool in [false, true]:
			await _case(2, bits, repaired)
	await _case(1, 0, false)
	await _case(3, 0, false)
	IsolatedUserConfig.end()
	_finish("gharoth_cold_guard_restore_smoke")

func _case(room: int, bits: int, repaired: bool) -> void:
	var path: String = "user://guard-restore-%d-%d-%d.cfg" % [room, bits, int(repaired)]
	var seeded := Run.new(path)
	_check(seeded.start_new() and seeded.clear_demo(), "structural cart checkpoint fixture")
	for index: int in range(2):
		if (bits & (1 << index)) != 0:
			_check(seeded.claim_guard(index), "fixture guard receipt")
	if room >= 2:
		_check(seeded.free_first_cart(), "fixture first rescue")
	if repaired:
		_check(seeded.repair_road(), "fixture repaired road")
	if room == 3:
		_check(seeded.rescue_food({S.WHEEL: true, S.HIGH: true, S.FLANK: true}, true), "fixture rescued meadow")
	var sha: String = FileAccess.get_sha256(path)
	var cold := Run.new(path)
	_check(cold.load_save() == OK, "cold load of structural test slot")
	GharothChapter.run = cold
	arena = Arena.instantiate()
	var route := Route.new(arena, 8)
	arena._campaign_route = route
	root.add_child(arena)
	current_scene = arena
	input_target = arena.player
	# Roster at initial mount, not a later walk toward the guards.
	var ids: Array = route._guards.values()
	ids.sort()
	var expected: Array[int] = []
	if room == 2 and not repaired:
		for index: int in range(2):
			if (bits & (1 << index)) == 0:
				expected.append(index)
	_check(ids == expected, "cold room %d bits %d repaired %s restores only missing original guard IDs" % [room, bits, repaired])
	for guard: Node3D in route._guards:
		_check(arena.grunts.has(guard) and not guard.is_dead() and guard.receiver.health == guard.receiver.max_health
			and guard.global_position.distance_to(Route.GUARDS[route._guards[guard]]) < 0.1,
			"normal registered guard at its original authored home with original spawn HP")
	_check(route.run.guard_bits == bits and route.run.rooms == room and not route.run.seal and arena.kills == 0
		and FileAccess.get_sha256(path) == sha, "mount cannot award credits, advance checkpoint or write a save")
	if room == 2 and not repaired:
		_check(not route.cart_running and route.attempt == 0 and route.cuts.is_empty(), "no cold cart restart")
	await _frames(3)
	_check(arena.player.health == arena.player.max_health, "no instantaneous cold damage")
	arena.queue_free()
	await _frames(3)
	GharothChapter.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
