extends SmokeBase
## Isolated earned-room fixture with real actor movement and physical world-interact
## events. The optional station must never become a save, reward or route gate.
const Route := preload("res://game/campaign/gharoth/route/grove_route.gd")
const Ration := preload("res://game/campaign/gharoth/art/ration_station.gd")
const Story := preload("res://game/campaign/gharoth/story/gharoth_story.gd")
const Grove := preload("res://game/campaign/gharoth/logic/grove_contract.gd")
const Bot := preload("res://tests/playtest/support/morthis_bot.gd")
const PackedArena := preload("res://game/playtest/playtest_arena.tscn")
const SHELF := Vector3(-6.18,0,-29.12)
const LOCKED := Vector3(-7.48,0,-29.0)
var arena: Node3D
var route: Route
var bot: Bot
var lines: Array[String] = []
var path := ""
var old_path := ""
func _run() -> void:
	IsolatedUserConfig.begin("gharoth_ration_station")
	InputSettings.reset_to_defaults()
	path = "user://ration-station-%d-%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]
	old_path = GharothChapter.save_path
	GharothChapter.save_path = path
	await _open_supply_road()
	_check(route.run.rooms == 2 and not route.run.road and not route.ration_station.visible and not route.cart_running,"fresh unrepaired road hides the station")
	_check(route._hint.text == Route.ROAD_CHOICE and route.run.local_checkpoint() == "M8_GROVE", "the Supply Road marks west repair's checkpoint benefit and the optional east bypass")
	await _walk(LOCKED,0.19,220)
	var foot: Vector3=arena.player.motor.global_position
	_check(Ration.near(foot) and route._distance(foot,Route.Floor.REPAIR)>=2.35,"actual foot reaches shelf while outside repair reach")
	await _tap_world()
	_check(not route.run.road and not route._said.has(&"ration_station"),"unrepaired station cannot be read")
	await _walk(SHELF,0.19,140)
	_check(arena.player.motor.is_on_floor() and Ration.near(arena.player.motor.global_position),"actual movement into shared approach")
	_check(route._hint.text == Route.REPAIR_PROMPT % AshCampaignInteract.label() and not route._repair_hint.visible, "quiet repair uses the actual binding in the main objective")
	_button(true)
	await _frames(5)
	_check(route.run.road and route.ration_station.visible and not route._said.has(&"ration_station"),"actual repair opens shoulder; this same physical edge cannot read the new shelf")
	await _frames(35)
	_check(not route._said.has(&"ration_station"),"held repair key never turns into a fresh ration read")
	_button(false)
	await _frames(4)
	# Walk out, hold G from outside, and cross the actual reach again.
	await _walk(Vector3(-3.4,0,-28.5),0.32,150)
	_check(not Ration.near(arena.player.motor.global_position),"walked outside station reach")
	_button(true)
	await _frames(4)
	await _walk(SHELF,0.19,180)
	_check(Ration.near(arena.player.motor.global_position) and not route._said.has(&"ration_station"),"holding G from outside cannot read on reach entry")
	_button(false)
	await _frames(4)
	var sha := FileAccess.get_sha256(path)
	var before := route.run._snapshot()
	var hp: float=arena.player.health
	var kills: int=arena.kills
	var attempts: int=route.attempt
	var age: float=route.cart_age
	_check(route._ration_offered(arena.player.motor.global_position) and route._hint.text.contains(AshCampaignInteract.label()),"safe reachable prompt uses the actual mapped interaction binding")
	await _tap_world()
	_check(route._said.has(&"ration_station") and _spoken()==1 and route.subs.pending()==1,"fresh local read shows one new story beat, only two existing subtitle lines")
	_check(FileAccess.get_sha256(path)==sha and route.run._snapshot()==before and arena.player.health==hp and arena.kills==kills and route.attempt==attempts and route.cart_age==age and route.cuts.is_empty() and not route.cart_running,"optional read writes no file, health, credits, timers, cuts, or encounter state")
	await _tap_world()
	_check(_spoken()==1 and route.subs.pending()==1 and not route._ration_offered(arena.player.motor.global_position),"repeat fresh G does not duplicate the one scene-local reading")
	await _walk(Vector3(-6.18,0,-33.1),0.28,180)
	_check(route.cart_running and route.attempt==attempts+1 and not route._ration_dialogue and route.subs.line()==String(Story.lines(&"grove")[0].text) and not route._hint.text.contains("ration station"),"actual hazard threshold cancels unfinished quiet words and begins ordinary grove at original position")
	_check(FileAccess.get_sha256(path)==sha and route.run.rooms==2 and route.run.road,"starting original local cart adds no optional checkpoint flag")
	# A cold repaired record still spawns at original Station/active cart. It may
	# naturally miss this optional shelf; it is never allowed to read through hazard.
	bot.release()
	arena.queue_free()
	await _frames(4)
	GharothChapter.reset()
	var cold:=GharothChapter.Run.new(path)
	_check(cold.load_save()==OK and cold.rooms==2 and cold.road,"same exact repaired save reloads with no station flag")
	await _open(cold)
	_check(route.cart_running and not route._said.has(&"ration_station") and route.ration_station.visible,"cold repaired checkpoint starts live cart as before, no optional read persisted")
	await _walk(Vector3(-6.18,0,-33.4),0.28,160)
	await _walk(SHELF,0.19,180)
	_check(Ration.near(arena.player.motor.global_position) and route.cart_running,"actual player returned to the shelf during live cart")
	var cold_hash := FileAccess.get_sha256(path)
	await _tap_world()
	_check(not route._said.has(&"ration_station") and _spoken()==0 and FileAccess.get_sha256(path)==cold_hash,"active cart in actual reach refuses fresh G without writing or inventing a reading")
	await _close()
	var fork_start := await _measure_fork(false)
	await _measure_fork(true, fork_start)
	GharothChapter.save_path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	IsolatedUserConfig.end()
	_finish("gharoth_ration_route_smoke")

