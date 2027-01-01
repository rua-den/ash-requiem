extends SmokeBase
## A native component journey: a fresh, memory-only Gharoth route is bound before the otherwise normal
## arena enters the tree. No position/HP/kill/scene shortcuts; independent F5 entry and disk replay are separate.
const Route := preload("res://game/campaign/gharoth/route/grove_route.gd")
const S := preload("res://game/campaign/gharoth/logic/grove_contract.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const Leg := preload("res://game/campaign/legs/required_leg.gd")
var arena: Node3D
var route: Route
var bot: Bot
var t := 0
func _run() -> void:
	PlaytestSession.fixed_seed = 19 if not OS.has_environment("GHAROTH_FLANK_FIRST") else 23
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	GharothChapter.reset()
	arena = (load("res://game/playtest/playtest_arena.tscn") as PackedScene).instantiate()
	route = Route.new(arena,8)
	_check(Leg.complete(route.run), "the road before the forked roots is gharoth_leg_smoke's; start past it")
	arena._campaign_route = route
	root.add_child(arena)
	current_scene = arena
	await _frames(10)
	input_target = arena.player
	bot = Bot.new(arena,_key)
	var last := -1
	var shots := 0
	var starting_room := route.run.rooms
	var flank_first := OS.has_environment("GHAROTH_FLANK_FIRST")
	var first_guards := false
	var saw_cart_clock := false
	var saw_ledge := false
	var saw_ready := false
	var saw_flight := false
	var saw_severed := false
	var saw_first_escape := false
	var saw_hollow_hint := false
	var saw_keeper_hint := false
	var retry_cart := OS.has_environment("GHAROTH_CART_RETRY")
	var meadow_hints: Dictionary[int, String] = {}
	for i in 4700:
		t = i
		if i%950 == 0 or route.run.rooms != last:
			if last == 1 and route.run.rooms == 2:
				saw_hollow_hint = route._hint.text == Route.ROAD_CHOICE
			print("COURSE tick=",i," room=",route.run.rooms," foot=",arena.player.motor.global_position," hp=",arena.player.health," demo=",route._demo_hit," cuts=",route.cuts," misses=",route.misses," guards=",route.unique_kills())
			last = route.run.rooms
		if arena.player.is_dead() or route.run.chapter_complete: break
		if route.run.rooms == 1 and route.cart_running and route.cuts.has(&"first"):
			saw_first_escape = saw_first_escape or route._hint.text == "Let the cart escape"
		if route.run.rooms == 3:
			saw_keeper_hint = saw_keeper_hint or route._hint.text == "Subdue the keeper beyond the freed cart"
		if route.run.rooms == 2 and route.cart_running:
			var state: int = route.cuts.size()
			var shown: String = route._hint.text
			if state == 0 and shown.begins_with("Sever the wheel and flank roots"):
				meadow_hints[0 if route.misses == 0 else -1] = shown
			if state == 1 and shown.begins_with("Sever the wheel root" if flank_first else "Sever the flank root"):
				meadow_hints[1] = shown
			if shown.contains("Call Kagari to shoot the high root") and shown.contains("Sever the wheel root") == flank_first:
				meadow_hints[2] = shown
			if route._flight >= 0 and shown.ends_with("Arrow in flight") and not shown.contains("Call Kagari"):
				meadow_hints[3] = shown
			if state == 3 and shown == "Let the cart escape":
				meadow_hints[4] = shown
		if route._late_badge.phase == "context":
			var detail: String = route._late_badge._reason
			saw_cart_clock = saw_cart_clock or (route.run.rooms==1 and route.cart_running and route._late_badge._seconds>0 and is_equal_approx(route._late_badge._seconds,ceilf(maxf(0.0,660.0-route.cart_age)/6.0)/10.0))
			saw_ledge = saw_ledge or (detail=="Stand on the command ledge" and not route._late_badge._context_ready)
			saw_ready = saw_ready or (detail=="Shoot high root" and route._late_badge._context_ready)
			saw_flight = saw_flight or (detail=="Arrow in flight" and not route._late_badge._context_ready)
			saw_severed = saw_severed or (route.run.rooms==3 and route._late_badge._context_title=="Roots W✓ F✓ H✓")
		match route.run.rooms:
			0:
				var id: StringName = &"demo_b" if route._demo_hit.has(&"demo_a") else &"demo_a"
				_approach(route.layout.roots[id].position,true)
			1:
				if not route.cart_running: _approach(Vector3(0,0,-16),false)
				elif not route.cuts.has(&"first"): _approach(route.layout.roots[&"first"].position,true)
				else:
					_guard()
			2:
				if not first_guards:
					if not route._guards.is_empty(): _guard()
					else: first_guards = true
				elif not route.cart_running:
					if arena.player.motor.global_position.z > -32 and arena.player.motor.global_position.x < 1.8: _approach(Vector3(2.8,0,-27.5),false)
					else: _approach(Vector3(2.9,0,-33),false)
				else:
					if retry_cart and route.misses == 0:
						bot.release()
						await physics_frame
						continue
					var order := [S.FLANK,S.WHEEL] if flank_first else [S.WHEEL,S.FLANK]
					if not route.cuts.has(order[0]): _approach(S.ROOTS[order[0]],true)
					elif not route.cuts.has(S.HIGH) and (flank_first or route.cuts.has(order[1])):
						if _approach(S.COMMAND_LEDGE,false,0.65) and i%38 == 0:
							_tap(KEY_U)
							shots += 1
					elif not route.cuts.has(order[1]): _approach(S.ROOTS[order[1]],true)
			3:
				if is_instance_valid(route.boss): _duel(route.boss)
				else: _approach(S.BOSS_HOME,false)
		await physics_frame
	bot.release()
	print("GHAROTH_COURSE_FINAL seed=",PlaytestSession.fixed_seed," flank=",flank_first," t=",t," hp=",arena.player.health," seal=",route.run.seal," pending=",route.run.ending_pending," kills=",arena.kills," rooms=",route.run.rooms," shots=",shots," landings=",route.landings," misses=",route.misses," retries_guard=",route.run.guard_bits)
	_check(starting_room==0 and route.run.seal and route.run.ending_pending and route.unique_kills() == 2 and route.landings == 1,"fresh in-memory region route, both guards, physical cart, arrow and real boss yield")
	_check(saw_cart_clock and saw_ledge and saw_ready and saw_flight and saw_severed,"actual cart deadline, wrong ledge, legal high shot and one in-flight state were shown on the physical journey")
	print("GHAROTH_MEADOW_HINTS ", meadow_hints)
	_check(meadow_hints.has(0) and meadow_hints.has(1) and meadow_hints.has(2) and meadow_hints.has(3), "cart objective follows real cuts, ledge and arrow state")
	_check(saw_first_escape and saw_hollow_hint and saw_keeper_hint, "first cart escape and both room handoffs replace the previous objectives")
	if flank_first:
		_check(meadow_hints.has(4), "last cut starts the actual cart escape")
	if retry_cart:
		_check(route.misses == 1 and meadow_hints.has(-1), "cart timeout restores the starting objective")
	_finish("gharoth_course_smoke")
func _guard() -> void:
	var pick: Node3D
	for actor: Node3D in route._guards:
		if is_instance_valid(actor) and not actor.is_dead() and (pick == null or actor.global_position.distance_to(arena.player.motor.global_position) < pick.global_position.distance_to(arena.player.motor.global_position)): pick=actor
	if pick != null: _duel(pick)
	else: bot.release()
func _duel(foe: Node3D) -> void:
	if foe.state == AshGrunt.State.WINDUP:
		_key(KEY_L,true)
		if t%18 == 0: _tap(KEY_K)
	else: _key(KEY_L,false)
	_approach(foe.global_position,true,1.4)
func _approach(point: Vector3,swing: bool,threshold := 0.9) -> bool:
	var diff: Vector3 = point-arena.player.motor.global_position
	diff.y = 0
	if diff.length() > threshold: bot.steer(diff); return false
	bot.release()
	if swing and t%13 == 0: _tap(KEY_K if t%3 == 0 else KEY_J)
	return true
