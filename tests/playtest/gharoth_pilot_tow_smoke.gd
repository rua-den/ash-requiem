extends SmokeBase
## The real arena advances the cart and projectile. Place the motor and inject
## the melee receiver signals to isolate tow presentation from combat and navigation.
const Route := preload("res://game/campaign/gharoth/route/grove_route.gd")
const Grove := preload("res://game/campaign/gharoth/logic/grove_contract.gd")
const Arena := preload("res://game/playtest/playtest_arena.tscn")
const HITCH := Vector3(0.42, 0.53, 0.0)
const END_RADIUS := 0.10
var arena: Node3D
var route: Route

func _run() -> void:
	PlaytestSession.fixed_seed = 3
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	var run := GharothChapter.Run.new()
	_check(run.clear_demo() and run.claim_guard(0) and run.claim_guard(1), "earned first-cart fixture")
	await _open(run)
	await _first_cart()
	await _flank_pause_and_retry()
	await _high_pause_and_escape()
	var old_tow := route.layout.tow
	arena.queue_free()
	await _frames(2)
	_check(not is_instance_valid(old_tow), "leaving the arena frees its tow")
	await _cold_wheel_first()
	arena.queue_free()
	await _frames(2)
	GharothChapter.reset()
	_finish("GHAROTH_PILOT_TOW")

func _first_cart() -> void:
	_place(Vector3(0, 0, -16))
	await _frames(8)
	var first_anchor: Vector3 = route.layout.roots[&"first"].global_position
	_check(route.cart_running and route.run.rooms == 1 and _attached(first_anchor)
		and _dip(first_anchor) < 0.10, "first cart keeps its straight, attached tow during the pull")
	route.layout.struck.emit(&"first")
	await _frames(56)
	_check(route.run.rooms == 2 and not route.cart_running and not route.layout.tow.is_visible_in_tree(),
		"first-cart sever clears the tow and advances to the supply road")

func _flank_pause_and_retry() -> void:
	_place(Vector3(2.9, 0, -33))
	await _frames(165)
	var anchor: Vector3 = Grove.ROOTS[Grove.WHEEL]
	var age := route.cart_age
	var point := route.layout.cart.position
	var material := route.layout.tow.material_override
	var keeper_link: MeshInstance3D = route.layout.tracks[Grove.WHEEL][0]
	var keeper_transform := keeper_link.transform
	_check(route.cart_running and not route.run.road and age > 150 and _attached(anchor)
		and _dip(anchor) < 0.10, "east bypass starts with a taut wheel tow")
	route.layout.struck.emit(Grove.FLANK)
	await physics_frame
	_check(route._cart_pause == 79.0 and route.cart_age == age and route.layout.cart.position == point
		and _attached(anchor) and route.layout.tow.material_override == material,
		"flank cut holds cart age and both endpoints at the start of the actual pause")
	var flank_depth := _dip(anchor)
	_check(flank_depth > 0.28 and flank_depth < 0.50,
		"attached tow has a short visible vertical sag during the flank pause")
	_check(keeper_link.visible and keeper_link.transform == keeper_transform and route.layout.pulses[Grove.WHEEL].visible,
		"wheel-to-keeper line and pulse remain intact")
	await _frames(78)
	_check(route._cart_pause == 1.0 and route.cart_age == age and is_equal_approx(_dip(anchor), flank_depth),
		"the paused tow holds through the last frozen tick")
	await physics_frame
	_check(route._cart_pause == 0.0 and route.cart_age == age + 1.0 and route.layout.cart.position.z < point.z
		and _attached(anchor) and _dip(anchor) < 0.10, "tow re-tensions on the exact tick cart movement resumes")
	for tick: int in Grove.CART_TICKS:
		if route.misses == 1: break
		await physics_frame
	await physics_frame
	_check(route.misses == 1 and route.attempt == 3 and route.cuts.is_empty() and route.cart_age < 3
		and route._cart_pause == 0.0 and _attached(anchor) and _dip(anchor) < 0.10,
		"timeout starts a fresh local pull with a straight tow")