func _open_supply_road() -> void:
	var fixture := GharothChapter.Run.new(path)
	_check(fixture.start_new() and fixture.clear_demo() and fixture.claim_guard(0) and fixture.claim_guard(1) and fixture.free_first_cart(), "isolated Supply Road earned-room fixture")
	await _open(fixture)

func _close() -> void:
	bot.release()
	arena.queue_free()
	await _frames(4)
	GharothChapter.reset()

## Both legs use the real movement controller from the same stationary supply
## checkpoint. Read every tick through the trigger, including repair input.
func _measure_fork(repair: bool, expected_start := Vector3.INF) -> Vector3:
	await _open_supply_road()
	var start: Vector3 = arena.player.motor.global_position
	_check(start.distance_to(Route.Floor.CP[2] + Vector3.UP * 0.90) < 0.6 and not route.cart_running,
		"branch measurement starts near the quiet Supply Road checkpoint after the motor settles")
	if expected_start.is_finite():
		_check(start.is_equal_approx(expected_start), "east and west measurements start at the same settled foot position")
	var sample := {"previous": start, "metres": 0.0, "ticks": 0, "triggered": false}
	var record := func() -> void:
		if sample.triggered: return
		var foot: Vector3 = arena.player.motor.global_position
		var previous: Vector3 = sample.previous
		sample.metres += Vector2(foot.x - previous.x, foot.z - previous.z).length()
		sample.previous = foot
		sample.ticks += 1
		sample.triggered = route.cart_running
	physics_frame.connect(record)
	if repair:
		await _walk(Route.Floor.REPAIR, 0.28, 230)
		await _tap_world()
	var lane := -6.1 if repair else 2.9
	await _walk(Vector3(lane,0,-28.65), 0.28, 220)
	await _walk(Vector3(lane,0,-33.0), 0.28, 220)
	physics_frame.disconnect(record)
	var checkpoint := "M8_STATION" if repair else "M8_GROVE"
	_check(sample.triggered and route.run.road == repair and route.run.local_checkpoint() == checkpoint
		and route.attempt == 1 and not route._said.has(&"ration_station"), "chosen branch reaches the same cart trigger without inspecting the optional shelf")
	print("GHAROTH_FORK branch=", "west_repair" if repair else "east_bypass", " start=", start, " trigger=", sample.previous,
		" ticks=", sample.ticks, " seconds=", float(sample.ticks) / 60.0, " metres=", sample.metres, " checkpoint=", checkpoint)
	if not repair:
		await _return_and_repair_live()
	await _close()
	return start

func _return_and_repair_live() -> void:
	await _walk(Vector3(2.9,0,-28.65), 0.28, 180)
	await _walk(Route.Floor.REPAIR, 0.28, 220)
	_check(route.cart_running and route._hint.text.begins_with("Sever the wheel and flank roots")
		and route._repair_hint.visible and route._repair_hint.text == Route.REPAIR_PROMPT % AshCampaignInteract.label(),
		"a live return shows the legal repair beside the unchanged cart instructions")
	_check(not route._hint.get_global_rect().intersects(route._repair_hint.get_global_rect()), "live repair line fits below the primary objective")
	var age := route.cart_age
	var before := route.run._snapshot()
	before.road = true
	var active_attempt := route.attempt
	await _tap_world()
	_check(route.run._snapshot() == before and route.run.local_checkpoint() == "M8_STATION" and route.attempt == active_attempt
		and route.cart_age > age and route.cuts.is_empty() and not route._repair_hint.visible and not route._said.has(&"ration_station"),
		"live repair saves only the shoulder and lets the cart clock continue")
	for tick: int in int(Grove.CART_TICKS) + 2:
		if route.misses > 0: break
		await physics_frame
	_check(route.misses == 1 and route.attempt == active_attempt + 1 and route.run._snapshot() == before
		and route._hint.text.begins_with("Sever the wheel and flank roots") and not route._repair_hint.visible,
		"normal local cart retry keeps the repaired checkpoint and restores the rescue objective")

func _open(saved: GharothChapter.Run) -> void:
	PlaytestSession.fixed_seed = 19
	PlaytestSession.mode = PlaytestSession.Mode.TRAINING
	PlaytestSession.intro_seen = true
	GharothChapter.run = saved
	arena = PackedArena.instantiate()
	route = Route.new(arena,8)
	arena._campaign_route = route
	root.add_child(arena)
	current_scene = arena
	await _frames(12)
	input_target = arena.player
	bot = Bot.new(arena,_key)
	lines.clear()
	route.subs.line_started.connect(func(_speaker:String,line:String)->void: lines.append(line))

func _walk(target:Vector3, reach:float, ticks:int) -> void:
	for i in ticks:
		var delta:Vector3=target-arena.player.motor.global_position
		delta.y=0
		if delta.length()<=reach: break
		bot.steer(delta)
		await physics_frame
	bot.steer(Vector3.ZERO)
	await _frames(2)

func _button(down:bool) -> void:
	var event:=InputEventKey.new()
	event.physical_keycode=InputSettings.current_key(AshCampaignInteract.ACTION) as Key
	event.keycode=event.physical_keycode
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _tap_world() -> void:
	_button(true)
	await _frames(3)
	_button(false)
	await _frames(3)

func _spoken() -> int:
	var count := 0
	for row:Dictionary in Story.lines(&"ration_station"):
		count += lines.count(String(row.text))
	return count