func _high_pause_and_escape() -> void:
	var anchor: Vector3 = Grove.ROOTS[Grove.WHEEL]
	_place(Grove.COMMAND_LEDGE)
	for tick: int in Grove.CART_TICKS:
		if route.cart_age >= 395.0: break
		await physics_frame
	route._command(arena.player.motor.global_position)
	_check(route.flights == 1 and route._flight == route.attempt and route._cart_pause == 0.0,
		"legal ledge command starts an actual high-root arrow without pausing the cart")
	var flied_taut := false
	for tick: int in 65:
		if route.cuts.has(Grove.HIGH): break
		flied_taut = flied_taut or (route._flight == route.attempt and _dip(anchor) < 0.10
			and route.companion._arrows.size() == 1 and is_instance_valid(route.companion._arrows[0].node))
		await physics_frame
	_check(flied_taut and route.landings == 1 and route.cuts.has(Grove.HIGH) and route._cart_pause > 0.0,
		"tow remains taut in actual flight until the high root is severed on landing")
	var close_depth := _dip(anchor)
	_check(absf(route.layout.cart.position.z - anchor.z) < 0.70 and _attached(anchor)
		and close_depth > 0.12 and close_depth < 0.26 and _lowest_vertex() > 0.10,
		"at the shortest span, the connected sag shrinks and the whole mesh clears the loam")
	route.layout.struck.emit(Grove.WHEEL)
	await physics_frame
	_check(route.cuts.has(Grove.WHEEL) and route._cart_pause > 0.0 and not route.layout.tow.is_visible_in_tree(),
		"wheel sever clears the slack tow even while the pause counter remains active")
	route.layout.struck.emit(Grove.FLANK)
	await _frames(68)
	_check(route.rescued and route.run.rooms == 3 and route.layout.family._returned
		and not route.layout.tow.is_visible_in_tree(), "cart escapes and returns the bowl without a tow")

func _cold_wheel_first() -> void:
	var run := GharothChapter.Run.new()
	_check(run.clear_demo() and run.free_first_cart() and run.repair_road(), "earned repaired-road checkpoint fixture")
	await _open(run)
	var anchor: Vector3 = Grove.ROOTS[Grove.WHEEL]
	_check(route.run.road and route.run.local_checkpoint() == "M8_STATION" and route.cart_running
		and _attached(anchor) and _dip(anchor) < 0.10, "cold station builds an ordinary fresh pull")
	route.layout.struck.emit(Grove.WHEEL)
	await physics_frame
	route.layout.struck.emit(Grove.FLANK)
	await physics_frame
	_check(route.cuts.has(Grove.FLANK) and route.cuts.has(Grove.WHEEL) and route._cart_pause > 0.0
		and not route.layout.tow.is_visible_in_tree(), "wheel-first order stays detached when the flank is cut")

func _open(run: GharothChapter.Run) -> void:
	GharothChapter.run = run
	arena = Arena.instantiate()
	route = Route.new(arena, 8)
	arena._campaign_route = route
	root.add_child(arena)
	current_scene = arena
	await _frames(10)

func _place(at: Vector3) -> void:
	var motor: CharacterBody3D = arena.player.motor
	motor.global_position = at + Vector3.UP * (AshPlayerAerial.STAND_HEIGHT + 0.01)
	motor.velocity = Vector3.ZERO
	motor.reset_physics_interpolation()

func _vertices() -> PackedVector3Array:
	var tow := route.layout.tow
	var vertices := PackedVector3Array()
	for surface: int in tow.mesh.get_surface_count():
		var local: PackedVector3Array = tow.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for vertex: Vector3 in local:
			vertices.append(tow.to_global(vertex))
	return vertices

func _attached(anchor: Vector3) -> bool:
	var hitch := route.layout.cart.global_position + HITCH
	var near_hitch := false
	var near_anchor := false
	for vertex: Vector3 in _vertices():
		near_hitch = near_hitch or vertex.distance_to(hitch) < END_RADIUS
		near_anchor = near_anchor or vertex.distance_to(anchor) < END_RADIUS
	return route.layout.tow.is_visible_in_tree() and near_hitch and near_anchor

func _dip(anchor: Vector3) -> float:
	var hitch := route.layout.cart.global_position + HITCH
	var span := Vector2(anchor.x - hitch.x, anchor.z - hitch.z)
	var depth := 0.0
	for vertex: Vector3 in _vertices():
		var from_hitch := Vector2(vertex.x - hitch.x, vertex.z - hitch.z)
		var along := clampf(from_hitch.dot(span) / span.length_squared(), 0.0, 1.0)
		depth = maxf(depth, lerpf(hitch.y, anchor.y, along) - vertex.y)
	return depth

func _lowest_vertex() -> float:
	var lowest := INF
	for vertex: Vector3 in _vertices():
		lowest = minf(lowest, vertex.y)
	return lowest
